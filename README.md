# InfraLab

Laboratório pessoal de infraestrutura e administração de sistemas, desenvolvido para estudar e implementar práticas de **Linux, redes, containerização, observabilidade, automação e confiabilidade**.

## Objetivos

- Administrar um servidor Linux remotamente.
- Implementar serviços utilizando Docker e Docker Compose.
- Monitorar a disponibilidade e os recursos do sistema.
- Automatizar tarefas administrativas.
- Implementar backups criptografados e procedimentos de recuperação.
- Documentar decisões técnicas e procedimentos operacionais.

## Infraestrutura física

| Componente | Especificação |
|---|---|
| Equipamento | Dell Inspiron 11-3168 |
| Processador | Intel Pentium N3710 |
| Núcleos | 4 |
| Memória RAM | 4 GB |
| Armazenamento | SSD de aproximadamente 224 GB |

## Conectividade

- Conexão física do servidor à rede doméstica por Wi-Fi de 2,4 GHz.
- Adaptador Wi-Fi: Qualcomm Atheros QCA9565/AR9565, utilizando o driver `ath9k`.
- Não há conexão Ethernet física em uso.
- Administração remota por SSH, utilizando Tailscale.

## Topologia de rede

```text
                         INTERNET
                            |
                    Roteador doméstico
                       192.168.1.1
                            |
                       Wi-Fi 2,4 GHz
                            |
                  Dell Inspiron 11-3168
                     Ubuntu Server
                       192.168.1.9
                            |
                    Docker / Serviços
                            |
                       Tailscale
                       /       \
                 Servidor     Dispositivos
                              autorizados
```

O Tailscale fornece conectividade privada entre dispositivos autorizados, permitindo administrar o servidor mesmo quando o cliente está em outra rede, inclusive usando dados móveis.

### Configuração IPv4

| Parâmetro | Configuração |
|---|---|
| Interface física | `wlp1s0` |
| Endereço IPv4 observado | `192.168.1.9/24` |
| Sub-rede | `192.168.1.0/24` |
| Gateway padrão | `192.168.1.1` |
| Atribuição de endereço | DHCP |
| MTU | 1500 |

O endereço `192.168.1.9` é atribuído dinamicamente pelo DHCP e pode mudar. Não foi configurada reserva DHCP no roteador nem endereço estático no servidor.

### Interfaces e redes virtuais

| Interface / rede | Finalidade |
|---|---|
| `wlp1s0` | Interface Wi-Fi física |
| `tailscale0` | Interface virtual do Tailscale |
| `docker0` | Bridge padrão Docker (`172.17.0.0/16`) |
| `br-infra-kuma` | Rede bridge Docker (`172.18.0.0/16`) |
| `br-414731acd9b1` | Rede bridge Docker (`172.19.0.0/16`) |
| `veth*` | Interfaces virtuais dos containers |

Os nomes e endereços das interfaces virtuais podem mudar quando redes ou containers forem recriados.

## Software e tecnologias

| Categoria | Tecnologia |
|---|---|
| Sistema operacional | Ubuntu Server 26.04 LTS |
| Acesso remoto | OpenSSH |
| Rede privada | Tailscale |
| Firewall | UFW |
| Containerização | Docker Engine |
| Orquestração | Docker Compose |
| Monitoramento | Uptime Kuma |
| Métricas | Beszel |
| Automação | Bash e systemd |
| Criptografia | age |
| Notificações | Telegram Bot API |

## Serviços implementados

### Uptime Kuma

Monitoramento de disponibilidade dos serviços, com notificações de incidentes e recuperação.

### Beszel

Monitoramento de recursos e métricas do servidor, permitindo acompanhar o comportamento da infraestrutura.

### Backup

Rotina automatizada para geração, validação, criptografia e envio externo de backups.

## Confiabilidade e recuperação

- Backups automatizados diariamente.
- Retenção local de 14 dias.
- Criptografia utilizando age.
- Armazenamento externo por meio do Telegram.
- Monitoramento da saúde dos backups.
- Validação de integridade, descriptografia e inspeção do conteúdo dos arquivos.

## Estrutura do projeto

```text
InfraLab/
├── backups/
│   ├── backup-check.py
│   └── backup.sh
├── compose/
│   ├── beszel/
│   │   └── compose.yaml
│   ├── beszel-agent/
│   │   └── compose.yaml
│   └── uptime-kuma/
│       └── compose.yaml
├── data/
├── docs/
├── .gitignore
└── README.md
