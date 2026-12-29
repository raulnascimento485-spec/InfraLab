InfraLab

Laboratório pessoal de infraestrutura e administração de sistemas, desenvolvido para estudar e implementar práticas de Linux, redes, containerização, observabilidade, automação e confiabilidade.

Objetivos

- Administrar um servidor Linux remotamente.
- Implementar serviços utilizando Docker e Docker Compose.
- Monitorar a disponibilidade e os recursos do sistema.
- Automatizar tarefas administrativas.
- Implementar backups criptografados e procedimentos de recuperação.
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

Monitoramento de disponibilidade dos serviços, com notificações de incidentes e recuperação.

Beszel

Monitoramento de recursos e métricas do servidor, permitindo acompanhar o comportamento da infraestrutura.

Backup

Rotina automatizada para geração, validação, criptografia e envio externo de backups.

Confiabilidade e recuperação

- Backups automatizados diariamente.
- Retenção local de 14 dias.
- Criptografia utilizando age.
- Armazenamento externo por meio do Telegram.
- Monitoramento da saúde dos backups.
- Testes de integridade e recuperação dos arquivos.

Estrutura do projeto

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

«Diretórios com dados persistentes e arquivos de backup são mantidos fora do controle de versão.»

Segurança

- Acesso administrativo remoto por SSH.
- Conectividade privada via Tailscale.
- Firewall com política restritiva para conexões de entrada.
- Serviços web publicados somente em loopback e acessados pelo Tailscale Serve.
- Credenciais e dados persistentes mantidos fora da documentação pública e do controle de versão.

Status do projeto

Infraestrutura principal implementada.

Monitoramento, automação e rotina de backups estão operacionais. Documentação técnica e revisão final em andamento.

---

Projeto desenvolvido para aprendizado prático de administração de sistemas, infraestrutura Linux e operações de TI.
