#!/bin/bash
# ════════════════════════════════════════════════════════════════
# COMANDOS PARA DEMONSTRAÇÃO - SOC Distribuído
# Copie e cole estes comandos durante a apresentação
# ════════════════════════════════════════════════════════════════

echo "════════════════════════════════════════════════════════════"
echo "  SOC DISTRIBUÍDO - Comandos de Demonstração"
echo "════════════════════════════════════════════════════════════"
echo ""

# ═══ SEÇÃO 1: VERIFICAR AMBIENTE ═══
echo "═══ 1. VERIFICAÇÃO DO AMBIENTE ═══"
echo ""
echo "▶ Versão do Docker:"
docker --version

echo ""
echo "▶ Versão do Docker Compose:"
docker compose version

echo ""
echo "▶ Sistema Operacional (WSL):"
uname -a

echo ""
echo "▶ Uso de Memória:"
free -h

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 2: STATUS DOS CONTAINERS ═══
echo ""
echo "═══ 2. STATUS DOS CONTAINERS ═══"
echo ""
echo "▶ Lista de containers rodando:"
docker compose ps

echo ""
echo "▶ Containers por imagem:"
docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"

echo ""
echo "▶ Uso de recursos por container:"
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}"

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 3: INSPEÇÃO DE REDE ═══
echo ""
echo "═══ 3. INSPEÇÃO DA REDE ISOLADA ═══"
echo ""
echo "▶ Redes Docker criadas:"
docker network ls | grep soc

echo ""
echo "▶ Detalhes da rede SOC (IPs dos containers):"
docker network inspect soc-distribuido_soc-network | grep -A 2 "Name\|IPv4Address"

echo ""
echo "▶ Ping entre containers (Wazuh → TheHive):"
docker exec soc-wazuh ping -c 3 172.20.0.12 2>/dev/null || echo "⚠️ Container Wazuh não está rodando"

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 4: VOLUMES E PERSISTÊNCIA ═══
echo ""
echo "═══ 4. VOLUMES E PERSISTÊNCIA DE DADOS ═══"
echo ""
echo "▶ Volumes Docker criados:"
docker volume ls | grep soc-distribuido

echo ""
echo "▶ Tamanho dos volumes:"
docker system df -v | grep soc-distribuido | head -10

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 5: LOGS EM TEMPO REAL ═══
echo ""
echo "═══ 5. LOGS DOS CONTAINERS (Últimas 20 linhas) ═══"
echo ""

echo "▶ Logs do TheHive:"
docker compose logs thehive --tail 20

echo ""
echo "▶ Logs do Cortex:"
docker compose logs cortex --tail 20

echo ""
echo "▶ Logs do Cassandra:"
docker compose logs cassandra --tail 20

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 6: CONFIGURAÇÕES CUSTOMIZADAS ═══
echo ""
echo "═══ 6. CONFIGURAÇÕES CUSTOMIZADAS ═══"
echo ""

echo "▶ Decoders do Wazuh para logs Zeek:"
echo "Arquivo: configs/wazuh/zeek-decoder.xml"
head -30 configs/wazuh/zeek-decoder.xml

echo ""
echo "▶ Regras de detecção do Wazuh:"
echo "Arquivo: configs/wazuh/zeek-rules.xml"
grep -A 3 "rule id=" configs/wazuh/zeek-rules.xml | head -20

echo ""
echo "▶ Configuração do Zeek (detecção SSH brute force):"
echo "Arquivo: configs/zeek/local.zeek"
cat configs/zeek/local.zeek

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 7: TESTES DE CONECTIVIDADE ═══
echo ""
echo "═══ 7. TESTES DE CONECTIVIDADE ═══"
echo ""

echo "▶ Teste de porta TheHive (9000):"
curl -s -o /dev/null -w "HTTP Status: %{http_code}\n" http://localhost:9000 || echo "⚠️ TheHive não responde"

echo ""
echo "▶ Teste de porta Cortex (9001):"
curl -s -o /dev/null -w "HTTP Status: %{http_code}\n" http://localhost:9001 || echo "⚠️ Cortex não responde"

echo ""
echo "▶ Teste de ping Elasticsearch (TheHive):"
docker exec soc-elasticsearch-thehive curl -s http://localhost:9200/_cluster/health | grep -o '"status":"[^"]*"' || echo "⚠️ Elasticsearch não responde"

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 8: COMPARAÇÃO RECURSOS ═══
echo ""
echo "═══ 8. COMPARAÇÃO DE RECURSOS: VMs vs CONTAINERS ═══"
echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│            VIRTUALIZAÇÃO COMPLETA (VMs)                 │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ RAM Total:        10-12 GB                              │"
echo "│ Disco:            60 GB                                 │"
echo "│ Boot Time:        8-10 minutos                          │"
echo "│ Overhead:         ~2 GB (hypervisor)                    │"
echo "│ Isolamento:       Total (kernel separado)               │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│           CONTAINERIZAÇÃO (Docker)                      │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ RAM Total:        6-7 GB (40% economia)                 │"
echo "│ Disco:            25 GB (58% economia)                  │"
echo "│ Boot Time:        2-3 minutos (70% mais rápido)         │"
echo "│ Overhead:         ~200 MB (90% economia)                │"
echo "│ Isolamento:       Namespaces (processos, rede, fs)      │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 9: ARQUITETURA ═══
echo ""
echo "═══ 9. ARQUITETURA DO SOC ═══"
echo ""

cat << 'EOF'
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
│  Port 443 │             │  Port 9000 │   Port 9001          │
└───────────┴─────────────┴────────────┴──────────────────────┘
              ▲             ▲            ▲
              │             │            │
              └─────────────┴────────────┘
                     Rede: 172.20.0.0/16

Fluxo de Detecção:
  1. Zeek monitora tráfego → gera logs
  2. Logs enviados para Wazuh via Filebeat
  3. Wazuh processa e correlaciona → gera alertas
  4. Integração cria casos no TheHive
  5. Analyst enriquece IOCs via Cortex
  6. Cortex consulta APIs externas (VirusTotal, etc)
  7. Analyst toma decisão baseada em contexto completo
EOF

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 10: COMPONENTES ═══
echo ""
echo "═══ 10. DETALHES DOS COMPONENTES ═══"
echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│ 1. WAZUH - SIEM/XDR                                     │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ Função:    Detecção de intrusões e correlação          │"
echo "│ Imagem:    wazuh/wazuh-manager:4.7.2                    │"
echo "│ IP:        172.20.0.10                                  │"
echo "│ Portas:    443, 55000, 1514, 5044                       │"
echo "│ Decoders:  8 decoders customizados para Zeek           │"
echo "│ Regras:    15+ regras de detecção customizadas          │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│ 2. ZEEK - Network Security Monitor                      │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ Função:    Análise profunda de tráfego de rede         │"
echo "│ Imagem:    Custom (ubuntu:24.04 + Zeek 6.x)            │"
echo "│ Modo:      Host network (acesso direto às interfaces)  │"
echo "│ Logs:      conn, DNS, HTTP, SSH, SSL, files            │"
echo "│ Detecção:  SSH brute force, port scan, malware         │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│ 3. TheHIVE - Security Incident Response Platform       │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ Função:    Gerenciamento de casos e resposta           │"
echo "│ Imagem:    strangebee/thehive:5.2                       │"
echo "│ IP:        172.20.0.12                                  │"
echo "│ Porta:     9000                                         │"
echo "│ Backend:   Cassandra 4.0 + Elasticsearch 7.17.9        │"
echo "│ Features:  Cases, Tasks, Observables, Dashboards       │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│ 4. CORTEX - Observable Analysis Engine                 │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ Função:    Enriquecimento automatizado de IOCs         │"
echo "│ Imagem:    thehiveproject/cortex:3.1.7                  │"
echo "│ IP:        172.20.0.13                                  │"
echo "│ Porta:     9001                                         │"
echo "│ Analyzers: 100+ (VirusTotal, Shodan, AbuseIPDB)        │"
echo "│ Features:  Responders, Custom analyzers                │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""
read -p "Pressione ENTER para continuar..."

# ═══ SEÇÃO 11: ESTATÍSTICAS DO PROJETO ═══
echo ""
echo "═══ 11. ESTATÍSTICAS DO PROJETO ═══"
echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│ ARQUIVOS CRIADOS                                        │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ Código/Config:     15 arquivos (~2.500 linhas)         │"
echo "│ Documentação:      4 arquivos (~2.000 linhas)          │"
echo "│ Scripts:           4 arquivos (~500 linhas)            │"
echo "│ Total:             23 arquivos (~5.000 linhas)         │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│ INFRAESTRUTURA                                          │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ Containers:        7 (orquestrados via docker-compose) │"
echo "│ Volumes:           10 (persistência de dados)          │"
echo "│ Redes:             1 (bridge isolada 172.20.0.0/16)    │"
echo "│ Imagens:           6 baixadas + 1 construída           │"
echo "│ Tamanho total:     ~4.5 GB                             │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│ TEMPO DE DESENVOLVIMENTO                                │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│ Planejamento:      2 horas                             │"
echo "│ Implementação:     5 horas                             │"
echo "│ Documentação:      2 horas                             │"
echo "│ Troubleshooting:   1 hora                              │"
echo "│ Total:             ~10 horas                           │"
echo "└─────────────────────────────────────────────────────────┘"

echo ""
read -p "Pressione ENTER para ver comandos úteis..."

# ═══ SEÇÃO 12: COMANDOS ÚTEIS ═══
echo ""
echo "═══ 12. COMANDOS ÚTEIS PARA O PROFESSOR TESTAR ═══"
echo ""

cat << 'EOF'
# Iniciar todos os containers
docker compose up -d

# Parar todos os containers
docker compose down

# Ver logs em tempo real (Ctrl+C para sair)
docker compose logs -f thehive

# Reiniciar um container específico
docker compose restart thehive

# Ver uso de recursos em tempo real
docker stats

# Entrar em um container (troubleshooting)
docker exec -it soc-thehive /bin/bash

# Testar conectividade web
curl http://localhost:9000  # TheHive
curl http://localhost:9001  # Cortex

# Listar todos os containers (incluindo parados)
docker ps -a

# Inspecionar configuração de um container
docker inspect soc-thehive

# Ver todas as redes Docker
docker network ls

# Ver detalhes da rede SOC
docker network inspect soc-distribuido_soc-network

# Limpar tudo (cuidado: remove volumes!)
docker compose down -v

# Reconstruir um container do zero
docker compose build --no-cache zeek
docker compose up -d zeek
EOF

echo ""
echo "════════════════════════════════════════════════════════════"
echo "  FIM DA DEMONSTRAÇÃO"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Documentação completa em:"
echo "  - README.md"
echo "  - DEMONSTRACAO-PROFESSOR.md"
echo "  - STATUS-ATUAL.md"
echo "  - SUMARIO-EXECUTIVO.md"
echo ""
echo "Para abrir as interfaces web:"
echo "  - TheHive:  http://localhost:9000"
echo "  - Cortex:   http://localhost:9001"
echo ""
