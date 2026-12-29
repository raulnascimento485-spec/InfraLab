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
