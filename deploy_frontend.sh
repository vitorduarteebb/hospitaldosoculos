#!/bin/bash

# Script para Deploy do Frontend na VPS
# VPS: 82.29.57.111
# Domínio: oticahospitaldosoculos.com.br

set -e

echo "🚀 Iniciando deploy do frontend na VPS..."

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Função para log colorido
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# Configurações
VPS_IP="82.29.57.111"
VPS_USER="root"
VPS_DIR="/opt/otica/frontend"
DOMAIN="oticahospitaldosoculos.com.br"

log_step "1. Verificando se estamos no diretório correto..."
if [ ! -f "package.json" ]; then
    log_error "Execute este script no diretório raiz do projeto (onde está o package.json)"
    exit 1
fi

log_step "2. Instalando dependências do frontend..."
npm install

log_step "3. Configurando variáveis de ambiente para produção..."
cat > .env.local << EOF
# Variáveis de Ambiente para Produção
REACT_APP_API_URL=https://$DOMAIN/api/
GENERATE_SOURCEMAP=false
REACT_APP_ENV=production
EOF

log_step "4. Fazendo build de produção..."
npm run build:prod

if [ ! -d "build" ]; then
    log_error "Build falhou! Verifique os erros acima."
    exit 1
fi

log_info "✅ Build concluído com sucesso!"

log_step "5. Fazendo upload para a VPS..."
log_info "Fazendo upload do diretório build/ para $VPS_USER@$VPS_IP:$VPS_DIR/"

# Criar diretório remoto se não existir
ssh $VPS_USER@$VPS_IP "mkdir -p $VPS_DIR"

# Fazer upload dos arquivos
scp -r build/* $VPS_USER@$VPS_IP:$VPS_DIR/

log_step "6. Configurando permissões na VPS..."
ssh $VPS_USER@$VPS_IP "chown -R otica:otica $VPS_DIR && chmod -R 755 $VPS_DIR"

log_step "7. Verificando se o frontend está funcionando..."
sleep 3

# Testar se o frontend está respondendo
if curl -s -f "https://$DOMAIN" > /dev/null; then
    log_info "✅ Frontend funcionando em https://$DOMAIN"
else
    log_warn "⚠️  Frontend pode não estar funcionando ainda. Aguarde alguns minutos."
fi

log_info ""
log_info "🎉 DEPLOY DO FRONTEND CONCLUÍDO!"
log_info ""
log_info "📋 URLs:"
log_info "   🌐 Frontend: https://$DOMAIN"
log_info "   📱 API: https://$DOMAIN/api/"
log_info "   🔧 Admin: https://$DOMAIN/admin/"
log_info ""
log_info "✅ Frontend agora está rodando na VPS!"
