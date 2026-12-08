# Comandos Úteis - SOC Distribuído

## 🔍 Verificações Rápidas

### Status Geral
```powershell
# Ver todos os contêineres
docker compose ps

# Ver uso de recursos
docker stats --no-stream

# Ver redes Docker
docker network ls
docker network inspect soc-lab
```

### Logs do Zeek
```powershell
# Ver logs gerais do Zeek
docker compose logs zeek --tail 50

# Ver ssh.log formatado
docker compose exec zeek cat /logs/current/ssh.log | ConvertFrom-Json | Format-Table

# Contar tentativas SSH
docker compose exec zeek sh -c "wc -l /logs/current/ssh.log"

# Ver apenas IPs origem
docker compose exec zeek cat /logs/current/ssh.log | ConvertFrom-Json | Select-Object "id.orig_h" -Unique

# Ver todos os logs disponíveis
docker compose exec zeek ls -lh /logs/current/
```

### Logs do Wazuh
```powershell
# Ver logs gerais
docker compose logs wazuh --tail 100

# Ver alertas gerados
docker compose exec wazuh cat /var/ossec/logs/alerts/alerts.log | Select-String "100201"

# Ver logs de integração com TheHive
docker compose exec wazuh cat /var/ossec/logs/integrations.log

# Ver configuração do manager
docker compose exec wazuh cat /var/ossec/etc/ossec.conf | Select-String -Pattern "integration|thehive" -Context 3

# Ver regras locais
docker compose exec wazuh cat /var/ossec/etc/rules/local_rules.xml

# Verificar se está lendo logs do Zeek
docker compose exec wazuh cat /var/ossec/etc/ossec.conf | Select-String "zeek" -Context 5
```

### TheHive
```powershell
# Ver logs gerais
docker compose logs thehive --tail 100

# Verificar inicialização
docker compose logs thehive | Select-String "started|listening|admin"

# Ver uso do Elasticsearch do TheHive
docker compose exec thehive curl -s http://localhost:9200/_cat/indices

# Verificar conectividade interna
docker compose exec thehive curl -s http://thehive:9000/api/status
```

### Cortex
```powershell
# Ver logs gerais
docker compose logs cortex --tail 100

# Verificar analyzers disponíveis
docker compose exec cortex curl -s http://localhost:9001/api/analyzer

# Ver imagens de analyzers
docker images | Select-String "cortex"

# Verificar LocalIpContext
docker images | Select-String "localip"

# Ver uso do Elasticsearch do Cortex
docker compose exec cortex curl -s http://localhost:9200/_cat/indices
```

## 🧪 Testes

### Gerar Novo Ataque SSH
```powershell
# Executar script de simulação
.\scripts\simular-falhas-ssh.ps1

# Ou manualmente (dentro da rede Docker):
docker run --rm --network soc-lab alpine:latest sh -c "
  apk add --no-cache openssh-client sshpass
  for i in 1 2 3 4 5 6 7 8; do
    echo Tentativa \$i
    sshpass -p senha-errada ssh -o StrictHostKeyChecking=no lab@zeek -p 2222 echo ok
    sleep 2
  done
  echo Oito tentativas concluidas
"
```

### Testar Mapeamento Wazuh → TheHive
```powershell
# Executar teste offline
python scripts/testar-mapeamento.py

# Ver arquivo de teste
Get-Content testes/alerta-ssh.json | ConvertFrom-Json | ConvertTo-Json -Depth 10
```

### Verificar Integração Wazuh → TheHive
```powershell
# Ver se chave existe
Get-Content config\wazuh\integrations\thehive.key

# Dentro do contêiner Wazuh
docker compose exec wazuh cat /var/ossec/integrations/thehive.key

# Testar integração manualmente (substitua KEY pela sua chave)
docker compose exec wazuh curl -X POST http://thehive:9000/api/v1/alert \
  -H "Authorization: Bearer SUA_CHAVE_AQUI" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "wazuh",
    "source": "Wazuh",
    "sourceRef": "teste-manual-123",
    "title": "Teste Manual",
    "description": "Teste de integração",
    "severity": 2,
    "tags": ["teste"],
    "observables": []
  }'
```

## 🛠️ Manutenção

### Reiniciar Serviços
```powershell
# Reiniciar todos
docker compose restart

# Reiniciar apenas um
docker compose restart wazuh
docker compose restart thehive
docker compose restart cortex
docker compose restart zeek

# Parar todos
docker compose down

# Subir novamente
docker compose up -d

# Reconstruir imagens
docker compose build --no-cache

# Subir com reconstrução
docker compose up -d --build
```

### Limpar Dados (CUIDADO!)
```powershell
# Para TODOS os contêineres
docker compose down

# Remove volumes (APAGA DADOS!)
docker compose down -v

# Remove tudo e reconstrói do zero
docker compose down -v
docker compose build --no-cache
.\scripts\subir.ps1
```

### Ver Uso de Espaço
```powershell
# Volumes Docker
docker volume ls
docker volume inspect soc-lab_zeek_logs
docker volume inspect soc-lab_thehive_data

# Tamanho dos volumes
docker system df -v
```

### Acessar Shell dos Contêineres
```powershell
# Zeek
docker compose exec zeek sh

# Wazuh
docker compose exec wazuh bash

# TheHive
docker compose exec thehive bash

# Cortex
docker compose exec cortex bash
```

## 📊 Análise de Dados

### Extrair Dados do ssh.log
```powershell
# Ver todo o ssh.log formatado
docker compose exec zeek cat /logs/current/ssh.log | ConvertFrom-Json | Format-List

# Contar tentativas por IP origem
docker compose exec zeek cat /logs/current/ssh.log | ConvertFrom-Json | 
  Group-Object "id.orig_h" | 
  Select-Object Count, Name

# Ver somente falhas de autenticação
docker compose exec zeek cat /logs/current/ssh.log | ConvertFrom-Json | 
  Where-Object { $_.auth_success -eq $false } | 
  Format-Table ts, "id.orig_h", "id.resp_p", auth_success

# Exportar para arquivo
docker compose exec zeek cat /logs/current/ssh.log > ssh-backup.json
```

### Ver Alertas do Wazuh
```powershell
# Buscar regra específica
docker compose exec wazuh grep "100201" /var/ossec/logs/alerts/alerts.log

# Ver JSON dos alertas
docker compose exec wazuh cat /var/ossec/logs/alerts/alerts.json | ConvertFrom-Json | Select-Object -Last 5

# Contar alertas por regra
docker compose exec wazuh cat /var/ossec/logs/alerts/alerts.json | 
  ConvertFrom-Json | 
  Group-Object "rule.id" | 
  Sort-Object Count -Descending
```

## 🐛 Debugging

### Verificar Conectividade Interna
```powershell
# Do Wazuh para TheHive
docker compose exec wazuh curl -v http://thehive:9000/api/status

# Do TheHive para Cortex
docker compose exec thehive curl -v http://cortex:9001/api/status

# Do Zeek para Wazuh (ping)
docker compose exec zeek ping -c 3 wazuh
```

### Verificar Portas
```powershell
# Portas expostas no Windows
netstat -an | Select-String "9000|9001|8443|2222"

# Dentro dos contêineres
docker compose exec thehive netstat -tuln
docker compose exec cortex netstat -tuln
docker compose exec wazuh netstat -tuln
```

### Ver Variáveis de Ambiente
```powershell
docker compose exec wazuh env | Select-String "WAZUH"
docker compose exec thehive env
docker compose exec cortex env
```

### Verificar Certificados Wazuh
```powershell
# Listar certificados
Get-ChildItem config\wazuh\wazuh_indexer_ssl_certs\

# Ver detalhes de um certificado
docker compose exec wazuh openssl x509 -in /certs/wazuh.manager.pem -text -noout
```

## 📸 Capturar Evidências para o Relatório

### Screenshots Necessários
```powershell
# 1. Status dos contêineres
docker compose ps | Out-File -FilePath evidencias-compose-ps.txt

# 2. ssh.log do Zeek
docker compose exec zeek cat /logs/current/ssh.log | 
  ConvertFrom-Json | 
  Format-Table | 
  Out-File -FilePath evidencias-ssh-log.txt

# 3. Contagem de alertas Wazuh
docker compose exec wazuh grep -c "100201" /var/ossec/logs/alerts/alerts.log

# 4. Exportar exemplo de alerta
docker compose exec wazuh grep "100201" /var/ossec/logs/alerts/alerts.log | 
  Select-Object -First 1 | 
  Out-File -FilePath evidencias-alerta-wazuh.txt
```

Depois tire prints do navegador:
- Wazuh Dashboard (https://localhost:8443)
- TheHive - Lista de Alerts (http://localhost:9000)
- TheHive - Detalhes do Alert com observáveis
- Cortex - Resultado do LocalIpContext

## ⏱️ Monitoramento em Tempo Real

```powershell
# Ver logs em tempo real
docker compose logs -f

# Apenas de um serviço
docker compose logs -f wazuh

# Ver arquivo de log crescendo
docker compose exec zeek tail -f /logs/current/ssh.log

# Ver alertas em tempo real
docker compose exec wazuh tail -f /var/ossec/logs/alerts/alerts.log
```

## 🎓 Para Apresentação

### Demonstração ao Vivo
```powershell
# 1. Mostrar ambiente limpo
docker compose ps
docker compose exec zeek ls -lh /logs/current/

# 2. Executar ataque
.\scripts\simular-falhas-ssh.ps1

# 3. Mostrar logs gerados
docker compose exec zeek cat /logs/current/ssh.log | ConvertFrom-Json | Format-Table

# 4. Aguardar ~1-2 minutos

# 5. Verificar alerta no Wazuh
docker compose exec wazuh grep "100201" /var/ossec/logs/alerts/alerts.log

# 6. Mostrar no navegador:
#    - TheHive: alerta recebido
#    - Cortex: análise do IP
```

### Explicação do Fluxo
1. **Zeek** captura tentativas SSH com falha → grava JSON em `/logs/current/ssh.log`
2. **Wazuh** lê esse JSON → aplica regras 100200 e 100201
3. **Regra 100201** dispara quando 6+ falhas em 120s → envia para TheHive
4. **TheHive** recebe alerta → extrai IPs como observáveis
5. **Cortex** analisa IP com LocalIpContext → identifica como rede privada
6. **Conclusão**: teste interno do laboratório, não ataque externo real
