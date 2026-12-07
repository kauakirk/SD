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
chown wazuh-indexer:wazuh-indexer /var/lib/wazuh-indexer /var/log/wazuh-indexer || true
chmod 600 /usr/share/wazuh-indexer/certs/*-key.pem /etc/ssl/filebeat.key || true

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

/usr/share/wazuh-dashboard/bin/opensearch-dashboards >/var/log/wazuh-dashboard-console.log 2>&1 &
exec /bin/bash /opt/soc/entrypoint.sh
