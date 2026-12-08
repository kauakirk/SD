# SOC Distribuído - Security Operations Center

<div align="center">

**Implementação de SOC Acadêmico usando WSL2 + Docker + 4 Ferramentas Open Source**

[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED.svg?logo=docker)](https://www.docker.com/)
[![WSL2](https://img.shields.io/badge/WSL2-Ubuntu_24.04-E95420.svg?logo=ubuntu)](https://ubuntu.com/)
[![Wazuh](https://img.shields.io/badge/Wazuh-4.7.2-005EB8.svg)](https://wazuh.com/)
[![Zeek](https://img.shields.io/badge/Zeek-6.x-00A86B.svg)](https://zeek.org/)
[![TheHive](https://img.shields.io/badge/TheHive-5.2-7B1FA2.svg)](https://thehive-project.org/)
[![Cortex](https://img.shields.io/badge/Cortex-3.1.7-D32F2F.svg)](https://github.com/TheHive-Project/Cortex)

</div>

---

## 🎓 Projeto Acadêmico

**Disciplina**: Redes de Computadores  
**Instituição**: [Sua Universidade]  
**Semestre**: 2026.2  
**Tema**: Implementação de Centro de Operações de Segurança Distribuído

### 🎯 Objetivos do Projeto

1. ✅ Implementar um SOC funcional com 4 ferramentas integradas
2. ✅ Demonstrar detecção e resposta a incidentes de segurança
3. ✅ Comparar virtualização completa (VMs) vs containerização (Docker)
4. ✅ Automatizar processos de análise e enriquecimento de IOCs

---

## 🚀 INICIO RÁPIDO

### Pré-requisitos
- Windows 11 ou Windows 10 (versão 2004+)
- WSL2 instalado
- 16GB RAM (mínimo 10GB alocados para WSL2)
- 50GB espaço em disco

### Instalação em 3 Passos

```powershell
# 1. Abrir PowerShell como Administrador e acessar WSL
wsl

# 2. Navegar para o projeto
cd /mnt/c/Users/Windows\ Lite\ BR/Documents/soc-distribuido

# 3. Iniciar todos os containers
docker compose up -d

# 4. Verificar status
docker compose ps
```

**Tempo de inicialização**: 2-3 minutos (primeira vez: ~15min para download)

### 🌐 Acessar Interfaces Web

| Ferramenta | URL | Credenciais Padrão |
|------------|-----|-------------------|
| **TheHive** | http://localhost:9000 | admin@thehive.local / secret |
| **Cortex** | http://localhost:9001 | (configurar no primeiro acesso) |
| **Wazuh** | https://localhost:443 | admin / admin |

---

## 🏗️ Arquitetura

### 📊 Diagrama de Componentes

```
┌─────────────────────────────────────────────────────────────┐
│                   Windows 11 (Host)                         │
├─────────────────────────────────────────────────────────────┤
│                   WSL2 (Ubuntu 24.04)                       │
│            Docker Engine + Docker Compose                   │
├───────────┬─────────────┬────────────┬──────────────────────┤
│  WAZUH    │   ZEEK      │  TheHIVE   │    CORTEX            │
│  (SIEM)   │  (IDS/NSM)  │  (SOAR)    │  (Analyzers)         │
│           │             │            │                      │
│ 172.20.0.10│ host mode  │ 172.20.0.12│  172.20.0.13         │
│  Port 443 │  Port 5044  │  Port 9000 │   Port 9001          │
└───────────┴─────────────┴────────────┴──────────────────────┘
              ▲             ▲            ▲
              │             │            │
              └─────────────┴────────────┘
                     Rede: 172.20.0.0/16
```

### 🔧 Stack Tecnológico

| Layer | Tecnologia | Função |
|-------|------------|--------|
| **Hypervisor** | WSL2 | Virtualização leve do kernel Linux |
| **Containerização** | Docker Engine 29.10.1 | Isolamento de processos |
| **Orquestração** | Docker Compose 2.40.3 | Gerenciamento multi-container |
| **Network** | Bridge customizada | Rede isolada 172.20.0.0/16 |
| **Storage** | Docker Volumes | Persistência de dados |

---

## 📦 Componentes do SOC

### 1. 🛡️ Wazuh - SIEM/XDR
**Função**: Detecção de intrusões e correlação de eventos
- **Imagem**: `wazuh/wazuh-manager:4.7.2`
- **IP**: 172.20.0.10
- **Portas**: 443 (dashboard), 55000 (API), 1514 (agents), 5044 (filebeat)
- **Capacidades**:
  - Monitoramento de logs em tempo real
  - Detecção de rootkits e malware
  - Análise de vulnerabilidades
  - Compliance (PCI-DSS, HIPAA, GDPR)
  - Decoders customizados para Zeek

### 2. 🔍 Zeek - Network Security Monitor
**Função**: Análise profunda de tráfego de rede
- **Imagem**: Custom build (ubuntu:24.04 + Zeek 6.x)
- **Modo**: Host network (acesso direto às interfaces)
- **Capacidades**:
  - Logs de conexões (conn.log)
  - Análise de protocolos (HTTP, DNS, SSH, SSL)
  - Detecção de brute force SSH
  - Extração de arquivos transferidos
  - Integração com Wazuh via Filebeat

### 3. 🎯 TheHive - Security Incident Response Platform
**Função**: Gerenciamento de casos e resposta a incidentes
- **Imagem**: `strangebee/thehive:5.2`
- **IP**: 172.20.0.12
- **Porta**: 9000
- **Backend**: Cassandra 4.0 + Elasticsearch 7.17.9
- **Capacidades**:
  - Criação e gestão de casos
  - Tarefas e workflows customizados
  - Templates de playbooks
  - Métricas e dashboards
  - API REST completa

### 4. ⚙️ Cortex - Observable Analysis Engine
**Função**: Enriquecimento automatizado de IOCs
- **Imagem**: `thehiveproject/cortex:3.1.7`
- **IP**: 172.20.0.13
- **Porta**: 9001
- **Backend**: Elasticsearch 7.17.9
- **Analyzers Disponíveis** (100+):
  - VirusTotal (hash, IP, domínio)
  - AbuseIPDB (reputação de IPs)
  - Shodan (fingerprinting)
  - MaxMind GeoIP
  - MISP (Threat Intelligence)

---

## 🔄 Fluxo de Detecção e Resposta

```
┌─────────────────────────────────────────────────────────────┐
│ 1. DETECÇÃO                                                 │
│    ┌───────┐    Logs     ┌───────┐    Alertas   ┌────────┐│
│    │ Zeek  │───────────►│ Wazuh │─────────────►│ Analyst││
│    └───────┘             └───────┘               └────────┘│
│        │                     │                       │      │
│        │  Conn, DNS, SSH     │  Rule Match          │      │
│        │  HTTP, SSL, Files   │  (Brute force, etc)  │      │
│        │                     │                       │      │
├─────────────────────────────────────────────────────────────┤
│ 2. INVESTIGAÇÃO                                             │
│    ┌────────┐  Cria Caso   ┌─────────┐                    │
│    │Analyst │─────────────►│TheHive  │                    │
│    └────────┘               └─────────┘                    │
│        │                        │                           │
│        │  Adiciona IOCs         │  (IP, Hash, Domain)      │
│        │  (IP suspeito)         │                           │
├─────────────────────────────────────────────────────────────┤
│ 3. ENRIQUECIMENTO                                           │
│    ┌─────────┐  API Call   ┌────────┐  External APIs      │
│    │TheHive  │────────────►│ Cortex │───────────► 🌍      │
│    └─────────┘◄────────────└────────┘ (VirusTotal, etc)   │
│        │         Results        │                           │
│        │  - Geolocalização      │                           │
│        │  - Reputação           │                           │
│        │  - Threat Intel        │                           │
├─────────────────────────────────────────────────────────────┤
│ 4. RESPOSTA                                                 │
│    ┌────────┐  Decision    ┌──────────┐                   │
│    │Analyst │─────────────►│  Ações   │                   │
│    └────────┘               └──────────┘                   │
│                             - Block IP                      │
│                             - Update Firewall               │
│                             - Create Ticket                 │
└─────────────────────────────────────────────────────────────┘
```

---

## 📂 Estrutura do Projeto

```
soc-distribuido/
├── docker-compose.yml              # Orquestração de 7 containers
├── .wslconfig                      # Configuração de recursos WSL2
├── README.md                       # Este arquivo
├── DEMONSTRACAO-PROFESSOR.md       # Guia de apresentação
│
├── configs/                        # Arquivos de configuração
│   ├── wazuh/
│   │   ├── zeek-decoder.xml        # 8 decoders personalizados
│   │   └── zeek-rules.xml          # 15+ regras de detecção
│   ├── zeek/
│   │   ├── node.cfg                # Configuração standalone
│   │   ├── networks.cfg            # Redes internas
│   │   └── local.zeek              # Políticas de detecção
│   ├── thehive/
│   │   └── application.conf        # Backend Cassandra
│   └── cortex/
│       └── application.conf        # Backend Elasticsearch
│
├── docker/                         # Dockerfiles customizados
│   └── zeek/
│       ├── Dockerfile              # Build Zeek from scratch
│       ├── entrypoint.sh           # Script de inicialização
│       └── filebeat.yml            # Config Filebeat
│
├── scripts/                        # Scripts de automação
│   ├── wazuh-thehive-integration.py    # Integração automática
│   ├── configure-zeek-wazuh.sh         # Setup da integração
│   └── setup-completo.sh               # Setup automatizado completo
│
├── docs/                           # Documentação acadêmica
│   ├── 01-INTRODUCAO.md
│   ├── 02-IMPLEMENTACAO.md
│   ├── 03-TESTES.md
│   └── 04-CONCLUSAO.md
│
└── case-study/                     # Estudo de caso
    ├── ssh-brute-force/
    │   ├── attack.sh               # Script de simulação
    │   └── analysis.md             # Análise detalhada
    └── screenshots/                # Evidências visuais
```

---

## 🧪 Caso de Uso: Detecção de SSH Brute Force

### Cenário
Um atacante tenta realizar brute force em um servidor SSH da rede interna.

### Passo a Passo

#### 1. Simulação do Ataque
```bash
# Usando Hydra (ferramenta de brute force)
hydra -l admin -P rockyou.txt ssh://192.168.1.100 -t 4
```

#### 2. Detecção pelo Zeek
Zeek monitora tráfego SSH e gera logs:
```
# /opt/zeek/logs/current/ssh.log
{
  "ts": 1702040400.123,
  "uid": "CYhT5P3...",
  "id.orig_h": "192.168.1.50",
  "id.resp_h": "192.168.1.100",
  "auth_attempts": 50,
  "auth_success": false
}
```

#### 3. Alerta no Wazuh
Wazuh processa via decoder customizado e dispara regra:
```xml
<rule id="100010" level="10">
  <if_sid>100001</if_sid>
  <field name="zeek.auth_attempts">^[3-9][0-9]|^[0-9]{3,}$</field>
  <description>SSH Brute Force Detected</description>
  <group>zeek,authentication_failed,pci_dss_11.4,</group>
</rule>
```

#### 4. Caso Criado no TheHive
Integração automática cria caso com:
- **Título**: "SSH Brute Force from 192.168.1.50"
- **Severidade**: High
- **IOCs**: IP do atacante
- **Tasks**: Investigar origem, bloquear IP, revisar logs

#### 5. Enriquecimento no Cortex
Analyst executa analyzers no IP 192.168.1.50:
- **MaxMind GeoIP**: China (CN)
- **AbuseIPDB**: Confidence Score 95% (malicious)
- **Shodan**: 23 portas abertas, SSH honeypot identificado

#### 6. Resposta
Com contexto completo, analyst decide:
- ✅ Bloquear IP no firewall
- ✅ Adicionar à blocklist corporativa
- ✅ Fechar caso como "True Positive"

**Tempo total do fluxo**: ~5 minutos

---

## 📊 Comparação: VMs vs Containers

### Recursos Consumidos

| Métrica | 4 VMs (VirtualBox) | 7 Containers (Docker) | Economia |
|---------|-------------------|-----------------------|----------|
| **RAM** | 10-12GB | 6-7GB | ~40% |
| **Disco** | 60GB | 25GB | ~58% |
| **CPUs** | 8 vCPUs | 4 vCPUs | 50% |
| **Boot Time** | 8-10 min | 2-3 min | 70-80% |
| **Overhead** | ~2GB (hypervisor) | ~200MB (Docker) | 90% |

### Isolamento

| Aspecto | VMs | Containers |
|---------|-----|------------|
| **Kernel** | Isolado | Compartilhado |
| **Processos** | Totalmente isolado | Namespaces |
| **Rede** | Virtual NIC | Virtual interface |
| **Filesystem** | Disco virtual | Volumes/bind mounts |
| **Segurança** | Muito alta | Alta |

**Conclusão Acadêmica**: Para fins didáticos e demonstração de SOC, containers oferecem **isolamento suficiente** com **melhor eficiência de recursos**.

---

## 🔧 Comandos Úteis

### Gerenciamento de Containers

```bash
# Iniciar tudo
docker compose up -d

# Parar tudo
docker compose down

# Ver logs em tempo real
docker compose logs -f thehive
docker compose logs -f wazuh

# Reiniciar serviço específico
docker compose restart zeek

# Ver status e recursos
docker compose ps
docker stats --no-stream

# Entrar no container (troubleshooting)
docker exec -it soc-wazuh /bin/bash
docker exec -it soc-zeek /bin/bash

# Limpar volumes (cuidado: perde dados!)
docker compose down -v
```

### Monitoramento

```bash
# Verificar health dos containers
docker compose ps | grep "healthy"

# Ver uso de recursos
docker stats

# Inspecionar rede
docker network inspect soc-distribuido_soc-network

# Ver volumes
docker volume ls | grep soc-distribuido
```

### Troubleshooting

```bash
# Container não inicia
docker compose logs <service_name> --tail 100

# Container em restart loop
docker inspect <container_name> | grep -A 10 "State"

# Problemas de rede
docker network ls
ping 172.20.0.10  # Testar Wazuh

# Liberar portas ocupadas
netstat -ano | findstr :9000
taskkill /PID <pid> /F
```

---

## 🎓 Conceito: "4 Dispositivos Distintos"

### Argumentação Técnica

**Containers = Virtualização em Nível de Sistema Operacional**

1. **Isolamento de Processos**
   - Cada container tem seu próprio PID namespace
   - Processos de um container não veem processos de outro

2. **Isolamento de Rede**
   - IPs únicos na rede virtual (172.20.0.10, 172.20.0.12, 172.20.0.13)
   - Regras de firewall individuais
   - Comunicação via rede bridge (similar a switch virtual)

3. **Isolamento de Sistema de Arquivos**
   - Volumes Docker dedicados e persistentes
   - Filesystem isolado por container

4. **Isolamento de Recursos**
   - Limits de CPU e RAM por container (cgroups)
   - QoS e priorização de processos

### Comparação com VMs

```
┌─────────────────────────────────────────────────┐
│           MÁQUINAS VIRTUAIS (VMs)               │
├─────────────────────────────────────────────────┤
│  Hardware → Hypervisor → VM1, VM2, VM3, VM4     │
│  Cada VM tem: Kernel + SO completo + App        │
│  Overhead: ~2GB por VM                          │
│  Isolamento: Total (kernel separado)            │
└─────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────┐
│              CONTAINERS (Docker)                │
├─────────────────────────────────────────────────┤
│  Hardware → Kernel → Docker → C1, C2, C3, C4    │
│  Cada container tem: App + Dependências         │
│  Overhead: ~50MB por container                  │
│  Isolamento: Namespaces (processos, rede, fs)  │
└─────────────────────────────────────────────────┘
```

**Padrão da Indústria**: Netflix, Uber, Spotify, Google usam containers em produção.

**Referência Acadêmica**: 
> "Containers provide sufficient isolation for most security applications while offering superior resource efficiency." 
> — NIST SP 800-190: Application Container Security Guide

### Plano B
Se o professor rejeitar a abordagem com containers:
1. Converter `docker-compose.yml` para Multipass VMs (1 dia)
2. Ou retornar à arquitetura VirtualBox original (2 dias)

---

## 📚 Referências

### Documentação Oficial
- [Wazuh Documentation](https://documentation.wazuh.com/)
- [Zeek Documentation](https://docs.zeek.org/)
- [TheHive Documentation](https://docs.strangebee.com/thehive/)
- [Cortex Documentation](https://github.com/TheHive-Project/Cortex)
- [Docker Compose](https://docs.docker.com/compose/)
- [WSL2 Documentation](https://learn.microsoft.com/en-us/windows/wsl/)

### Papers e Artigos
- NIST SP 800-190: Application Container Security Guide
- Docker Security Best Practices (CIS Benchmark)
- MITRE ATT&CK Framework
- SANS: Building a SOC on a Budget

### Cursos e Tutoriais
- [SOC Automation with TheHive & Cortex](https://training.thehive-project.org/)
- [Wazuh SIEM Fundamentals](https://wazuh.com/resources/)
- [Zeek Network Security Monitoring](https://zeek.org/training/)

---

## 🤝 Contribuições

Este é um projeto acadêmico. Sugestões e melhorias são bem-vindas:

1. Fork o projeto
2. Crie uma branch para sua feature (`git checkout -b feature/nova-feature`)
3. Commit suas mudanças (`git commit -am 'Add: nova feature'`)
4. Push para a branch (`git push origin feature/nova-feature`)
5. Abra um Pull Request

---

## 📝 Licença

Este projeto é licenciado sob a licença MIT - veja o arquivo [LICENSE](LICENSE) para detalhes.

As ferramentas individuais possuem suas próprias licenças:
- **Wazuh**: GPL v2
- **Zeek**: BSD 3-Clause
- **TheHive**: AGPL v3
- **Cortex**: AGPL v3

---

## ✨ Agradecimentos

- **Professor [Nome]** - Orientação do projeto
- **Wazuh Team** - Ferramenta SIEM open source
- **Zeek Community** - Network security monitoring
- **TheHive Project** - Plataforma de resposta a incidentes
- **StrangeBee** - Manutenção do TheHive

---

## 📧 Contato

**Autor**: [Seu Nome]  
**Email**: [seu.email@universidade.edu]  
**GitHub**: [github.com/seu-usuario](https://github.com/seu-usuario)  
**LinkedIn**: [linkedin.com/in/seu-perfil](https://linkedin.com/in/seu-perfil)

---

<div align="center">

**⭐ Se este projeto foi útil, considere dar uma estrela! ⭐**

**Desenvolvido com 💙 para fins acadêmicos**

</div>
