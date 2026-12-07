#!/bin/sh
# Oito tentativas de login SSH com senha errada contra o alvo do laboratorio.
# So faz sentido dentro da rede Docker soc-lab, no servico zeek, porta 2222.
set -e
apk add --no-cache openssh-client sshpass >/dev/null
i=0
while [ "$i" -lt 8 ]; do
  sshpass -p senha-errada ssh -p 2222 \
    -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null \
    -o PreferredAuthentications=password \
    -o PubkeyAuthentication=no \
    -o ConnectTimeout=5 \
    lab@zeek true || true
  i=$((i + 1))
done
echo "oito tentativas enviadas ao alvo do laboratorio"
