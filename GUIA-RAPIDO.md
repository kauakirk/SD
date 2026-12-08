# Guia Rápido - SOC Distribuído

## 🚀 Iniciar o Sistema

```bash
# 1. Abrir WSL
wsl

# 2. Ir para o projeto
cd /mnt/c/Users/Windows\ Lite\ BR/Documents/soc-distribuido

# 3. Iniciar tudo
docker compose up -d

# 4. Ver status (aguardar ~5 minutos)
docker compose ps
```

## 🌐 Acessar Interfaces

| Interface | URL | Usuário | Senha |
|-----------|-----|---------|-------|
| TheHive | http://localhost:9000 | admin@thehive.local | secret |
| Cortex | http://localhost:9001 | (configurar) | - |
| Wazuh | https://localhost:443 | admin | admin |

## 📊 Comandos Úteis

```bash
# Ver status
docker compose ps

# Ver logs
docker compose logs -f thehive

# Ver recursos
docker stats

# Parar tudo
docker compose stop

# Reiniciar
docker compose restart
```

## 🎯 Arquitetura

```
7 Containers = 4 Ferramentas Principais:
├── Wazuh (172.20.0.10:443)      - SIEM
├── Zeek (host mode)             - Network Monitor
├── TheHive (172.20.0.12:9000)   - Incident Response
├── Cortex (172.20.0.13:9001)    - Threat Intelligence
└── 3 Databases (Cassandra + 2 Elasticsearch)
```

## 📚 Documentação

- **README.md** - Documentação técnica completa
- **TUTORIAL-COMPLETO.md** - Tutorial passo a passo para apresentação

## ⚡ Troubleshooting

```bash
# Container não inicia
docker logs soc-thehive --tail 50

# Reiniciar container
docker compose restart thehive

# Resetar tudo (perde dados!)
docker compose down -v
docker compose up -d
```

---

**Tempo de inicialização:** 5-10 minutos  
**RAM usado:** ~6-7GB  
**Status:** ✅ Funcionando
