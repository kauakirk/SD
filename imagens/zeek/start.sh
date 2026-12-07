#!/bin/bash
mkdir -p /logs/current /run/sshd
/usr/sbin/sshd
exec /usr/local/zeek/bin/zeek -i eth0 -C /site/capture.zeek
