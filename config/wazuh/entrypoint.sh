#!/bin/sh
cp /opt/soc/99-soc /etc/cont-init.d/99-soc
chmod 755 /etc/cont-init.d/99-soc
exec /init
