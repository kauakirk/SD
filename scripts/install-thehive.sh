#!/bin/bash
# Script de instalação do TheHive 5

set -e

echo "==================================="
echo "Instalando TheHive 5"
echo "==================================="

# Variáveis
THEHIVE_VERSION="5.2"
CASSANDRA_VERSION="4.0"

# Atualizar sistema
apt-get update
apt-get install -y apt-transport-https gnupg software-properties-common wget

# Instalar Java 11
apt-get install -y openjdk-11-jre-headless
echo "JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64" >> /etc/environment

# Instalar Apache Cassandra
echo "Instalando Cassandra $CASSANDRA_VERSION..."
wget -qO - https://downloads.apache.org/cassandra/KEYS | apt-key add -
echo "deb https://downloads.apache.org/cassandra/debian ${CASSANDRA_VERSION}x main" | \
    tee /etc/apt/sources.list.d/cassandra.sources.list

apt-get update
apt-get install -y cassandra

# Configurar Cassandra
sed -i 's/^cluster_name:.*/cluster_name: thehive/' /etc/cassandra/cassandra.yaml
sed -i 's/^listen_address:.*/listen_address: 192.168.56.10/' /etc/cassandra/cassandra.yaml
sed -i 's/^rpc_address:.*/rpc_address: 192.168.56.10/' /etc/cassandra/cassandra.yaml

# Iniciar Cassandra
systemctl enable cassandra.service
systemctl start cassandra.service

# Aguardar Cassandra inicializar
echo "Aguardando Cassandra inicializar..."
sleep 30

# Instalar Elasticsearch (para indexação)
echo "Instalando Elasticsearch..."
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | apt-key add -
echo "deb https://artifacts.elastic.co/packages/7.x/apt stable main" | \
    tee /etc/apt/sources.list.d/elastic-7.x.list

apt-get update
apt-get install -y elasticsearch

# Configurar Elasticsearch
cat > /etc/elasticsearch/elasticsearch.yml <<EOF
cluster.name: thehive
node.name: thehive-node
network.host: 192.168.56.10
http.port: 9200
cluster.initial_master_nodes: ["thehive-node"]
xpack.security.enabled: false
thread_pool.search.queue_size: 100000
path.repo: ["/opt/elasticsearch/backup"]
EOF

# Criar diretório de backup
mkdir -p /opt/elasticsearch/backup
chown -R elasticsearch:elasticsearch /opt/elasticsearch

# Habilitar e iniciar Elasticsearch
systemctl enable elasticsearch.service
systemctl start elasticsearch.service

# Aguardar Elasticsearch inicializar
echo "Aguardando Elasticsearch inicializar..."
sleep 30

# Instalar TheHive
echo "Instalando TheHive..."
wget -O- https://archives.strangebee.com/keys/strangebee.gpg | \
    gpg --dearmor -o /usr/share/keyrings/strangebee-archive-keyring.gpg

echo 'deb [signed-by=/usr/share/keyrings/strangebee-archive-keyring.gpg] https://deb.strangebee.com thehive-5.2 main' | \
    tee /etc/apt/sources.list.d/strangebee.list

apt-get update
apt-get install -y thehive

# Criar diretórios necessários
mkdir -p /opt/thehive/files
chown -R thehive:thehive /opt/thehive

# Configurar TheHive
cat > /etc/thehive/application.conf <<'EOF'
# TheHive Configuration

# Configuração do servidor
http {
  address = "0.0.0.0"
  port = 9000
}

# Configuração do banco de dados (Cassandra)
db {
  provider = janusgraph
  janusgraph {
    storage {
      backend = cql
      hostname = ["192.168.56.10"]
      cql {
        cluster-name = thehive
        keyspace = thehive
      }
    }
    index.search {
      backend = elasticsearch
      hostname = ["192.168.56.10"]
      index-name = thehive
    }
  }
}

# Storage para arquivos
storage {
  provider = localfs
  localfs {
    location = /opt/thehive/files
  }
}

# Configuração de autenticação
auth {
  providers = [
    {
      name = session
      sessionCookieName = "thehive_session"
    },
    {
      name = local
      defaultUserDomain = "thehive.local"
    }
  ]
}

# Cortex (será configurado após instalação)
play.modules.enabled += org.thp.thehive.connector.cortex.CortexModule
cortex {
  servers = []
}
EOF

# Habilitar e iniciar TheHive
systemctl enable thehive.service
systemctl start thehive.service

# Aguardar TheHive inicializar
echo "Aguardando TheHive inicializar..."
sleep 30

# Configurar firewall
if command -v ufw &> /dev/null; then
    ufw allow 9000/tcp   # TheHive
    ufw allow 9200/tcp   # Elasticsearch
    ufw allow 9042/tcp   # Cassandra
fi

echo "==================================="
echo "TheHive instalado com sucesso!"
echo "==================================="
echo ""
echo "Acesso: http://192.168.56.10:9000"
echo ""
echo "Credenciais padrão:"
echo "  Usuário: admin@thehive.local"
echo "  Senha: secret"
echo ""
echo "IMPORTANTE: Altere a senha padrão no primeiro acesso!"
echo ""
echo "Serviços:"
echo "  - Cassandra: systemctl status cassandra"
echo "  - Elasticsearch: systemctl status elasticsearch"
echo "  - TheHive: systemctl status thehive"
echo ""
echo "Logs:"
echo "  - TheHive: /var/log/thehive/application.log"
echo "  - Cassandra: /var/log/cassandra/system.log"
echo "  - Elasticsearch: /var/log/elasticsearch/"
echo ""
echo "Próximo passo: Integrar com Cortex"
echo "==================================="
