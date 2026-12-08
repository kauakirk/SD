FROM wazuh/wazuh-indexer:4.12.0 AS indexer
FROM wazuh/wazuh-dashboard:4.12.0 AS dashboard
FROM wazuh/wazuh-manager:4.12.0

USER root
COPY --from=indexer /usr/share/wazuh-indexer /usr/share/wazuh-indexer
COPY --from=dashboard /usr/share/wazuh-dashboard /usr/share/wazuh-dashboard
RUN (getent group wazuh-indexer >/dev/null || groupadd -r wazuh-indexer) \
    && (id wazuh-indexer >/dev/null 2>&1 || useradd -r -g wazuh-indexer -d /usr/share/wazuh-indexer -s /sbin/nologin wazuh-indexer) \
    && mkdir -p /var/lib/wazuh-indexer /var/log/wazuh-indexer \
    && chown -R wazuh-indexer:wazuh-indexer /usr/share/wazuh-indexer /var/lib/wazuh-indexer /var/log/wazuh-indexer \
    && (getent group wazuh-dashboard >/dev/null || groupadd -r wazuh-dashboard) \
    && (id wazuh-dashboard >/dev/null 2>&1 || useradd -r -g wazuh-dashboard -d /usr/share/wazuh-dashboard -s /sbin/nologin wazuh-dashboard) \
    && mkdir -p /var/log/wazuh-dashboard \
    && chown -R wazuh-dashboard:wazuh-dashboard /usr/share/wazuh-dashboard /var/log/wazuh-dashboard

COPY imagens/wazuh/start.sh /soc-wazuh-start.sh
COPY config/wazuh/entrypoint.sh /opt/soc/entrypoint.sh
COPY config/wazuh/99-soc /opt/soc/99-soc

ENTRYPOINT ["/bin/bash", "/soc-wazuh-start.sh"]
