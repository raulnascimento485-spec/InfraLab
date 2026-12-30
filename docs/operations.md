# Operação do InfraLab

## Verificação dos serviços

Listar os containers em execução:

```bash
sudo docker ps
```

Exibir nomes, estados e portas:

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
```

Consultar os últimos 100 registros de um container:

```bash
sudo docker logs --tail 100 NOME_DO_CONTAINER
```

Acompanhar os logs em tempo real:

```bash
sudo docker logs -f NOME_DO_CONTAINER
```

## Backup automático

O backup é executado diariamente às 03:00 pelo timer `infra-backup.timer`.

Verificar o agendamento:

```bash
systemctl list-timers infra-backup.timer
```

Verificar o estado da última execução:

```bash
sudo systemctl status infra-backup.service --no-pager
```

Consultar os registros do serviço:

```bash
sudo journalctl -u infra-backup.service -n 100 --no-pager
```

## Execução manual do backup

Executar o backup:

```bash
sudo systemctl start infra-backup.service
```

Verificar o resultado:

```bash
sudo systemctl status infra-backup.service --no-pager
```

O backup é criptografado com age e enviado ao Telegram. Os arquivos locais têm retenção de 14 dias.

### Backup lógico do PostgreSQL

O backup do PostgreSQL é realizado por meio do `pg_dump`, utilizando o formato custom (`-Fc`).

O procedimento:

1. Gera um dump lógico do banco `inframonitor`.
2. Verifica se o arquivo não está vazio.
3. Valida a estrutura do dump com `pg_restore --list`.
4. Inclui `postgres.dump` na raiz do arquivo TAR.
5. Exclui `data/postgres` do TAR para evitar copiar diretamente os arquivos de um banco em execução.
6. Remove o diretório temporário após a execução.

O PostgreSQL permanece em execução durante a geração do dump. Os demais serviços são interrompidos temporariamente durante a criação do arquivo compactado.

O arquivo `postgres.dump` é incluído no backup criptografado enviado ao Telegram.

## Gerenciamento dos serviços com Docker Compose

Os serviços são organizados em projetos independentes.

### Beszel

Diretório: `/srv/infra-lab/compose/beszel`

```bash
cd /srv/infra-lab/compose/beszel
sudo docker compose up -d
sudo docker compose stop
sudo docker compose start
sudo docker compose restart
sudo docker compose logs -f
```

### Beszel Agent

Diretório: `/srv/infra-lab/compose/beszel-agent`

```bash
cd /srv/infra-lab/compose/beszel-agent
sudo docker compose up -d
sudo docker compose stop
sudo docker compose start
sudo docker compose restart
sudo docker compose logs -f
```

### Uptime Kuma

Diretório: `/srv/infra-lab/compose/uptime-kuma`

```bash
cd /srv/infra-lab/compose/uptime-kuma
sudo docker compose up -d
sudo docker compose stop
sudo docker compose start
sudo docker compose restart
sudo docker compose logs -f
```

### Atualização das imagens

Execute os comandos abaixo dentro do diretório do serviço que deseja atualizar.

Verificar a configuração:

```bash
sudo docker compose config
```

Baixar as imagens atualizadas:

```bash
sudo docker compose pull
```

Aplicar as imagens atualizadas:

```bash
sudo docker compose up -d
```

Antes de atualizar, recomenda-se verificar se existe backup recente e válido.

## Permissões dos dados

O diretório `/srv/infra-lab/data` armazena os dados persistentes dos serviços Docker, incluindo bancos SQLite, configurações e arquivos de identificação.

Por conter informações potencialmente sensíveis, seu acesso é restrito ao usuário `root`.

Permissões aplicadas:

| Caminho | Proprietário | Permissão |
|---|---|---|
| `/srv/infra-lab/data` | `root:root` | `700` |
| `/srv/infra-lab/data/beszel/id_ed25519` | `root:root` | `600` |

Os diretórios e arquivos internos mantêm suas permissões próprias para preservar o funcionamento dos containers.

### Validação

- A leitura dos dados por um usuário sem privilégios (`nobody`) foi bloqueada.
- Beszel respondeu com HTTP 200.
- Uptime Kuma respondeu com HTTP 302.
- Os três containers permaneceram em execução.
- O agendamento de backup permaneceu ativo.
- O último backup apresentou `status=success`.

Para verificar as permissões do diretório:

    stat -c '%A %a %U:%G %n' /srv/infra-lab/data

O resultado esperado é `drwx------ 700 root:root`.

## Usuários, grupos e permissões

A administração do servidor é realizada pela conta `raul`, identificada pelo UID `1000`.

A conta possui shell `/bin/bash` e pertence aos grupos:

- `raul`: grupo principal.
- `sudo`: execução de comandos com privilégios administrativos.
- `adm`: acesso a determinados registros do sistema.
- `cdrom`, `dip`, `plugdev` e `users`: grupos adicionais do sistema.

A conta `root` é a única com UID `0`. O acesso SSH direto como root está desabilitado.

### Privilégios administrativos

A conta `raul` possui privilégios administrativos por meio do grupo `sudo`.

A configuração `/etc/sudoers` estabelece:

- `env_reset`: redefinição do ambiente ao executar comandos.
- `secure_path`: utilização de um PATH controlado.
- `use_pty`: utilização de pseudo-terminal.
- `%sudo ALL=(ALL:ALL) ALL`: permite aos membros do grupo executar comandos como qualquer usuário.

Não foram identificadas regras personalizadas em `/etc/sudoers.d`.

A configuração foi validada com `visudo -c`, sem erros de sintaxe.

### Permissões da conta e do SSH

As permissões verificadas são:

| Caminho | Proprietário | Permissão |
|---|---|---|
| `/home/raul` | `raul:raul` | `750` |
| `/home/raul/.ssh` | `raul:raul` | `700` |
| `/home/raul/.ssh/authorized_keys` | `raul:raul` | `600` |
| `/home/raul/.ssh/config` | `raul:raul` | `600` |
| Chave privada do GitHub | `raul:raul` | `600` |
| Chave pública do GitHub | `raul:raul` | `644` |

As chaves privadas permanecem protegidas contra leitura por outros usuários. As chaves públicas podem ser legíveis por outros usuários.

### Validação

- Somente `raul` foi identificado como membro do grupo `sudo`.
- A conta `root` é a única com UID `0`.
- O diretório SSH possui permissão `700`.
- O arquivo `authorized_keys` possui permissão `600`.
- A configuração do sudoers passou na validação com `visudo -c`.
- A autenticação SSH por chave pública foi testada a partir do Poco X6 Pro e do desktop CachyOS.

## Gerenciamento de serviços com systemd

O `systemd` gerencia os serviços do sistema, controla sua inicialização e permite agendar tarefas periódicas por meio de timers.

O estado geral do gerenciador foi verificado com:

```bash
systemctl is-system-running
```

O resultado obtido foi `running`.

Para identificar unidades com falha:

```bash
sudo systemctl --failed --no-pager
```

Na auditoria realizada, nenhuma unidade apresentou falha.

## Gerenciamento de logs

O servidor utiliza `systemd-journald` e `rsyslog` para registrar eventos e mensagens dos serviços e do sistema.

## Logs dos containers Docker

O Docker utiliza o driver `json-file` para armazenar os logs dos containers.

A configuração global está definida em `/etc/docker/daemon.json`:

```json
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
```

Cada container pode armazenar até três arquivos de log, com limite de 10 MB por arquivo. Isso evita o crescimento ilimitado dos logs e ajuda a controlar o consumo de armazenamento.

As alterações nos padrões globais do daemon são aplicadas a containers criados posteriormente. Para atualizar containers existentes, é necessário recriá-los.

### Consultar logs

Visualizar as últimas linhas de um container:

```bash
sudo docker logs --tail 50 NOME_DO_CONTAINER
```

Acompanhar logs em tempo real:

```bash
sudo docker logs -f NOME_DO_CONTAINER
```

Consultar os logs dos serviços:

```bash
sudo docker logs --tail 50 infra-postgres
sudo docker logs --tail 50 beszel
sudo docker logs --tail 50 beszel-agent
sudo docker logs --tail 50 uptime-kuma
```

### Verificar a configuração de logging

Consultar o driver e as opções aplicadas:

```bash
sudo docker inspect --format \
  '{{.Name}} | driver={{.HostConfig.LogConfig.Type}} | config={{json .HostConfig.LogConfig.Config}}' \
  NOME_DO_CONTAINER
```

Consultar o tamanho atual dos arquivos:

```bash
for container in infra-postgres beszel beszel-agent uptime-kuma; do
    log_path=$(sudo docker inspect --format '{{.LogPath}}' "$container")
    echo "$container:"
    sudo du -h "$log_path"
done
```

A configuração de logging foi validada nos quatro containers do InfraLab.

### Armazenamento dos logs

O `systemd-journald` mantém registros persistentes em `/var/log/journal`, permitindo consultar eventos de inicializações anteriores.

O diretório `/run/log/journal` também existe e armazena registros temporários durante a execução do sistema.

Na auditoria realizada:

| Item | Resultado |
|---|---|
| Serviço `systemd-journald` | Ativo |
| Serviço `rsyslog` | Ativo |
| Armazenamento persistente | `/var/log/journal` |
| Espaço utilizado pelo journal | 40 MB |
| Espaço total em `/var/log` | 47 MB |
| Inicializações disponíveis | 4 |

A configuração local do journald não possui limites de armazenamento explicitamente definidos. O sistema utiliza os valores padrão do systemd.

Para consultar o espaço utilizado:

```bash
sudo journalctl --disk-usage
```

Para consultar o histórico de inicializações:

```bash
sudo journalctl --list-boots --no-pager
```

### Rotação dos logs

O `logrotate` é responsável pela rotação periódica dos arquivos de log.

A configuração global em `/etc/logrotate.conf` estabelece:

- Rotação semanal.
- Retenção de quatro rotações.
- Criação de novos arquivos após a rotação.
- Compressão desativada globalmente.

As configurações específicas ficam em `/etc/logrotate.d/`.

A configuração do rsyslog estabelece:

- Rotação semanal.
- Retenção de quatro arquivos antigos.
- Compressão dos arquivos rotacionados.
- Ignorar arquivos inexistentes ou vazios.
- Execução do procedimento de atualização do rsyslog após a rotação.

O agendamento é realizado pelo `logrotate.timer`, que foi identificado como ativo.

Para consultar a próxima execução:

```bash
systemctl list-timers logrotate.timer --no-pager
```

### Consulta e diagnóstico

Comandos úteis para consultar os registros:

```bash
# Logs gerais do sistema
sudo journalctl -n 100 --no-pager

# Logs do boot atual
sudo journalctl -b --no-pager

# Logs de uma inicialização anterior
sudo journalctl -b -1 --no-pager

# Logs de um serviço específico
sudo journalctl -u docker.service -n 100 --no-pager

# Logs do SSH
sudo journalctl -u ssh.service -n 100 --no-pager

# Espaço utilizado pelos logs
sudo journalctl --disk-usage
sudo du -sh /var/log
```

Para verificar a configuração do logrotate sem executar alterações:

```bash
sudo logrotate -d /etc/logrotate.conf
```

### Validação

- `systemd-journald` e `rsyslog` foram identificados como ativos.
- Os registros persistentes estão disponíveis em `/var/log/journal`.
- Foram encontrados registros de quatro inicializações.
- O timer do logrotate está ativo.
- A configuração do logrotate foi analisada em modo de depuração.
- Não foram identificados erros de configuração na análise realizada.

Durante a inicialização do sistema, o journald registrou um aviso de mensagens que não foram encaminhadas ao syslog. O evento foi identificado nos registros de inicialização e permanece como ponto de atenção para futuras verificações.

## Firewall e controle de acesso à rede

O servidor utiliza UFW como interface de gerenciamento do firewall, com regras implementadas por meio de iptables/nftables.

### Política padrão

Na auditoria realizada, o UFW estava ativo com as seguintes políticas:

| Direção | Política |
|---|---|
| Entrada (incoming) | Deny |
| Saída (outgoing) | Allow |
| Tráfego roteado (routed) | Deny |

O registro de eventos do firewall estava habilitado no nível `low`.

### Regras de entrada

As regras identificadas foram:

| Interface | Destino | Origem | Ação |
|---|---|---|---|
| `tailscale0` | TCP 22 | Qualquer dispositivo pela interface Tailscale | Allow |
| `br-infra-kuma` | `172.18.0.1:22` | `172.18.0.2` | Allow |
| `br-infra-kuma` | `172.18.0.1:8081` | `172.18.0.2` | Allow |

Também existe uma regra IPv6 permitindo SSH pela interface Tailscale.

As duas regras da rede Docker permitem a comunicação do container com serviços específicos do host.

### Portas e serviços expostos

Na auditoria, foram identificados os seguintes listeners:

| Serviço | Endereço de escuta | Porta |
|---|---|---|
| SSH | Todas as interfaces | TCP 22 |
| Beszel Hub | `127.0.0.1` | TCP 8090 |
| Uptime Kuma | `127.0.0.1` | TCP 3001 |
| Backup-check | `172.18.0.1` | TCP 8081 |
| Tailscale Serve | Interface Tailscale | TCP 443 e 8443 |
| Tailscale | Todas as interfaces | UDP 41641 |

Os serviços web Beszel e Uptime Kuma são publicados somente no loopback. O acesso remoto a eles ocorre pela infraestrutura privada do Tailscale.

### Integração com Docker

O Docker mantém suas próprias cadeias de encaminhamento, incluindo `DOCKER-USER` e `DOCKER-FORWARD`.

Na auditoria:

- A cadeia `DOCKER-USER` não possuía regras adicionais.
- As redes Docker possuíam regras próprias de encaminhamento.
- Beszel e Uptime Kuma estavam publicados somente em `127.0.0.1`.
- O agente Beszel não publicava portas diretamente no host.

A ausência de regras em `DOCKER-USER` não significa ausência de filtragem. O comportamento depende também das regras do UFW e das configurações de publicação das portas.

### Validação

Comandos utilizados durante a auditoria:

```bash
sudo ufw status verbose
sudo ufw status numbered
sudo iptables -S
sudo ip6tables -S
sudo iptables -S DOCKER-USER
sudo iptables -S DOCKER-FORWARD
sudo ss -lntup
sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'
```

Na auditoria realizada, não foram identificadas portas dos serviços web publicadas diretamente em todas as interfaces ou no endereço LAN do servidor.

As regras existentes foram mantidas, sem alterações durante a auditoria.

## Diagnóstico de rede

Esta seção reúne procedimentos para verificar interfaces, endereçamento, DHCP, roteamento, DNS e conectividade do servidor.

### Interfaces e endereços IP

Listar interfaces e endereços IPv4:

```bash
ip -br -4 addr
```

Consultar detalhes de uma interface:

```bash
networkctl status wlp1s0 --no-pager
```

Verificar o estado das interfaces:

```bash
ip -br link
```

### DHCP e gateway

Consultar a configuração de rede aplicada:

```bash
networkctl status wlp1s0 --no-pager
```

Consultar a concessão DHCP atual:

```bash
networkctl status wlp1s0 --no-pager
```

Verificar a rota padrão:

```bash
ip -4 route show default
```

Testar a comunicação com o gateway:

```bash
ping -c 4 192.168.1.1
```

### Roteamento

Consultar as rotas IPv4:

```bash
ip -4 route show
```

Consultar as regras de roteamento:

```bash
ip -4 rule show
```

Verificar a rota escolhida para um destino:

```bash
ip -4 route get 1.1.1.1
```

Verificar o caminho dos pacotes até um destino externo:

```bash
tracepath -4 -m 12 1.1.1.1
```

O comando permite observar os saltos intermediários e identificar alterações no Path MTU Discovery (PMTU). Alguns equipamentos podem não responder às sondagens, sem que isso represente necessariamente uma falha de conectividade.

Para verificar a rota até um dispositivo da Tailnet:

```bash
ip -4 route get <IP_TAILSCALE>
```

### Resolução DNS

Consultar o estado dos resolvedores:

```bash
resolvectl status
```

Consultar os servidores DNS de uma interface:

```bash
resolvectl status wlp1s0
```

Testar a resolução de um domínio público:

```bash
resolvectl query google.com
```

Testar a resolução de um dispositivo da Tailnet:

```bash
resolvectl query <NOME_DO_DISPOSITIVO>.<DOMINIO_TAILNET>
```

Verificar o resolvedor configurado em `/etc/resolv.conf`:

```bash
readlink -f /etc/resolv.conf
```

### Testes de conectividade

Testar a comunicação com o gateway:

```bash
ping -c 4 192.168.1.1
```

Testar a conectividade IPv4 com um destino externo:

```bash
ping -4 -c 4 1.1.1.1
```

Testar a resolução DNS e a conectividade por nome:

```bash
getent ahosts google.com
```

Verificar a conectividade com um dispositivo da Tailnet:

```bash
tailscale ping <IP_TAILSCALE>
```

Consultar o estado dos dispositivos:

```bash
tailscale status
```

### Diagnóstico de problemas

A interpretação dos resultados deve considerar as seguintes possibilidades:

| Sintoma | Verificação inicial |
|---|---|
| Interface sem endereço IPv4 | Estado da interface e concessão DHCP |
| Gateway inacessível | Interface Wi-Fi, sinal e conexão com o roteador |
| IP externo inacessível | Rota padrão e conectividade com o gateway |
| Domínio não resolve | `resolvectl status` e `resolvectl query` |
| Dispositivo da Tailnet inacessível | `tailscale status` e `tailscale ping` |
| Conexão via DERP | Verificar se a comunicação funciona e observar a latência |

Os comandos desta seção são destinados à consulta e ao diagnóstico. Alterações de rede devem ser realizadas somente após identificar a causa do problema.

### Agendamento do backup

O backup do InfraLab é executado diariamente às 03:00 pelo timer `infra-backup.timer`.

| Propriedade | Configuração |
|---|---|
| Unidade | `infra-backup.timer` |
| Agendamento | Diariamente às 03:00 |
| `Persistent` | `true` |
| Serviço acionado | `infra-backup.service` |
| Estado verificado | `active (waiting)` |

A opção `Persistent=true` permite que uma execução perdida enquanto o sistema estava desligado seja considerada quando o timer voltar a ficar ativo.

O serviço `infra-backup.service` utiliza `Type=oneshot`: executa o script de backup e termina. Por isso, seu estado `inactive (dead)` após uma execução bem-sucedida é esperado e não representa uma falha.

Para consultar o timer e sua próxima execução:

```bash
systemctl list-timers infra-backup.timer --no-pager
```

Para consultar o resultado da última execução:

```bash
sudo systemctl status infra-backup.service --no-pager
sudo journalctl -u infra-backup.service -n 50 --no-pager
```

### Verificador de backup

O serviço `backup-check.service` disponibiliza um endpoint HTTP de verificação do último backup.

Ele é executado continuamente com uma conta de sistema dedicada:

| Propriedade | Configuração |
|---|---|
| Usuário e grupo | `backup-check` |
| Tipo | `simple` |
| Reinicialização | `always` |
| Intervalo para reinício | 5 segundos |
| Script executado | `/usr/local/lib/backup-check/backup-check.py` |
| Endpoint | `172.18.0.1:8081/health` |

A conta `backup-check` não possui shell interativo nem diretório pessoal. O arquivo de status fica em `/var/lib/backup-check/last-backup.status`, com proprietário `root:backup-check` e permissão `640`. O diretório possui permissão `750`.

A unidade aplica restrições adicionais:

- `NoNewPrivileges=true`: impede a obtenção de novos privilégios.
- `ProtectSystem=strict`: restringe a escrita no sistema de arquivos.
- `ProtectHome=true`: restringe o acesso aos diretórios pessoais.
- `PrivateTmp=true`: fornece diretório temporário privado.
- `RestrictSUIDSGID=true`: restringe operações relacionadas a SUID e SGID.
- `CapabilityBoundingSet=`: remove as capabilities do processo.
- `RestrictAddressFamilies=AF_INET`: limita as famílias de endereços de rede permitidas.

O serviço foi validado como ativo, executando com a conta dedicada e respondendo HTTP 200 no endpoint `/health`. Uma rota inexistente respondeu HTTP 404.

Para consultar sua configuração e estado:

```bash
sudo systemctl status backup-check.service --no-pager
sudo systemctl cat backup-check.service
sudo systemd-analyze security backup-check.service
```

A análise de segurança retornou nível de exposição `5.2 MEDIUM`. Esse resultado representa a avaliação da ferramenta, não uma garantia absoluta de segurança.

### Validação e diagnóstico

Comandos úteis para a administração das unidades:

```bash
# Estado geral do systemd
systemctl is-system-running

# Unidades com falha
sudo systemctl --failed --no-pager

# Serviços em execução
systemctl list-units --type=service --state=running --no-pager

# Timers ativos
systemctl list-timers --no-pager

# Logs de uma unidade específica
sudo journalctl -u backup-check.service -n 50 --no-pager
```

A gravação do novo arquivo de status pelo próximo backup agendado ainda precisa ser validada após a alteração do script. Portanto, o funcionamento do endpoint foi testado, mas a integração completa com a próxima execução do backup permanece pendente de confirmação.

## Restauração e recuperação

### Localização dos backups

Os backups locais ficam em:

`/srv/infra-lab/backups/`

Existem duas versões dos arquivos:

- `.tar.gz`: arquivo compactado original.
- `.tar.gz.age`: arquivo criptografado para armazenamento externo.

A chave privada age deve ser preservada separadamente do servidor.

### Verificação do arquivo

Listar o conteúdo de um backup:

    sudo tar -tzf /srv/infra-lab/backups/ARQUIVO.tar.gz

Verificar a integridade do arquivo:

    sudo tar -tzf /srv/infra-lab/backups/ARQUIVO.tar.gz > /dev/null \
      && echo "ARQUIVO ÍNTEGRO"

### Extração em diretório separado

Nunca extraia um backup diretamente sobre os dados de produção durante um teste.

Criar um diretório protegido:

    sudo mkdir -m 700 /srv/infra-lab/restore-test

Extrair o arquivo:

    sudo tar -xzf /srv/infra-lab/backups/ARQUIVO.tar.gz \
      -C /srv/infra-lab/restore-test

Os arquivos restaurados podem conter bancos de dados, credenciais e chaves privadas. Mantenha o diretório protegido.

### Verificação dos bancos SQLite

Os bancos utilizados pelos serviços são:

- Beszel: `data/beszel/data.db`
- Beszel: `data/beszel/auxiliary.db`
- Uptime Kuma: `data/uptime-kuma/kuma.db`

Verificar a integridade dos bancos em modo somente leitura:

    sudo python3 - <<'PY'
    import sqlite3
    from pathlib import Path

    base = Path("/srv/infra-lab/restore-test/data")

    databases = [
        base / "beszel/data.db",
        base / "beszel/auxiliary.db",
        base / "uptime-kuma/kuma.db",
    ]

    for db in databases:
        print(f"\n{db.name}:")
        uri = db.resolve().as_uri() + "?mode=ro"

        with sqlite3.connect(uri, uri=True) as conn:
            result = conn.execute("PRAGMA integrity_check").fetchone()[0]

        print(result)
    PY

O resultado esperado para cada banco é `ok`.

### Restauração do PostgreSQL

O dump lógico do PostgreSQL fica na raiz do arquivo TAR, com o nome `postgres.dump`.

Validar a estrutura do dump sem restaurá-lo:

    sudo tar -xOzf /srv/infra-lab/backups/ARQUIVO.tar.gz postgres.dump |
      sudo docker exec -i infra-postgres pg_restore --list > /dev/null

Para testar a restauração, utilizar um banco temporário, sem modificar o banco de produção.

Criar um banco de teste:

    sudo docker exec infra-postgres \
      createdb -U inframonitor inframonitor_restore_test

Restaurar o dump:

    sudo tar -xOzf /srv/infra-lab/backups/ARQUIVO.tar.gz postgres.dump |
      sudo docker exec -i infra-postgres \
        pg_restore --exit-on-error --no-owner \
        -U inframonitor -d inframonitor_restore_test

Verificar as tabelas restauradas:

    sudo docker exec infra-postgres \
      psql -U inframonitor -d inframonitor_restore_test -c '\dt'

Remover o banco temporário após a validação:

    sudo docker exec infra-postgres \
      dropdb --if-exists -U inframonitor inframonitor_restore_test

O parâmetro `--no-owner` evita exigir que os proprietários originais existam no ambiente de teste. Os objetos restaurados ficam associados ao usuário utilizado na restauração.

Nunca execute o teste diretamente sobre o banco de produção.

O teste realizado em 29/12/2026 confirmou que o dump podia ser restaurado em um banco temporário sem erros. Como o banco de origem ainda não possuía tabelas ou registros do InfraMonitor, a recuperação de dados reais deverá ser validada novamente após o início da utilização do banco pela aplicação.

### Teste isolado das aplicações

A restauração deve ser testada sem interferir nos serviços de produção.

Cuidados:

- Não iniciar diretamente os arquivos Compose originais extraídos do backup.
- Criar um Compose separado, com diretórios de dados exclusivos.
- Utilizar portas locais diferentes das portas de produção.
- Não conectar a cópia de teste às redes de produção.
- Bloquear a saída externa da rede de teste antes de iniciar as aplicações.

No teste realizado em 29/12/2026:

| Serviço | Porta de teste | Resultado |
|---|---:|---|
| Beszel | 18090 | HTTP 200 |
| Uptime Kuma | 13001 | HTTP 302 |

As duas portas foram vinculadas exclusivamente a `127.0.0.1`.

Os três bancos SQLite passaram no teste de integridade. Beszel iniciou com os dados recuperados e Uptime Kuma conectou ao banco restaurado.

### Limitações do teste

O Beszel Agent não foi iniciado durante o teste, pois utiliza rede do host, socket do Docker e credenciais externas.

Também não foi realizado um teste completo de reconstrução do servidor a partir de uma instalação limpa.

Portanto, a restauração do Agent e a recuperação integral do ambiente ainda precisam ser validadas separadamente.

### Limpeza do ambiente de teste

Após concluir a validação, remover os containers e a rede de teste:

    sudo docker compose \
      -p infra-restore-20261229 \
      -f /srv/infra-lab/restore-test-2026-12-29/compose.restore.yaml \
      down

A remoção dos containers não apaga os dados dos diretórios vinculados.

Antes de remover o diretório de restauração, confirme que não há mais necessidade de consultar os arquivos recuperados.

A rede de teste foi criada manualmente como uma rede externa ao Compose. Após remover os containers, remova também as regras temporárias de firewall e a rede:

    sudo iptables -D DOCKER-USER -s 172.20.0.0/16 -j DROP
    sudo iptables -D DOCKER-USER -s 172.20.0.0/16 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
    sudo iptables -D DOCKER-USER -s 172.20.0.0/16 -d 172.20.0.0/16 -j ACCEPT
    sudo docker network rm infra-restore-20261229
