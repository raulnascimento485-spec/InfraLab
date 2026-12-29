# Arquitetura do InfraLab

## Visão geral

O InfraLab utiliza Docker Compose para executar serviços de monitoramento em um servidor Ubuntu Server.

O acesso remoto é realizado por meio do Tailscale, sem necessidade de expor diretamente os serviços à internet.

## Componentes

| Componente | Responsabilidade |
|---|---|
| Uptime Kuma | Monitoramento de disponibilidade dos serviços |
| Beszel | Dashboard de métricas e recursos do servidor |
| Beszel Agent | Coleta de métricas do host para o Beszel |
| Docker Compose | Gerenciamento dos containers |
| Tailscale | Conectividade privada entre dispositivos |
| Tailscale Serve | Acesso HTTPS aos painéis pela Tailnet |

## Redes e comunicação

Os serviços utilizam diferentes modos de rede:

- `beszel_default`: rede bridge do Beszel.
- `infra-kuma`: rede bridge do Uptime Kuma.
- `host`: modo de rede utilizado pelo Beszel Agent.

O Beszel Agent utiliza a rede do host e se conecta ao painel por meio de `http://localhost:8090`.

O agente também utiliza o socket Unix `/beszel_socket/beszel.sock` para comunicação com o ambiente Beszel.

## Acesso remoto

O Tailscale Serve encaminha as requisições HTTPS para os serviços locais:

| Serviço | Endereço local |
|---|---|
| Beszel | `127.0.0.1:8090` |
| Uptime Kuma | `127.0.0.1:3001` |

Os serviços são vinculados ao endereço de loopback, evitando sua publicação direta na interface de rede local.

O acesso é restrito aos dispositivos autorizados na Tailnet.

### Administração via SSH

A administração do servidor é realizada pela conta `raul`, por meio de SSH sobre a rede privada do Tailscale.

A autenticação utiliza exclusivamente chaves públicas Ed25519:

| Dispositivo | Identificação da chave |
|---|---|
| Poco X6 Pro | `poco-x6-pro` |
| Desktop CachyOS | `cachyos-infra-lab` |

As chaves públicas autorizadas ficam em `~/.ssh/authorized_keys` no servidor. As respectivas chaves privadas permanecem nos dispositivos clientes e são protegidas por passphrase.

A configuração efetiva do OpenSSH estabelece:

- `PasswordAuthentication no`: autenticação por senha desabilitada.
- `PubkeyAuthentication yes`: autenticação por chave pública habilitada.
- `KbdInteractiveAuthentication no`: autenticação interativa desabilitada.
- `PermitRootLogin no`: login SSH direto como root desabilitado.
- `MaxAuthTries 3`: limite de três tentativas de autenticação.

A configuração local está em `/etc/ssh/sshd_config.d/00-local-hardening.conf`, carregada antes das configurações do Cloud-Init.

A configuração foi validada com `sshd -t` e `sshd -T`, e o acesso por chave foi testado com sucesso a partir dos dois dispositivos.

## Diagrama simplificado

```text
Dispositivos autorizados
          |
       Tailscale
          |
    Tailscale Serve
       /       \
   Beszel    Uptime Kuma
     |           |
 beszel_default  infra-kuma
     |
  localhost:8090
     |
 Beszel Agent
  (host network)
     |
  Unix socket
```

*Nota: o diagrama representa os componentes, não todas as conexões de rede entre eles.*

## Topologia física

O laboratório utiliza a rede doméstica compartilhada, fornecida por um roteador com conectividade Wi-Fi de 2,4 GHz, Wi-Fi de 5 GHz e Ethernet.

| Equipamento | Conexão | Utilização |
|---|---|---|
| Dell Inspiron 11-3168 | Wi-Fi 2,4 GHz | Ubuntu Server / InfraLab |
| Desktop | Ethernet | CachyOS / Administração e desenvolvimento |
| Dispositivos domésticos | Wi-Fi 5 GHz | Uso pessoal, familiar e visitas |
| Poco X6 Pro | Wi-Fi ou rede móvel | Administração remota via Termux, Tailscale e SSH |

O gateway da rede doméstica é `192.168.1.1`. O servidor Dell utiliza o endereço `192.168.1.9`.

A banda de 5 GHz atende aos dispositivos domésticos e não representa um equipamento dedicado ao laboratório.

O acesso remoto ao servidor é realizado por meio do Tailscale, permitindo administração mesmo fora da rede local.
