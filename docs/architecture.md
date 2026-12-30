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

O PostgreSQL é executado em um container dedicado (`infra-postgres`) e utiliza a rede Docker `infra-db`.

O banco `inframonitor` armazena os dados do projeto InfraMonitor. Seus dados persistentes ficam em `data/postgres`, com acesso restrito ao usuário do PostgreSQL por meio de ACLs.

A porta do PostgreSQL não é publicada no host. A comunicação com o banco ocorre pela rede Docker dedicada.

## Redes e comunicação

Os serviços utilizam diferentes modos de rede:

- `beszel_default`: rede bridge do Beszel.
- `infra-kuma`: rede bridge do Uptime Kuma.
- `host`: modo de rede utilizado pelo Beszel Agent.

O Beszel Agent utiliza a rede do host e se conecta ao painel por meio de `http://localhost:8090`.

O agente também utiliza o socket Unix `/beszel_socket/beszel.sock` para comunicação com o ambiente Beszel.

### Rede local e endereçamento

O servidor utiliza uma interface Wi-Fi para comunicação com a rede local.

A configuração IPv4 é obtida automaticamente por DHCP, fornecido pelo roteador da rede.

| Parâmetro | Configuração |
|---|---|
| Interface física | `wlp1s0` |
| Tipo de conexão | Wi-Fi |
| Endereço IPv4 | `192.168.1.x/24` |
| Gateway padrão | `192.168.1.1` |
| Servidor DNS local | `192.168.1.1` |
| MTU | `1500` |

O endereço IPv4 é atribuído pelo DHCP. O servidor utiliza o gateway da rede local para alcançar destinos externos.

As redes Docker possuem sub-redes privadas independentes:

| Rede | Sub-rede | Gateway |
|---|---|---|
| `bridge` | `172.17.0.0/16` | `172.17.0.1` |
| `infra-kuma` | `172.18.0.0/16` | `172.18.0.1` |
| `beszel_default` | `172.19.0.0/16` | `172.19.0.1` |

A rede `infra-kuma` permite a comunicação entre o Beszel Hub e o Uptime Kuma. O Beszel Hub também participa da rede `beszel_default`.

### Roteamento e resolução DNS

O roteamento IPv4 utiliza a rota padrão fornecida pelo DHCP:

- Destinos da rede local são alcançados diretamente pela interface Wi-Fi.
- Destinos externos utilizam o gateway da rede local.
- As sub-redes Docker possuem rotas internas associadas às respectivas bridges.
- Os dispositivos da Tailnet são alcançados pela interface virtual `tailscale0`.

O Tailscale utiliza roteamento próprio para encaminhar o tráfego entre os dispositivos autorizados, sem substituir a rota padrão da rede local.

A resolução DNS utiliza o `systemd-resolved`:

- Consultas DNS convencionais são encaminhadas ao servidor DNS da rede local.
- Consultas referentes ao domínio privado da Tailnet são direcionadas ao DNS do Tailscale.
- O `systemd-resolved` utiliza um resolvedor local em modo stub.

O domínio privado da Tailnet e seus endereços não são publicados nesta documentação.

### Comunicação pela Tailnet

A comunicação administrativa entre os dispositivos ocorre por meio da rede privada do Tailscale.

O servidor e os dispositivos clientes recebem endereços IPv4 privados da faixa `100.64.0.0/10`.

O Tailscale pode estabelecer conexões diretas entre dispositivos ou utilizar servidores DERP como retransmissores quando uma conexão direta não está disponível.

O uso de DERP mantém a comunicação funcional, embora possa aumentar a latência em comparação com uma conexão direta.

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
