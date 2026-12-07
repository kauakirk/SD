#!/bin/bash
mkdir -p /opt/elasticsearch/data /data/files /data/db
chown -R 1000:1000 /data/files /data/db
chown -R elasticsearch:elasticsearch /opt/elasticsearch
su elasticsearch -s /bin/bash -c 'export ES_JAVA_OPTS="-Xms384m -Xmx384m"; exec /opt/elasticsearch/bin/elasticsearch -Ediscovery.type=single-node -Expack.security.enabled=false -Ehttp.host=127.0.0.1 -Etransport.host=127.0.0.1 -Ebootstrap.memory_lock=false -Eingest.geoip.downloader.enabled=false -Epath.data=/opt/elasticsearch/data' >/var/log/elasticsearch.log 2>&1 &

for _ in $(seq 1 60); do
  (echo >/dev/tcp/127.0.0.1/9200) >/dev/null 2>&1 && break
  sleep 3
done

export TH_SECRET=laboratorio-soc-thehive-chave-local-32chars
export TH_INDEX_BACKEND=elasticsearch
export TH_ELASTICSEARCH_HOSTNAMES=127.0.0.1
export TH_CQL_WAIT=0
export JAVA_OPTS="-Xms512m -Xmx512m"
exec su thehive -s /bin/bash -c "/opt/thehive/entrypoint"
