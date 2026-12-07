#!/bin/bash
mkdir -p /opt/elasticsearch/data /tmp/cortex-jobs
chown -R elasticsearch:elasticsearch /opt/elasticsearch
su elasticsearch -s /bin/bash -c 'export ES_JAVA_OPTS="-Xms384m -Xmx384m"; exec /opt/elasticsearch/bin/elasticsearch -Ediscovery.type=single-node -Expack.security.enabled=false -Ehttp.host=127.0.0.1 -Etransport.host=127.0.0.1 -Ebootstrap.memory_lock=false -Eingest.geoip.downloader.enabled=false -Epath.data=/opt/elasticsearch/data' >/var/log/elasticsearch.log 2>&1 &

for _ in $(seq 1 60); do
  (echo >/dev/tcp/127.0.0.1/9200) >/dev/null 2>&1 && break
  sleep 3
done

export es_uri="http://127.0.0.1:9200"
export job_directory=/tmp/cortex-jobs
exec /opt/cortex/entrypoint --es-uri "http://127.0.0.1:9200" --secret laboratorio-soc-cortex-chave-local-32chars --analyzer-url "file:///opt/cortex/analyzers/LocalIpContext/LocalIpContext.json"
