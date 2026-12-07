$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
Set-Location $raiz

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "Docker nao esta no PATH. Instale o Docker Desktop e abra este terminal de novo."
    exit 1
}

$certs = Join-Path $raiz "config\wazuh\wazuh_indexer_ssl_certs\root-ca.pem"
if (-not (Test-Path $certs)) {
    Write-Host "Gerando certificados do indexer do Wazuh..."
    docker compose -f .\config\wazuh\generate-indexer-certs.yml run --rm generator
}

Write-Host "Construindo as quatro imagens (Zeek, Wazuh, TheHive, Cortex)..."
docker build -t cortexneurons/localipcontext:1.0 .\config\cortex
docker compose build

Write-Host "Subindo os quatro conteineres. A primeira vez pode levar varios minutos."
docker compose up -d
docker compose ps
Write-Host ""
Write-Host "Wazuh:    https://localhost:8443  admin / SecretPassword"
Write-Host "TheHive:  http://localhost:9000   senha no log: docker compose logs thehive"
Write-Host "Cortex:   http://localhost:9001   senha no log: docker compose logs cortex"
Write-Host "SSH alvo: localhost:2222          lab / lab-correta"
Write-Host ""
Write-Host "Depois de criar a API key do TheHive: .\scripts\aplicar-chave-thehive.ps1 -Chave <key>"
