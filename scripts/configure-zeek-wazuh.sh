#!/bin/bash
# Script para configurar integração Zeek -> Wazuh
# Executar no servidor Zeek

set -e

echo "==================================="
echo "Configurando integração Zeek -> Wazuh"
echo "==================================="

WAZUH_MANAGER="192.168.56.12"
ZEEK_LOGS_DIR="/opt/zeek/logs/current"

# Instalar Filebeat para enviar logs
echo "Instalando Filebeat..."
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | apt-key add -
echo "deb https://artifacts.elastic.co/packages/7.x/apt stable main" | \
    tee /etc/apt/sources.list.d/elastic-7.x.list

apt-get update
apt-get install -y filebeat

# Configurar Filebeat
cat > /etc/filebeat/filebeat.yml <<EOF
# Filebeat configuration for Zeek logs

filebeat.inputs:

# Zeek conn.log
- type: log
  enabled: true
  paths:
    - ${ZEEK_LOGS_DIR}/conn.log
  fields:
    log_type: zeek
    zeek_log: conn
  json.keys_under_root: true
  json.add_error_key: true

# Zeek dns.log
- type: log
  enabled: true
  paths:
    - ${ZEEK_LOGS_DIR}/dns.log
  fields:
    log_type: zeek
    zeek_log: dns
  json.keys_under_root: true
  json.add_error_key: true

# Zeek http.log
- type: log
  enabled: true
  paths:
    - ${ZEEK_LOGS_DIR}/http.log
  fields:
    log_type: zeek
    zeek_log: http
  json.keys_under_root: true
  json.add_error_key: true

# Zeek ssh.log
- type: log
  enabled: true
  paths:
    - ${ZEEK_LOGS_DIR}/ssh.log
  fields:
    log_type: zeek
    zeek_log: ssh
  json.keys_under_root: true
  json.add_error_key: true

# Zeek ssl.log
- type: log
  enabled: true
  paths:
    - ${ZEEK_LOGS_DIR}/ssl.log
  fields:
    log_type: zeek
    zeek_log: ssl
  json.keys_under_root: true
  json.add_error_key: true

# Zeek files.log
- type: log
  enabled: true
  paths:
    - ${ZEEK_LOGS_DIR}/files.log
  fields:
    log_type: zeek
    zeek_log: files
  json.keys_under_root: true
  json.add_error_key: true

# Zeek notice.log
- type: log
  enabled: true
  paths:
    - ${ZEEK_LOGS_DIR}/notice.log
  fields:
    log_type: zeek
    zeek_log: notice
  json.keys_under_root: true
  json.add_error_key: true

# Zeek weird.log
- type: log
  enabled: true
  paths:
    - ${ZEEK_LOGS_DIR}/weird.log
  fields:
    log_type: zeek
    zeek_log: weird
  json.keys_under_root: true
  json.add_error_key: true

# Configurações gerais
filebeat.config.modules:
  path: \${path.config}/modules.d/*.yml
  reload.enabled: false

# Processadores
processors:
  - add_host_metadata:
      when.not.contains.tags: forwarded
  - add_cloud_metadata: ~
  - add_docker_metadata: ~
  - add_kubernetes_metadata: ~

# Output para Wazuh
output.logstash:
  hosts: ["${WAZUH_MANAGER}:5044"]
  ssl.verification_mode: none

# Logging
logging.level: info
logging.to_files: true
logging.files:
  path: /var/log/filebeat
  name: filebeat
  keepfiles: 7
  permissions: 0644
EOF

# Habilitar e iniciar Filebeat
systemctl enable filebeat.service
systemctl start filebeat.service

echo "==================================="
echo "Integração Zeek -> Wazuh configurada!"
echo "==================================="
echo ""
echo "Filebeat está enviando logs do Zeek para Wazuh"
echo ""
echo "Logs sendo monitorados:"
echo "  - conn.log"
echo "  - dns.log"
echo "  - http.log"
echo "  - ssh.log"
echo "  - ssl.log"
echo "  - files.log"
echo "  - notice.log"
echo "  - weird.log"
echo ""
echo "Status: systemctl status filebeat"
echo "Logs: tail -f /var/log/filebeat/filebeat"
echo ""
echo "==================================="
echo "PRÓXIMO PASSO:"
echo "No servidor Wazuh, adicione ao ossec.conf:"
echo ""
echo "<ossec_config>"
echo "  <remote>"
echo "    <connection>secure</connection>"
echo "    <port>5044</port>"
echo "    <protocol>tcp</protocol>"
echo "    <allowed-ips>192.168.56.13</allowed-ips>"
echo "  </remote>"
echo "</ossec_config>"
echo ""
echo "E reinicie: systemctl restart wazuh-manager"
echo "==================================="
