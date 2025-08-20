#!/bin/bash

# Script para Deploy do Backend na VPS
# VPS: 82.29.57.111
# Domínio: oticahospitaldosoculos.com.br

set -e

echo "🚀 Iniciando deploy do backend na VPS..."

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
VPS_DIR="/opt/otica/backend"
DOMAIN="oticahospitaldosoculos.com.br"

log_step "1. Verificando se estamos no diretório correto..."
if [ ! -f "manage.py" ]; then
    log_error "Execute este script no diretório raiz do projeto (onde está o manage.py)"
    exit 1
fi

log_step "2. Criando diretório temporário para upload..."
TEMP_DIR=$(mktemp -d)
BACKEND_DIR="$TEMP_DIR/backend"

mkdir -p "$BACKEND_DIR"

log_step "3. Copiando arquivos do backend..."
cp -r otica_backend/ "$BACKEND_DIR/"
cp -r otica_app/ "$BACKEND_DIR/"
cp manage.py "$BACKEND_DIR/"
cp requirements.txt "$BACKEND_DIR/"
cp production/config/gunicorn.conf.py "$BACKEND_DIR/"

log_step "4. Removendo arquivos desnecessários..."
find "$BACKEND_DIR" -name "*.pyc" -delete
find "$BACKEND_DIR" -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
find "$BACKEND_DIR" -name ".pytest_cache" -type d -exec rm -rf {} + 2>/dev/null || true

log_step "5. Fazendo upload para a VPS..."
log_info "Fazendo upload do backend para $VPS_USER@$VPS_IP:$VPS_DIR/"

# Fazer upload dos arquivos
scp -r "$BACKEND_DIR"/* $VPS_USER@$VPS_IP:$VPS_DIR/

log_step "6. Configurando permissões na VPS..."
ssh $VPS_USER@$VPS_IP "chown -R otica:otica $VPS_DIR && chmod -R 755 $VPS_DIR"

log_step "7. Instalando dependências Python na VPS..."
ssh $VPS_USER@$VPS_IP "cd $VPS_DIR && source /opt/otica/venv/bin/activate && pip install -r requirements.txt"

log_step "8. Executando migrações..."
ssh $VPS_USER@$VPS_IP "cd $VPS_DIR && source /opt/otica/venv/bin/activate && python manage.py migrate --settings=otica_backend.settings_production"

log_step "9. Coletando arquivos estáticos..."
ssh $VPS_USER@$VPS_IP "cd $VPS_DIR && source /opt/otica/venv/bin/activate && python manage.py collectstatic --noinput --settings=otica_backend.settings_production"

log_step "10. Reiniciando serviço..."
ssh $VPS_USER@$VPS_IP "systemctl restart otica.service"

log_step "11. Verificando status do serviço..."
ssh $VPS_USER@$VPS_IP "systemctl status otica.service --no-pager"

log_step "12. Testando API..."
sleep 5

# Testar se a API está respondendo
if curl -s -f "https://$DOMAIN/api/health/" > /dev/null; then
    log_info "✅ API funcionando em https://$DOMAIN/api/health/"
else
    log_warn "⚠️  API pode não estar funcionando ainda. Aguarde alguns minutos."
fi

log_step "13. Limpando arquivos temporários..."
rm -rf "$TEMP_DIR"

log_info ""
log_info "🎉 DEPLOY DO BACKEND CONCLUÍDO!"
log_info ""
log_info "📋 URLs:"
log_info "   🌐 Frontend: https://$DOMAIN"
log_info "   📱 API: https://$DOMAIN/api/"
log_info "   🔧 Admin: https://$DOMAIN/admin/"
log_info "   🏥 Health Check: https://$DOMAIN/api/health/"
log_info ""
log_info "✅ Backend agora está rodando na VPS!"
log_info ""
log_info "🚀 Próximo passo: Criar superusuário"
log_info "   Execute: ssh $VPS_USER@$VPS_IP"
log_info "   Depois: cd /opt/otica/backend && source ../venv/bin/activate"
log_info "   E então: python manage.py createsuperuser --settings=otica_backend.settings_production"
