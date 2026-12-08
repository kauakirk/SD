FROM ubuntu:24.04

# Evitar interações durante instalação
ENV DEBIAN_FRONTEND=noninteractive

# Instalar dependências
RUN apt-get update && apt-get install -y \
    curl \
    wget \
    gnupg \
    lsb-release \
    ca-certificates \
    software-properties-common \
    && rm -rf /var/lib/apt/lists/*

# Adicionar repositório Zeek
RUN echo "deb http://download.opensuse.org/repositories/security:/zeek/xUbuntu_24.04/ /" | \
    tee /etc/apt/sources.list.d/security:zeek.list && \
    curl -fsSL https://download.opensuse.org/repositories/security:zeek/xUbuntu_24.04/Release.key | \
    gpg --dearmor -o /etc/apt/trusted.gpg.d/security_zeek.gpg

# Instalar Zeek
RUN apt-get update && apt-get install -y zeek && \
    rm -rf /var/lib/apt/lists/*

# Adicionar Zeek ao PATH
ENV PATH="/opt/zeek/bin:${PATH}"

# Instalar Filebeat
RUN curl -fsSL https://artifacts.elastic.co/GPG-KEY-elasticsearch | \
    gpg --dearmor -o /usr/share/keyrings/elastic-keyring.gpg && \
    echo "deb [signed-by=/usr/share/keyrings/elastic-keyring.gpg] https://artifacts.elastic.co/packages/7.x/apt stable main" | \
    tee /etc/apt/sources.list.d/elastic-7.x.list && \
    apt-get update && apt-get install -y filebeat && \
    rm -rf /var/lib/apt/lists/*

# Criar diretórios necessários
RUN mkdir -p /opt/zeek/logs/current && \
    mkdir -p /var/log/filebeat

# Script de inicialização
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

WORKDIR /opt/zeek

ENTRYPOINT ["/entrypoint.sh"]
