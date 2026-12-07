FROM docker.elastic.co/elasticsearch/elasticsearch:7.17.9 AS es
FROM thehiveproject/cortex:3.1.7

USER root
COPY --from=es /usr/share/elasticsearch /opt/elasticsearch
RUN (id elasticsearch >/dev/null 2>&1 || useradd --system --home /opt/elasticsearch --shell /bin/bash elasticsearch) \
    && chown -R elasticsearch:elasticsearch /opt/elasticsearch

COPY imagens/cortex/start.sh /soc-cortex-start.sh
COPY config/cortex/analyzers /opt/cortex/analyzers
ENTRYPOINT ["/bin/bash", "/soc-cortex-start.sh"]
