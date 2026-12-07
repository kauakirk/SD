$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$gh = Join-Path $raiz ".tools\gh\bin\gh.exe"

if (-not (Test-Path $gh)) {
    Write-Host "GitHub CLI portable nao encontrado em .tools. Rode este script de novo apos o assistente baixar o gh."
    exit 1
}

Set-Location $raiz

$auth = & $gh auth status 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Autorize o GitHub CLI no navegador (codigo de uso unico sera exibido)."
    & $gh auth login -h github.com -p https -w -s repo
}

if (git remote get-url origin 2>$null) {
    Write-Host "Remoto origin ja existe. Enviando commits..."
    git push -u origin main
    & $gh repo view --web 2>$null
    exit $LASTEXITCODE
}

Write-Host "Criando repositorio privado soc-distribuido na sua conta GitHub..."
& $gh repo create soc-distribuido `
    --private `
    --description "Laboratorio SOC distribuido - Zeek, Wazuh, TheHive, Cortex" `
    --source . `
    --remote origin `
    --push

Write-Host "Pronto. Abrindo o repositorio no navegador."
& $gh repo view --web