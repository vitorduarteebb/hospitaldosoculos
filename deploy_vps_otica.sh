#!/bin/bash

# Script de Deploy para VPS - Sistema de Ótica
# VPS: 82.29.57.111
# Domínio: oticahospitaldosoculos.com.br

set -e

echo "🚀 Iniciando deploy na VPS - Sistema de Ótica..."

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

# Configurações da VPS
VPS_IP="82.29.57.111"
VPS_USER="root"
DOMAIN="oticahospitaldosoculos.com.br"
OTICA_USER="otica"
OTICA_GROUP="otica"
OTICA_DIR="/opt/otica"

log_step "1. Atualizando sistema da VPS..."
apt-get update
apt-get upgrade -y

log_step "2. Instalando dependências do sistema..."
apt-get install -y \
    python3 \
    python3-pip \
    python3-venv \
    python3-dev \
    postgresql \
    postgresql-contrib \
    nginx \
    certbot \
    python3-certbot-nginx \
    curl \
    git \
    build-essential \
    libpq-dev \
    libjpeg-dev \
    libpng-dev \
    libfreetype6-dev \
    libwebp-dev \
    ufw \
    fail2ban \
    htop \
    nginx-extras

log_step "3. Configurando firewall (UFW)..."
ufw --force enable
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow 80
ufw allow 443
ufw allow 8000
ufw status

log_step "4. Configurando PostgreSQL..."
systemctl start postgresql
systemctl enable postgresql

# Criar usuário e banco
sudo -u postgres psql -c "CREATE DATABASE otica_db;" || log_warn "Database já existe"
sudo -u postgres psql -c "CREATE USER otica_user WITH PASSWORD 'otica_secure_2024';" || log_warn "Usuário já existe"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE otica_db TO otica_user;"
sudo -u postgres psql -c "ALTER USER otica_user CREATEDB;"

log_info "Senha do banco PostgreSQL: otica_secure_2024"
log_warn "⚠️  Salve esta senha em local seguro!"

log_step "5. Criando usuário do sistema..."
if ! id "$OTICA_USER" &>/dev/null; then
    useradd -r -s /bin/bash -d $OTICA_DIR $OTICA_USER
fi

if ! getent group "$OTICA_GROUP" &>/dev/null; then
    groupadd $OTICA_GROUP
    usermod -a -G $OTICA_GROUP $OTICA_USER
fi

log_step "6. Criando diretórios..."
mkdir -p $OTICA_DIR/{backend,frontend,logs,staticfiles,media,backups}
chown -R $OTICA_USER:$OTICA_GROUP $OTICA_DIR
chmod -R 755 $OTICA_DIR
chmod -R 775 $OTICA_DIR/{logs,media,backups}

log_step "7. Configurando ambiente virtual Python..."
cd $OTICA_DIR
sudo -u $OTICA_USER python3 -m venv venv
sudo -u $OTICA_USER $OTICA_DIR/venv/bin/pip install --upgrade pip

log_step "8. Configurando arquivo .env..."
cat > $OTICA_DIR/.env << EOF
# Configurações de Ambiente - PRODUÇÃO
SECRET_KEY=$(openssl rand -base64 64)
DEBUG=False
ALLOWED_HOSTS=$DOMAIN,www.$DOMAIN,$VPS_IP,localhost,127.0.0.1

# Database PostgreSQL
DB_NAME=otica_db
DB_USER=otica_user
DB_PASSWORD=otica_secure_2024
DB_HOST=localhost
DB_PORT=5432

# CORS
CORS_ALLOWED_ORIGINS=https://$DOMAIN,https://www.$DOMAIN

# CSRF
CSRF_TRUSTED_ORIGINS=https://$DOMAIN,https://www.$DOMAIN

# Static e Media
STATIC_ROOT=$OTICA_DIR/staticfiles
MEDIA_ROOT=$OTICA_DIR/media

# Logs
LOG_DIR=$OTICA_DIR/logs
EOF

chown $OTICA_USER:$OTICA_GROUP $OTICA_DIR/.env
chmod 600 $OTICA_DIR/.env

log_step "9. Configurando Nginx..."
cat > /etc/nginx/sites-available/otica << EOF
# Configuração do Nginx para Sistema de Ótica
server {
    listen 80;
    server_name $DOMAIN www.$DOMAIN $VPS_IP;
    
    # Redirecionar para HTTPS
    return 301 https://\$server_name\$request_uri;
}

server {
    listen 443 ssl http2;
    server_name $DOMAIN www.$DOMAIN $VPS_IP;
    
    # SSL Configuration (será configurado pelo Certbot)
    ssl_certificate /etc/letsencrypt/live/$DOMAIN/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;
    
    # SSL Security
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;
    
    # Security Headers
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    
    # Client Max Body Size
    client_max_body_size 10M;
    
    # Gzip Compression
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_proxied any;
    gzip_comp_level 6;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/json
        application/javascript
        application/xml+rss
        application/atom+xml
        image/svg+xml;
    
    # Logs
    access_log /var/log/nginx/otica_access.log;
    error_log /var/log/nginx/otica_error.log;
    
    # Frontend React App
    location / {
        alias $OTICA_DIR/frontend/build/;
        try_files \$uri \$uri/ /index.html;
        
        # Cache para arquivos estáticos
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }
    }
    
    # Backend Django API
    location /api/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_redirect off;
        
        # Timeouts
        proxy_connect_timeout 30s;
        proxy_send_timeout 30s;
        proxy_read_timeout 30s;
    }
    
    # Django Admin
    location /admin/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_redirect off;
    }
    
    # Arquivos estáticos do Django
    location /static/ {
        alias $OTICA_DIR/staticfiles/;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
    
    # Arquivos de mídia
    location /media/ {
        alias $OTICA_DIR/media/;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
    
    # Health Check
    location /health {
        access_log off;
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }
    
    # Deny access to hidden files
    location ~ /\. {
        deny all;
        access_log off;
        log_not_found off;
    }
}
EOF

# Ativar site
ln -sf /etc/nginx/sites-available/otica /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl restart nginx
systemctl enable nginx

log_step "10. Configurando Systemd Service..."
cat > /etc/systemd/system/otica.service << EOF
[Unit]
Description=Sistema de Gerenciamento de Ótica
After=network.target postgresql.service
Wants=postgresql.service

[Service]
Type=notify
User=$OTICA_USER
Group=$OTICA_GROUP
WorkingDirectory=$OTICA_DIR/backend
Environment=PATH=$OTICA_DIR/venv/bin
ExecStart=$OTICA_DIR/venv/bin/gunicorn --config gunicorn.conf.py otica_backend.wsgi:application
ExecReload=/bin/kill -s HUP \$MAINPID
KillMode=mixed
TimeoutStopSec=5
PrivateTmp=true
Restart=always
RestartSec=10
NoNewPrivileges=true
PrivateDevices=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=$OTICA_DIR/media $OTICA_DIR/logs $OTICA_DIR/staticfiles
LimitNOFILE=65536
LimitNPROC=4096

[Install]
WantedBy=multi-user.target
EOF

log_step "11. Configurando Gunicorn..."
cat > $OTICA_DIR/backend/gunicorn.conf.py << EOF
# Configuração do Gunicorn para Produção
import multiprocessing
import os

# Configurações do servidor
bind = "127.0.0.1:8000"
workers = 2
worker_class = "sync"
worker_connections = 1000
max_requests = 1000
max_requests_jitter = 50

# Timeouts
timeout = 30
keepalive = 2
graceful_timeout = 30

# Logs
accesslog = "$OTICA_DIR/logs/gunicorn_access.log"
errorlog = "$OTICA_DIR/logs/gunicorn_error.log"
loglevel = "info"
access_log_format = '%(h)s %(l)s %(u)s %(t)s "%(r)s" %(s)s %(b)s "%(f)s" "%(a)s" %(D)s'

# Processo
daemon = False
pidfile = "$OTICA_DIR/gunicorn.pid"
user = "$OTICA_USER"
group = "$OTICA_GROUP"

# Preload da aplicação
preload_app = True

# Configurações de segurança
limit_request_line = 4094
limit_request_fields = 100
limit_request_field_size = 8190

# Configurações de performance
worker_tmp_dir = "/dev/shm"
forwarded_allow_ips = "127.0.0.1,::1"
secure_scheme_headers = {
    'X-FORWARDED-PROTOCOL': 'ssl',
    'X-FORWARDED-PROTO': 'https',
    'X-FORWARDED-SSL': 'on'
}
EOF

log_step "12. Configurando backup automático..."
cat > /etc/cron.daily/otica-backup << EOF
#!/bin/bash
# Backup automático do sistema de ótica

BACKUP_DIR="$OTICA_DIR/backups"
DATE=\$(date +%Y%m%d_%H%M%S)

# Criar diretório de backup se não existir
mkdir -p \$BACKUP_DIR

# Backup do banco de dados
sudo -u postgres pg_dump otica_db > \$BACKUP_DIR/otica_db_\$DATE.sql

# Backup dos arquivos de mídia
tar -czf \$BACKUP_DIR/media_\$DATE.tar.gz -C $OTICA_DIR media/

# Backup dos logs
tar -czf \$BACKUP_DIR/logs_\$DATE.tar.gz -C $OTICA_DIR logs/

# Manter apenas os últimos 7 backups
find \$BACKUP_DIR -name "*.sql" -mtime +7 -delete
find \$BACKUP_DIR -name "*.tar.gz" -mtime +7 -delete

echo "Backup realizado em \$DATE" >> \$BACKUP_DIR/backup.log
EOF

chmod +x /etc/cron.daily/otica-backup

log_step "13. Configurando logrotate..."
cat > /etc/logrotate.d/otica << EOF
$OTICA_DIR/logs/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 644 $OTICA_USER $OTICA_GROUP
    postrotate
        systemctl reload otica.service
    endscript
}
EOF

log_step "14. Configurando fail2ban..."
systemctl enable fail2ban
systemctl start fail2ban

log_step "15. Configurando SSL com Certbot..."
certbot --nginx -d $DOMAIN -d www.$DOMAIN --non-interactive --agree-tos --email admin@$DOMAIN

log_step "16. Reiniciando serviços..."
systemctl daemon-reload
systemctl enable otica.service
systemctl restart otica.service
systemctl restart nginx

log_step "17. Verificando status dos serviços..."
systemctl status otica.service --no-pager
systemctl status nginx --no-pager
systemctl status postgresql --no-pager

log_info ""
log_info "🎉 DEPLOY CONCLUÍDO COM SUCESSO!"
log_info ""
log_info "📋 Informações importantes:"
log_info "   🌐 URL: https://$DOMAIN"
log_info "   🔧 Admin: https://$DOMAIN/admin/"
log_info "   📊 API: https://$DOMAIN/api/"
log_info "   🗄️  Banco: otica_db (usuário: otica_user)"
log_info "   🔑 Senha DB: otica_secure_2024"
log_info ""
log_info "📁 Diretórios:"
log_info "   Backend: $OTICA_DIR/backend"
log_info "   Frontend: $OTICA_DIR/frontend"
log_info "   Logs: $OTICA_DIR/logs"
log_info "   Backups: $OTICA_DIR/backups"
log_info ""
log_info "🚀 Próximos passos:"
log_info "   1. Fazer upload do código backend"
log_info "   2. Fazer upload do build do frontend"
log_info "   3. Executar migrações"
log_info "   4. Criar superusuário"
log_info ""
log_info "✅ Sistema pronto para receber o código!"
