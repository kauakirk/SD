#!/bin/bash
# Script de instalação do Cortex 3

set -e

echo "==================================="
echo "Instalando Cortex 3"
echo "==================================="

# Atualizar sistema
apt-get update
apt-get install -y apt-transport-https gnupg software-properties-common wget

# Instalar Java 11
apt-get install -y openjdk-11-jre-headless
echo "JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64" >> /etc/environment

# Instalar Python 3 e pip (para analyzers)
apt-get install -y python3 python3-pip python3-dev python3-setuptools

# Instalar Docker (para analyzers containerizados)
echo "Instalando Docker..."
apt-get install -y ca-certificates curl gnupg lsb-release

mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
    gpg --dearmor -o /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Habilitar Docker
systemctl enable docker.service
systemctl start docker.service

# Instalar Elasticsearch
echo "Instalando Elasticsearch..."
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | apt-key add -
echo "deb https://artifacts.elastic.co/packages/7.x/apt stable main" | \
    tee /etc/apt/sources.list.d/elastic-7.x.list

apt-get update
apt-get install -y elasticsearch

# Configurar Elasticsearch para Cortex
cat > /etc/elasticsearch/elasticsearch.yml <<EOF
cluster.name: cortex
node.name: cortex-node
network.host: 192.168.56.11
http.port: 9200
cluster.initial_master_nodes: ["cortex-node"]
xpack.security.enabled: false
thread_pool.search.queue_size: 100000
EOF

# Habilitar e iniciar Elasticsearch
systemctl enable elasticsearch.service
systemctl start elasticsearch.service

# Aguardar Elasticsearch inicializar
echo "Aguardando Elasticsearch inicializar..."
sleep 30

# Instalar Cortex
echo "Instalando Cortex..."
wget -O- https://archives.strangebee.com/keys/strangebee.gpg | \
    gpg --dearmor -o /usr/share/keyrings/strangebee-archive-keyring.gpg

echo 'deb [signed-by=/usr/share/keyrings/strangebee-archive-keyring.gpg] https://deb.strangebee.com cortex-3.1 main' | \
    tee /etc/apt/sources.list.d/strangebee.list

apt-get update
apt-get install -y cortex

# Criar diretórios necessários
mkdir -p /opt/cortex/jobs
mkdir -p /opt/cortex/analyzers
chown -R cortex:cortex /opt/cortex

# Configurar Cortex
cat > /etc/cortex/application.conf <<'EOF'
# Cortex Configuration

# Secret key
play.http.secret.key = "$(cat /dev/urandom | tr -dc 'a-zA-Z0-9' | fold -w 64 | head -n 1)"

# HTTP server
http {
  address = "0.0.0.0"
  port = 9001
}

# Elasticsearch
search {
  index = cortex
  uri = "http://192.168.56.11:9200"
}

# Cache
cache.job = 10 minutes

# Job directory
job {
  directory = /opt/cortex/jobs
}

# Responder directory (opcional)
responder {
  directory = /opt/cortex/responders
}

# Analyzers configuration
analyzer {
  urls = []
  
  # Job timeout
  timeout = 30 minutes
  
  # Analyzer runner config
  fork-join-executor {
    parallelism-min = 2
    parallelism-factor = 2.0
    parallelism-max = 10
  }
}

# Docker para analyzers
docker {
  job {
    directory = /opt/cortex/jobs
  }
  
  # Configurações de auto-pull
  auto-update = false
}
EOF

# Adicionar usuário cortex ao grupo docker
usermod -aG docker cortex

# Habilitar e iniciar Cortex
systemctl enable cortex.service
systemctl start cortex.service

# Aguardar Cortex inicializar
echo "Aguardando Cortex inicializar..."
sleep 30

# Instalar Cortex-Analyzers (repositório de analyzers)
echo "Instalando Cortex-Analyzers..."
cd /opt
git clone https://github.com/TheHive-Project/Cortex-Analyzers.git
cd Cortex-Analyzers

# Instalar dependências Python dos analyzers mais comuns
pip3 install cortexutils requests dnspython pymisp pycti shodan censys virustotal-api \
    maxminddb geoip2 pymispwarninglists passivetotal OTXv2 pyeupi pydnstrails

# Configurar analyzers no Cortex
cat >> /etc/cortex/application.conf <<EOF

# Analyzers path
analyzer {
  paths = [
    "/opt/Cortex-Analyzers/analyzers"
  ]
}

# Responders path
responder {
  paths = [
    "/opt/Cortex-Analyzers/responders"
  ]
}
EOF

# Reiniciar Cortex para carregar analyzers
systemctl restart cortex.service
sleep 20

# Configurar firewall
if command -v ufw &> /dev/null; then
    ufw allow 9001/tcp   # Cortex
    ufw allow 9200/tcp   # Elasticsearch
fi

echo "==================================="
echo "Cortex instalado com sucesso!"
echo "==================================="
echo ""
echo "Acesso: http://192.168.56.11:9001"
echo ""
echo "Primeiro acesso:"
echo "1. Crie um usuário admin"
echo "2. Faça login"
echo "3. Configure uma organização"
echo "4. Habilite os analyzers desejados"
echo "5. Configure as API keys dos serviços externos"
echo ""
echo "Analyzers disponíveis em: /opt/Cortex-Analyzers/analyzers"
echo ""
echo "Analyzers principais para configurar:"
echo "  - VirusTotal"
echo "  - AbuseIPDB"
echo "  - MaxMind GeoIP"
echo "  - Shodan"
echo "  - MISP"
echo "  - OTX AlienVault"
echo ""
echo "Serviços:"
echo "  - Cortex: systemctl status cortex"
echo "  - Elasticsearch: systemctl status elasticsearch"
echo "  - Docker: systemctl status docker"
echo ""
echo "Logs:"
echo "  - Cortex: /var/log/cortex/application.log"
echo "  - Elasticsearch: /var/log/elasticsearch/"
echo ""
echo "Próximo passo: Configurar API keys e integrar com TheHive"
echo "==================================="
