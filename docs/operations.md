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
