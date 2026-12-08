#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mkdir -p /usr/share/wazuh-indexer/certs /usr/share/wazuh-dashboard/certs /var/lib/wazuh-indexer /var/log/wazuh-indexer /var/run/wazuh-indexer /etc/sysconfig
if [ ! -f /etc/sysconfig/wazuh-indexer ]; then
  printf '%s\n' \
    'OPENSEARCH_HOME=/usr/share/wazuh-indexer' \
    'OPENSEARCH_PATH_CONF=/usr/share/wazuh-indexer' \
    'PID_DIR=/var/run/wazuh-indexer' \
    > /etc/sysconfig/wazuh-indexer
fi
cp /certs/root-ca.pem /usr/share/wazuh-indexer/certs/root-ca.pem
cp /certs/wazuh.indexer.pem /usr/share/wazuh-indexer/certs/wazuh.indexer.pem
cp /certs/wazuh.indexer-key.pem /usr/share/wazuh-indexer/certs/wazuh.indexer.key
cp /certs/admin.pem /usr/share/wazuh-indexer/certs/admin.pem
cp /certs/admin-key.pem /usr/share/wazuh-indexer/certs/admin-key.pem
cp /certs/root-ca.pem /usr/share/wazuh-dashboard/certs/root-ca.pem
cp /certs/wazuh.dashboard.pem /usr/share/wazuh-dashboard/certs/wazuh-dashboard.pem
cp /certs/wazuh.dashboard-key.pem /usr/share/wazuh-dashboard/certs/wazuh-dashboard-key.pem
cp /certs/root-ca-manager.pem /etc/ssl/root-ca.pem
cp /certs/wazuh.manager.pem /etc/ssl/filebeat.pem
cp /certs/wazuh.manager-key.pem /etc/ssl/filebeat.key

# Ajustar permissões dos certificados do indexer
chown -R wazuh-indexer:wazuh-indexer /usr/share/wazuh-indexer/certs
chmod 644 /usr/share/wazuh-indexer/certs/*.pem
chmod 600 /usr/share/wazuh-indexer/certs/*-key.pem

# Ajustar permissões dos diretórios do indexer
chown -R wazuh-indexer:wazuh-indexer /var/lib/wazuh-indexer /var/log/wazuh-indexer /usr/share/wazuh-indexer

# Ajustar permissões do filebeat
chmod 644 /etc/ssl/root-ca.pem /etc/ssl/filebeat.pem
chmod 600 /etc/ssl/filebeat.key

export OPENSEARCH_JAVA_OPTS="-Xms512m -Xmx512m"
export NODE_OPTIONS="--max-old-space-size=384"
/var/ossec/framework/python/bin/python3 - <<'PY' >/var/log/wazuh-indexer-console.log 2>&1 &
import os, pwd
user = pwd.getpwnam("wazuh-indexer")
os.setgid(user.pw_gid)
os.setuid(user.pw_uid)
os.environ["OPENSEARCH_JAVA_OPTS"] = "-Xms512m -Xmx512m"
os.environ["PATH"] = "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
os.execv("/usr/share/wazuh-indexer/bin/opensearch", ["/usr/share/wazuh-indexer/bin/opensearch"])
PY

for _ in $(seq 1 60); do
  curl -sk -u admin:SecretPassword https://127.0.0.1:9200 >/dev/null && break
  sleep 3
done

# Ajustar permissões do Dashboard antes de iniciar
chown -R wazuh-dashboard:wazuh-dashboard /usr/share/wazuh-dashboard /var/log/wazuh-dashboard /usr/share/wazuh-dashboard/certs

# Iniciar Dashboard como usuário wazuh-dashboard (não root)
/var/ossec/framework/python/bin/python3 - <<'PY' >/var/log/wazuh-dashboard-console.log 2>&1 &
import os, pwd
user = pwd.getpwnam("wazuh-dashboard")
os.setgid(user.pw_gid)
os.setuid(user.pw_uid)
os.environ["NODE_OPTIONS"] = "--max-old-space-size=384"
os.environ["PATH"] = "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
os.execv("/usr/share/wazuh-dashboard/bin/opensearch-dashboards", ["/usr/share/wazuh-dashboard/bin/opensearch-dashboards"])
PY

exec /bin/bash /opt/soc/entrypoint.sh
