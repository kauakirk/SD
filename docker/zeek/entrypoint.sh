#!/bin/bash
set -e

echo "==================================="
echo "Iniciando Zeek Network Monitor"
echo "==================================="

# Criar diretórios necessários
mkdir -p /opt/zeek/logs
mkdir -p /opt/zeek/spool

# Remover symlink/diretório antigo se existir
if [ -L /opt/zeek/logs/current ]; then
    rm -f /opt/zeek/logs/current
elif [ -d /opt/zeek/logs/current ]; then
    rm -rf /opt/zeek/logs/current
fi

# Inicializar Zeek
echo "Deployando Zeek..."
zeekctl deploy

# Iniciar Filebeat
echo "Iniciando Filebeat..."
filebeat -e -c /etc/filebeat/filebeat.yml &

# Manter container rodando e monitorar Zeek
echo "Zeek iniciado com sucesso!"
echo "Monitorando logs em /opt/zeek/logs/current/"

# Loop infinito para manter container ativo
while true; do
    # Verificar status do Zeek a cada 5 minutos
    sleep 300
    zeekctl status || zeekctl restart
done

