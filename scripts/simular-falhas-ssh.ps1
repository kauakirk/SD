$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)
docker run --rm --network soc-lab -v "${PWD}/scripts/simular-falhas-ssh.sh:/simular.sh:ro" alpine:3.20 sh /simular.sh
