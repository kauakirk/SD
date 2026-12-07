param(
    [Parameter(Mandatory = $true)]
    [string]$Chave
)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$destino = Join-Path $raiz "config\wazuh\integrations\thehive.key"
Set-Content -Path $destino -Value $Chave.Trim() -Encoding ascii -NoNewline
Write-Host "Chave gravada em config\wazuh\integrations\thehive.key"
Set-Location $raiz
docker compose restart wazuh.manager
Write-Host "Manager reiniciado. O script 99-soc copia a chave na subida."
