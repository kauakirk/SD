# Politica minima do sensor. JSON de uma linha por evento para o agente do Wazuh.
@load base/protocols/conn
@load base/protocols/ssh
@load base/protocols/dns
@load base/protocols/http
@load base/protocols/ssl
@load base/files/hash
@load policy/tuning/json-logs.zeek

redef Log::default_logdir = "/logs/current";
redef LogAscii::use_json = T;
