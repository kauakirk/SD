#!/bin/bash
# Script de instalação do Wazuh (All-in-One)
# Instala Manager, Indexer e Dashboard

set -e

echo "==================================="
echo "Instalando Wazuh All-in-One"
echo "==================================="

# Atualizar sistema
apt-get update
apt-get install -y apt-transport-https lsb-release gnupg

# Baixar script de instalação do Wazuh
curl -sO https://packages.wazuh.com/4.7/wazuh-install.sh

# Executar instalação all-in-one
bash wazuh-install.sh -a

# Aguardar serviços iniciarem
sleep 30

# Obter credenciais
echo "==================================="
echo "Instalação do Wazuh concluída!"
echo "==================================="
echo ""
echo "Credenciais salvas em: /root/wazuh-install-files.tar"
echo ""
echo "Para extrair as credenciais:"
echo "tar -xvf /root/wazuh-install-files.tar wazuh-install-files/wazuh-passwords.txt"
echo ""
echo "Dashboard disponível em: https://192.168.56.12"
echo "API disponível em: https://192.168.56.12:55000"
echo ""

# Configurar firewall (se necessário)
if command -v ufw &> /dev/null; then
    ufw allow 443/tcp    # Dashboard
    ufw allow 55000/tcp  # API
    ufw allow 1514/tcp   # Agent communication
    ufw allow 1515/tcp   # Agent enrollment
    ufw allow 1516/tcp   # Cluster
    ufw allow 514/udp    # Syslog
fi

# Criar diretório para logs do Zeek
mkdir -p /var/ossec/logs/zeek
chown wazuh:wazuh /var/ossec/logs/zeek

# Backup da configuração original
cp /var/ossec/etc/ossec.conf /var/ossec/etc/ossec.conf.backup

echo "==================================="
echo "Próximos passos:"
echo "1. Acessar o Dashboard e fazer login"
echo "2. Configurar decoders para logs do Zeek"
echo "3. Criar regras customizadas"
echo "4. Configurar integração com TheHive"
echo "==================================="
