#!/bin/bash
# Script de instalação do Zeek Network Security Monitor

set -e

echo "==================================="
echo "Instalando Zeek"
echo "==================================="

# Atualizar sistema
apt-get update

# Instalar dependências
apt-get install -y cmake make gcc g++ flex bison libpcap-dev \
    libssl-dev python3 python3-dev python3-pip swig zlib1g-dev \
    libmaxminddb-dev git

# Adicionar repositório do Zeek
echo 'deb http://download.opensuse.org/repositories/security:/zeek/xUbuntu_22.04/ /' | \
    tee /etc/apt/sources.list.d/security:zeek.list

curl -fsSL https://download.opensuse.org/repositories/security:zeek/xUbuntu_22.04/Release.key | \
    gpg --dearmor | tee /etc/apt/trusted.gpg.d/security_zeek.gpg > /dev/null

# Atualizar e instalar Zeek
apt-get update
apt-get install -y zeek

# Adicionar Zeek ao PATH
echo 'export PATH=$PATH:/opt/zeek/bin' >> /etc/profile
export PATH=$PATH:/opt/zeek/bin

# Configurar interface de monitoramento
MONITOR_INTERFACE="eth1"

# Configurar node.cfg
cat > /opt/zeek/etc/node.cfg <<EOF
[zeek]
type=standalone
host=localhost
interface=$MONITOR_INTERFACE
EOF

# Configurar networks.cfg (definir redes locais)
cat > /opt/zeek/etc/networks.cfg <<EOF
# Redes internas
192.168.56.0/24     Internal Network
192.168.57.0/24     Monitor Network
10.0.0.0/8          Private Network
172.16.0.0/12       Private Network
EOF

# Configurar zeekctl.cfg
cat >> /opt/zeek/etc/zeekctl.cfg <<EOF
# Configurações de logs
LogRotationInterval = 3600
LogExpireInterval = 0
StatsLogEnable = 1
StatusCmdShowAll = 1

# JSON format para logs
LogAscii = F
EOF

# Habilitar logs em JSON
cat >> /opt/zeek/share/zeek/site/local.zeek <<'EOF'

# Carregar scripts adicionais
@load policy/tuning/json-logs.zeek
@load policy/protocols/conn/known-hosts
@load policy/protocols/conn/known-services
@load policy/protocols/dns/detect-external-names
@load policy/protocols/ftp/detect
@load policy/protocols/http/detect-sqli
@load policy/protocols/http/detect-webapps
@load policy/protocols/smb
@load policy/protocols/ssh/detect-bruteforcing
@load policy/protocols/ssh/interesting-hostnames
@load policy/protocols/ssl/known-certs
@load policy/protocols/ssl/validate-certs

# Configurações de detecção
redef SSH::password_guesses_limit = 10;
redef HTTP::default_capture_password = T;

# Logs adicionais
@load frameworks/files/extract-all-files
EOF

# Instalar zeek-cut (ferramenta útil)
ln -sf /opt/zeek/bin/zeek-cut /usr/local/bin/zeek-cut

# Deploy da configuração
/opt/zeek/bin/zeekctl deploy

# Criar serviço systemd
cat > /etc/systemd/system/zeek.service <<EOF
[Unit]
Description=Zeek Network Security Monitor
After=network.target

[Service]
Type=forking
ExecStart=/opt/zeek/bin/zeekctl start
ExecStop=/opt/zeek/bin/zeekctl stop
ExecReload=/opt/zeek/bin/zeekctl restart
User=root

[Install]
WantedBy=multi-user.target
EOF

# Habilitar e iniciar serviço
systemctl daemon-reload
systemctl enable zeek.service
systemctl start zeek.service

# Configurar logrotate
cat > /etc/logrotate.d/zeek <<EOF
/opt/zeek/logs/current/*.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    postrotate
        /opt/zeek/bin/zeekctl cron
    endscript
}
EOF

# Adicionar cron job para manutenção
(crontab -l 2>/dev/null; echo "*/5 * * * * /opt/zeek/bin/zeekctl cron") | crontab -

echo "==================================="
echo "Zeek instalado com sucesso!"
echo "==================================="
echo ""
echo "Diretório de logs: /opt/zeek/logs/current/"
echo "Interface de monitoramento: $MONITOR_INTERFACE"
echo ""
echo "Comandos úteis:"
echo "  zeekctl status    - Ver status"
echo "  zeekctl restart   - Reiniciar"
echo "  zeekctl deploy    - Aplicar mudanças"
echo ""
echo "Logs disponíveis:"
echo "  - conn.log (conexões)"
echo "  - dns.log (consultas DNS)"
echo "  - http.log (tráfego HTTP)"
echo "  - ssl.log (conexões SSL/TLS)"
echo "  - ssh.log (conexões SSH)"
echo "  - files.log (arquivos transferidos)"
echo ""
echo "Próximo passo: Configurar envio de logs para Wazuh"
echo "==================================="
