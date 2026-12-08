#!/bin/bash
#
# Script de Setup Completo do SOC Distribuído
# Executar no Ubuntu WSL2 após reinicialização
#
# Uso: bash setup-completo.sh
#

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                                                                ║"
echo "║        Setup Automatizado - SOC Distribuído                    ║"
echo "║        WSL2 + Docker + 4 Containers                            ║"
echo "║                                                                ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Função para imprimir com cor
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${NC}→ $1${NC}"
}

# Verificar se está rodando no WSL
if ! grep -q Microsoft /proc/version; then
    print_error "Este script deve ser executado no WSL2!"
    exit 1
fi

print_success "WSL2 detectado!"
echo ""

# ==================================================
# ETAPA 1: Atualizar Sistema
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 1: Atualizando Ubuntu..."
echo "════════════════════════════════════════════════════════════════"
print_info "Executando apt update..."
sudo apt update -qq

print_info "Executando apt upgrade..."
sudo apt upgrade -y -qq

print_success "Sistema atualizado!"
echo ""

# ==================================================
# ETAPA 2: Instalar Docker Engine
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 2: Instalando Docker Engine..."
echo "════════════════════════════════════════════════════════════════"

if command -v docker &> /dev/null; then
    print_warning "Docker já instalado!"
    docker --version
else
    print_info "Baixando script de instalação..."
    curl -fsSL https://get.docker.com -o get-docker.sh
    
    print_info "Instalando Docker..."
    sudo sh get-docker.sh
    
    print_info "Adicionando usuário ao grupo docker..."
    sudo usermod -aG docker $USER
    
    print_success "Docker instalado!"
    
    rm get-docker.sh
fi

echo ""

# ==================================================
# ETAPA 3: Instalar Docker Compose
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 3: Instalando Docker Compose..."
echo "════════════════════════════════════════════════════════════════"

if command -v docker-compose &> /dev/null; then
    print_warning "Docker Compose já instalado!"
    docker-compose --version
else
    print_info "Instalando Docker Compose..."
    sudo apt install -y docker-compose -qq
    
    print_success "Docker Compose instalado!"
fi

echo ""

# ==================================================
# ETAPA 4: Verificar Docker Funcionando
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 4: Verificando Docker..."
echo "════════════════════════════════════════════════════════════════"

print_info "Iniciando serviço Docker..."
sudo service docker start

sleep 3

if sudo docker ps &> /dev/null; then
    print_success "Docker funcionando corretamente!"
    docker --version
    docker-compose --version
else
    print_error "Docker não está funcionando!"
    exit 1
fi

echo ""

# ==================================================
# ETAPA 5: Copiar Projeto
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 5: Copiando projeto para WSL..."
echo "════════════════════════════════════════════════════════════════"

PROJECT_DIR="/opt/soc-distribuido"

if [ -d "$PROJECT_DIR" ]; then
    print_warning "Diretório já existe. Fazendo backup..."
    sudo mv "$PROJECT_DIR" "${PROJECT_DIR}.backup-$(date +%Y%m%d-%H%M%S)"
fi

print_info "Criando diretório do projeto..."
sudo mkdir -p "$PROJECT_DIR"
sudo chown $USER:$USER "$PROJECT_DIR"

print_info "Copiando arquivos..."
cp -r "/mnt/c/Users/Windows Lite BR/Documents/soc-distribuido/"* "$PROJECT_DIR/"

cd "$PROJECT_DIR"

print_success "Projeto copiado para $PROJECT_DIR"
echo ""

# ==================================================
# ETAPA 6: Ajustar Permissões
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 6: Ajustando permissões..."
echo "════════════════════════════════════════════════════════════════"

print_info "Ajustando permissões de scripts..."
chmod +x docker/zeek/entrypoint.sh
chmod +x scripts/*.sh 2>/dev/null || true
chmod +x scripts/*.py 2>/dev/null || true

# Converter line endings se necessário
print_info "Convertendo line endings (Windows → Linux)..."
sudo apt install -y dos2unix -qq
find . -type f -name "*.sh" -exec dos2unix {} \; 2>/dev/null || true
find . -type f -name "*.py" -exec dos2unix {} \; 2>/dev/null || true
find . -type f -name "*.yml" -exec dos2unix {} \; 2>/dev/null || true
find . -type f -name "*.conf" -exec dos2unix {} \; 2>/dev/null || true

print_success "Permissões ajustadas!"
echo ""

# ==================================================
# ETAPA 7: Verificar docker-compose.yml
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 7: Validando docker-compose.yml..."
echo "════════════════════════════════════════════════════════════════"

if docker-compose config &> /dev/null; then
    print_success "docker-compose.yml válido!"
else
    print_error "Erro no docker-compose.yml!"
    docker-compose config
    exit 1
fi

echo ""

# ==================================================
# ETAPA 8: Iniciar Containers
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 8: Iniciando containers..."
echo "════════════════════════════════════════════════════════════════"

print_warning "Isso pode levar 5-10 minutos..."
print_info "Baixando imagens Docker..."

docker-compose pull

print_info "Iniciando containers..."
docker-compose up -d

print_success "Containers iniciados!"
echo ""

# ==================================================
# ETAPA 9: Aguardar Inicialização
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 9: Aguardando inicialização completa..."
echo "════════════════════════════════════════════════════════════════"

print_info "Aguardando 60 segundos para inicialização..."
for i in {60..1}; do
    echo -ne "\r   ${i} segundos restantes...   "
    sleep 1
done
echo ""

print_success "Aguardado!"
echo ""

# ==================================================
# ETAPA 10: Verificar Status
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "ETAPA 10: Verificando status dos containers..."
echo "════════════════════════════════════════════════════════════════"

docker-compose ps

echo ""

# Verificar containers rodando
RUNNING=$(docker-compose ps | grep "Up" | wc -l)
TOTAL=$(docker-compose ps | grep -v "Name" | wc -l)

if [ $RUNNING -eq $TOTAL ]; then
    print_success "Todos os containers estão rodando! ($RUNNING/$TOTAL)"
else
    print_warning "Alguns containers podem estar inicializando... ($RUNNING/$TOTAL)"
    print_info "Execute 'docker-compose logs -f' para ver os logs"
fi

echo ""

# ==================================================
# RESULTADO FINAL
# ==================================================
echo "════════════════════════════════════════════════════════════════"
echo "✅ SETUP CONCLUÍDO COM SUCESSO!"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "📊 URLs de Acesso (do navegador Windows):"
echo ""
echo "   • Wazuh Dashboard:  https://localhost:443"
echo "     Usuário: admin"
echo "     Senha: Verificar logs: docker-compose logs wazuh | grep Password"
echo ""
echo "   • TheHive:          http://localhost:9000"
echo "     Primeiro acesso: Criar usuário admin"
echo ""
echo "   • Cortex:           http://localhost:9001"
echo "     Primeiro acesso: Criar usuário admin"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo "📝 Próximos Passos:"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "1. Ver logs em tempo real:"
echo "   docker-compose logs -f"
echo ""
echo "2. Configurar integrações:"
echo "   - TheHive → Cortex (gerar API keys)"
echo "   - Wazuh → TheHive (atualizar script Python)"
echo ""
echo "3. Testar conectividade:"
echo "   docker exec soc-wazuh ping -c 3 thehive"
echo ""
echo "4. Executar estudo de caso:"
echo "   sudo apt install hydra -y"
echo "   hydra -l root -P /usr/share/wordlists/rockyou.txt ssh://172.20.0.10"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo "🆘 Comandos Úteis:"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "   docker-compose ps              # Ver status"
echo "   docker-compose logs -f         # Ver logs"
echo "   docker-compose restart wazuh   # Reiniciar um container"
echo "   docker-compose down            # Parar tudo"
echo "   docker stats                   # Ver uso de recursos"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo ""

print_success "Setup concluído! Acesse as URLs acima para começar."
echo ""
