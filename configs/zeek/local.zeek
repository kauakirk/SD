##! Local site policy. Customize as appropriate.
##!
##! This file will not be overwritten when upgrading or reinstalling!

# Habilitar logs em JSON
@load policy/tuning/json-logs.zeek

# Protocolos
@load policy/protocols/conn/known-hosts
@load policy/protocols/conn/known-services
@load policy/protocols/dns/detect-external-names
@load policy/protocols/ftp/detect
@load policy/protocols/http/detect-sqli
@load policy/protocols/http/detect-webapps
@load policy/protocols/smb
@load policy/protocols/ssh/detect-bruteforcing
@load policy/protocols/ssh/interesting-hostnames
@load policy/protocols/ssl/known-certs
@load policy/protocols/ssl/validate-certs

# Frameworks
@load frameworks/files/extract-all-files

# Configurações de detecção
redef SSH::password_guesses_limit = 10;
redef HTTP::default_capture_password = T;

# Logs adicionais
@load base/frameworks/notice
