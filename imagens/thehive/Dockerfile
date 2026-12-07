FROM docker.elastic.co/elasticsearch/elasticsearch:7.17.9 AS es
FROM strangebee/thehive:5.2

USER root
COPY --from=es /usr/share/elasticsearch /opt/elasticsearch
RUN (id elasticsearch >/dev/null 2>&1 || useradd --system --home /opt/elasticsearch --shell /bin/bash elasticsearch) \
    && chown -R elasticsearch:elasticsearch /opt/elasticsearch

COPY imagens/thehive/start.sh /soc-thehive-start.sh
ENTRYPOINT ["/bin/bash", "/soc-thehive-start.sh"]
