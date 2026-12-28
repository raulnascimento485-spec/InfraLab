Infrastructure Lab

Laboratório pessoal de infraestrutura e administração de sistemas, desenvolvido para estudar e implementar práticas de Linux, redes, containerização, observabilidade, automação e confiabilidade.

Objetivos

- Administrar um servidor Linux remotamente.
- Implementar serviços utilizando Docker e Docker Compose.
- Monitorar disponibilidade e recursos do sistema.
- Automatizar tarefas administrativas.
- Implementar backups criptografados e recuperação de dados.
- Documentar decisões técnicas e procedimentos operacionais.

Infraestrutura física

Componente| Especificação
Equipamento| Dell Inspiron 11-3168
Processador| Intel Pentium N3710
Núcleos| 4
Memória RAM| 4 GB
Armazenamento| SSD de aproximadamente 224 GB

Software e tecnologias

Categoria| Tecnologia
Sistema operacional| Ubuntu Server 26.04 LTS
Acesso remoto| OpenSSH
Rede privada| Tailscale
Firewall| UFW
Containerização| Docker Engine
Orquestração| Docker Compose
Monitoramento| Uptime Kuma
Métricas| Beszel
Automação| Bash e systemd
Criptografia| age
Notificações| Telegram Bot API

Serviços implementados

Uptime Kuma

Monitoramento de disponibilidade dos serviços e notificações de incidentes.

Beszel

Monitoramento de recursos e métricas do servidor.

Backup

Rotina automatizada de backup, validação, criptografia e envio externo.

Confiabilidade

- Backups automatizados diariamente.
- Retenção local de 14 dias.
- Criptografia utilizando age.
- Armazenamento externo pelo Telegram.
- Monitoramento da saúde dos backups.
- Testes de integridade e recuperação.

Estrutura do projeto

infra-lab/
├── backups/
├── compose/
│   ├── beszel/
│   ├── beszel-agent/
│   └── uptime-kuma/
├── data/
├── docs/
└── README.md

Segurança

- Acesso administrativo remoto por SSH.
- Conectividade privada via Tailscale.
- Firewall com política de entrada restritiva.
- Serviços web publicados somente em loopback e acessados pelo Tailscale Serve.
- Credenciais e dados persistentes mantidos fora da documentação pública.

Status

Infraestrutura principal implementada. Documentação técnica e revisão final em andamento.
