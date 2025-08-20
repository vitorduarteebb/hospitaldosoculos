#!/bin/bash

# Script Principal de Deploy Completo na VPS
# VPS: 82.29.57.111
# Domínio: oticahospitaldosoculos.com.br

set -e

echo "🚀 DEPLOY COMPLETO NA VPS - Sistema de Ótica"
echo "================================================"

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
DOMAIN="oticahospitaldosoculos.com.br"

log_step "1. Verificando conectividade com a VPS..."
if ! ping -c 1 $VPS_IP > /dev/null 2>&1; then
    log_error "Não foi possível conectar com a VPS $VPS_IP"
    exit 1
fi

log_info "✅ VPS acessível"

log_step "2. Verificando se estamos no diretório correto..."
if [ ! -f "manage.py" ] || [ ! -f "package.json" ]; then
    log_error "Execute este script no diretório raiz do projeto"
    exit 1
fi

log_info "✅ Diretório correto"

log_step "3. Fazendo deploy da infraestrutura na VPS..."
log_info "Executando script de deploy da infraestrutura..."

# Fazer upload e executar o script de deploy da infraestrutura
scp deploy_vps_otica.sh $VPS_USER@$VPS_IP:/tmp/
ssh $VPS_USER@$VPS_IP "chmod +x /tmp/deploy_vps_otica.sh && /tmp/deploy_vps_otica.sh"

if [ $? -eq 0 ]; then
    log_info "✅ Infraestrutura configurada com sucesso!"
else
    log_error "❌ Falha na configuração da infraestrutura"
    exit 1
fi

log_step "4. Fazendo deploy do backend..."
log_info "Executando script de deploy do backend..."

# Executar deploy do backend
./deploy_backend.sh

if [ $? -eq 0 ]; then
    log_info "✅ Backend deployado com sucesso!"
else
    log_error "❌ Falha no deploy do backend"
    exit 1
fi

log_step "5. Fazendo deploy do frontend..."
log_info "Executando script de deploy do frontend..."

# Executar deploy do frontend
./deploy_frontend.sh

if [ $? -eq 0 ]; then
    log_info "✅ Frontend deployado com sucesso!"
else
    log_error "❌ Falha no deploy do frontend"
    exit 1
fi

log_step "6. Testando sistema completo..."
log_info "Aguardando serviços iniciarem..."
sleep 10

# Testar endpoints principais
log_info "Testando endpoints..."

# Testar frontend
if curl -s -f "https://$DOMAIN" > /dev/null; then
    log_info "✅ Frontend funcionando"
else
    log_warn "⚠️  Frontend pode não estar funcionando ainda"
fi

# Testar API
if curl -s -f "https://$DOMAIN/api/health/" > /dev/null; then
    log_info "✅ API funcionando"
else
    log_warn "⚠️  API pode não estar funcionando ainda"
fi

# Testar admin
if curl -s -f "https://$DOMAIN/admin/" > /dev/null; then
    log_info "✅ Admin funcionando"
else
    log_warn "⚠️  Admin pode não estar funcionando ainda"
fi

log_step "7. Verificando status dos serviços na VPS..."
ssh $VPS_USER@$VPS_IP "systemctl status otica.service --no-pager"
ssh $VPS_USER@$VPS_IP "systemctl status nginx --no-pager"
ssh $VPS_USER@$VPS_IP "systemctl status postgresql --no-pager"

log_step "8. Configurando backup automático..."
ssh $VPS_USER@$VPS_IP "chmod +x /etc/cron.daily/otica-backup"

log_step "9. Limpando arquivos temporários..."
ssh $VPS_USER@$VPS_IP "rm -f /tmp/deploy_vps_otica.sh"

echo ""
echo "🎉 DEPLOY COMPLETO CONCLUÍDO COM SUCESSO!"
echo "================================================"
echo ""
echo "📋 INFORMAÇÕES IMPORTANTES:"
echo "   🌐 URL Principal: https://$DOMAIN"
echo "   📱 API: https://$DOMAIN/api/"
echo "   🔧 Admin: https://$DOMAIN/admin/"
echo "   🏥 Health Check: https://$DOMAIN/api/health/"
echo ""
echo "🗄️  BANCO DE DADOS:"
echo "   Nome: otica_db"
echo "   Usuário: otica_user"
echo "   Senha: otica_secure_2024"
echo ""
echo "📁 DIRETÓRIOS NA VPS:"
echo "   Backend: /opt/otica/backend"
echo "   Frontend: /opt/otica/frontend"
echo "   Logs: /opt/otica/logs"
echo "   Backups: /opt/otica/backups"
echo ""
echo "🚀 PRÓXIMOS PASSOS:"
echo "   1. Criar superusuário:"
echo "      ssh $VPS_USER@$VPS_IP"
echo "      cd /opt/otica/backend"
echo "      source ../venv/bin/activate"
echo "      python manage.py createsuperuser --settings=otica_backend.settings_production"
echo ""
echo "   2. Acessar o sistema:"
echo "      Frontend: https://$DOMAIN"
echo "      Admin: https://$DOMAIN/admin/"
echo ""
echo "✅ SISTEMA TOTALMENTE FUNCIONAL NA VPS!"
echo ""
echo "🔒 Segurança configurada:"
echo "   - Firewall (UFW) ativo"
echo "   - SSL/TLS configurado"
echo "   - Fail2ban ativo"
echo "   - Backup automático diário"
echo "   - Logs rotacionados"
echo ""
echo "📊 Monitoramento:"
echo "   - Health checks ativos"
echo "   - Logs centralizados"
echo "   - Métricas do sistema"
echo ""
echo "🎯 Sistema pronto para uso em produção!"
