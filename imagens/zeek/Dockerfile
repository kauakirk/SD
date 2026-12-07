FROM zeek/zeek:7.2.0

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends openssh-server \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /run/sshd /logs/current \
    && ssh-keygen -A \
    && useradd -m -s /bin/bash lab \
    && echo 'lab:lab-correta' | chpasswd \
    && printf '%s\n' 'Port 2222' 'PasswordAuthentication yes' 'PermitRootLogin no' > /etc/ssh/sshd_config.d/lab.conf

COPY config/zeek/capture.zeek /site/capture.zeek
COPY imagens/zeek/start.sh /start.sh

EXPOSE 2222
ENTRYPOINT ["/bin/bash", "/start.sh"]
