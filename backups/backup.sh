#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

BASE="/srv/infra-lab"
BACKUP_DIR="$BASE/backups"
RECIPIENT_FILE="/etc/age/infra-lab-backup.recipient"
TELEGRAM_ENV="/etc/infra-lab/telegram.env"

TIMESTAMP=$(date +%Y-%m-%d_%H-%M-%S)
BACKUP_NAME="infra-lab-${TIMESTAMP}.tar.gz"

TEMP_FILE="$BACKUP_DIR/.${BACKUP_NAME}.tmp"
FINAL_FILE="$BACKUP_DIR/$BACKUP_NAME"

ENCRYPTED_FINAL="${FINAL_FILE}.age"
ENCRYPTED_TEMP="${ENCRYPTED_FINAL}.tmp"

STATUS_FILE="/var/lib/backup-check/last-backup.status"

SERVICES_MAY_BE_STOPPED=0
CURL_CONFIG=""
API_RESPONSE=""
PG_DUMP_DIR=""

stop_services() {
    docker compose -f "$BASE/compose/beszel-agent/compose.yaml" stop
    docker compose -f "$BASE/compose/beszel/compose.yaml" stop
    docker compose -f "$BASE/compose/uptime-kuma/compose.yaml" stop
}

start_services() {
    local failed=0

    docker compose -f "$BASE/compose/uptime-kuma/compose.yaml" start || failed=1
    docker compose -f "$BASE/compose/beszel/compose.yaml" start || failed=1
    docker compose -f "$BASE/compose/beszel-agent/compose.yaml" start || failed=1

    return "$failed"
}

on_exit() {
    local result=$?
    local status
    local timestamp

    trap - EXIT
    set +e

    rm -f "$TEMP_FILE" "$ENCRYPTED_TEMP"

    [ -z "$CURL_CONFIG" ] || rm -f "$CURL_CONFIG"
    [ -z "$API_RESPONSE" ] || rm -f "$API_RESPONSE"
    [ -z "$PG_DUMP_DIR" ] || rm -rf -- "$PG_DUMP_DIR"

    if [ "$SERVICES_MAY_BE_STOPPED" -eq 1 ]; then
        echo "Reiniciando os serviços..."

        if start_services; then
            SERVICES_MAY_BE_STOPPED=0
        else
            echo "ERRO: não foi possível reiniciar todos os serviços."
            result=1
        fi
    fi

    timestamp=$(date --iso-8601=seconds)

    if [ "$result" -eq 0 ]; then
        status="success"
        echo "Backup local e externo concluídos."
    else
        status="failed"
        echo "ERRO: backup finalizado com falha."
    fi

    printf 'status=%s\ntime=%s\nexit_code=%s\n' \
        "$status" "$timestamp" "$result" > "$STATUS_FILE.tmp"

    chown root:backup-check "$STATUS_FILE.tmp"
    chmod 640 "$STATUS_FILE.tmp"
    mv "$STATUS_FILE.tmp" "$STATUS_FILE"

    exit "$result"
}

# Verificações antes de interromper os serviços.
for cmd in docker tar age curl python3; do
    command -v "$cmd" >/dev/null 2>&1 || {
        echo "ERRO: comando não encontrado: $cmd"
        exit 1
    }
done

[ -s "$RECIPIENT_FILE" ] || {
    echo "ERRO: chave pública não encontrada."
    exit 1
}

[ -r "$TELEGRAM_ENV" ] || {
    echo "ERRO: arquivo de credenciais do Telegram indisponível."
    exit 1
}

source "$TELEGRAM_ENV"

[ -n "${BOT_TOKEN:-}" ] && [ -n "${CHAT_ID:-}" ] || {
    echo "ERRO: credenciais incompletas."
    exit 1
}

mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"

trap on_exit EXIT

echo "Criando dump lógico do PostgreSQL..."

PG_DUMP_DIR=$(mktemp -d "$BACKUP_DIR/.postgres-dump.XXXXXX")

docker exec infra-postgres \
    pg_dump -U inframonitor -d inframonitor -Fc \
    > "$PG_DUMP_DIR/postgres.dump"

[ -s "$PG_DUMP_DIR/postgres.dump" ] || {
    echo "ERRO: dump do PostgreSQL vazio."
    exit 1
}

docker exec -i infra-postgres \
    pg_restore --list < "$PG_DUMP_DIR/postgres.dump" > /dev/null

echo "Parando os serviços..."

SERVICES_MAY_BE_STOPPED=1
stop_services

echo "Criando backup..."

tar -czf "$TEMP_FILE" \
    --exclude='data/beszel-socket' \
    --exclude='data/postgres' \
    -C "$BASE" compose data docs \
    -C "$PG_DUMP_DIR" postgres.dump

echo "Validando arquivo..."

tar -tzf "$TEMP_FILE" > /dev/null

mv "$TEMP_FILE" "$FINAL_FILE"
chmod 600 "$FINAL_FILE"

echo "Backup criado: $FINAL_FILE"

echo "Reiniciando os serviços antes do envio..."

if start_services; then
    SERVICES_MAY_BE_STOPPED=0
else
    echo "ERRO: falha ao reiniciar os serviços."
    exit 1
fi

echo "Criptografando backup..."

age -r "$(cat "$RECIPIENT_FILE")" \
    -o "$ENCRYPTED_TEMP" \
    "$FINAL_FILE"

[ -s "$ENCRYPTED_TEMP" ] || {
    echo "ERRO: arquivo criptografado vazio."
    exit 1
}

mv "$ENCRYPTED_TEMP" "$ENCRYPTED_FINAL"
chmod 600 "$ENCRYPTED_FINAL"

echo "Preparando envio ao Telegram..."

CURL_CONFIG=$(mktemp "$BACKUP_DIR/.telegram-config.XXXXXX")
API_RESPONSE=$(mktemp "$BACKUP_DIR/.telegram-response.XXXXXX")

printf 'url = "https://api.telegram.org/bot%s/sendDocument"\nform = "chat_id=%s"\nform = "document=@%s"\n' \
    "$BOT_TOKEN" "$CHAT_ID" "$ENCRYPTED_FINAL" > "$CURL_CONFIG"

unset BOT_TOKEN

echo "Enviando backup criptografado..."

curl --config "$CURL_CONFIG" \
    --silent \
    --show-error \
    --fail-with-body \
    --output "$API_RESPONSE"

python3 - "$API_RESPONSE" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as f:
    response = json.load(f)

if response.get("ok") is not True:
    print("ERRO: Telegram não confirmou o recebimento.")
    print(response.get("description", "Resposta inválida"))
    sys.exit(1)

document = response.get("result", {}).get("document", {})

if not document:
    print("ERRO: resposta sem confirmação do documento.")
    sys.exit(1)

print("TELEGRAM_CONFIRMADO")
print("Arquivo:", document.get("file_name", "desconhecido"))
print("Tamanho:", document.get("file_size", "desconhecido"), "bytes")
PY

echo "Removendo backups com mais de 14 dias..."

find "$BACKUP_DIR" -maxdepth 1 -type f \
    \( -name 'infra-lab-*.tar.gz' -o -name 'infra-lab-*.tar.gz.age' \) \
    -mtime +14 -delete

echo "Backup concluído!"
