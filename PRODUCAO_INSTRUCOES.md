# ðŸš€ InstruÃ§Ãµes para ProduÃ§Ã£o - Sistema de Ã“tica

## ðŸ“‹ PrÃ©-requisitos
- Servidor Ubuntu 20.04+ ou Debian 11+
- Acesso root ou sudo
- DomÃ­nio configurado (oticahospitaldosoculos.com.br)
- IP pÃºblico configurado (147.93.33.122)

## ðŸ”§ InstalaÃ§Ã£o

### 1. Preparar o servidor
`ash
# Executar como root
sudo ./deploy_production.sh
`

### 2. Configurar variÃ¡veis de ambiente
`ash
# Editar o arquivo de configuraÃ§Ã£o
sudo nano /opt/otica/.env

# Configurar as seguintes variÃ¡veis:
SECRET_KEY=sua-chave-secreta-super-segura
DEBUG=False
DB_PASSWORD=sua-senha-segura
`

### 3. Executar migraÃ§Ãµes
`ash
sudo -u otica bash
cd /opt/otica
source venv/bin/activate
python manage.py migrate
python manage.py createsuperuser
`

### 4. Configurar SSL
`ash
sudo certbot --nginx -d oticahospitaldosoculos.com.br -d www.oticahospitaldosoculos.com.br
`

### 5. Build do frontend
`ash
# No seu ambiente de desenvolvimento
npm run build:prod

# Copiar para o servidor
scp -r build/ user@server:/opt/otica/frontend/
`

## ðŸ“ Estrutura de DiretÃ³rios
`
/opt/otica/
â”œâ”€â”€ venv/                 # Ambiente virtual Python
â”œâ”€â”€ backend/              # CÃ³digo Django
â”œâ”€â”€ frontend/build/       # Build do React
â”œâ”€â”€ staticfiles/          # Arquivos estÃ¡ticos Django
â”œâ”€â”€ media/                # Arquivos de mÃ­dia
â”œâ”€â”€ logs/                 # Logs da aplicaÃ§Ã£o
â”œâ”€â”€ backups/              # Backups automÃ¡ticos
â””â”€â”€ .env                  # VariÃ¡veis de ambiente
`

## ðŸ” Monitoramento
- Logs: /opt/otica/logs/
- Status dos serviÃ§os: systemctl status otica.service
- Logs do Nginx: /var/log/nginx/

## ðŸš¨ SeguranÃ§a
- Firewall configurado (UFW)
- SSL/TLS habilitado
- UsuÃ¡rio dedicado (otica)
- PermissÃµes restritas
- Headers de seguranÃ§a

## ðŸ“Š Backup
- Backup automÃ¡tico diÃ¡rio
- Banco de dados + arquivos de mÃ­dia
- RetenÃ§Ã£o de 7 dias
- LocalizaÃ§Ã£o: /opt/otica/backups/

## ðŸ†˜ Troubleshooting
- Verificar logs: 	ail -f /opt/otica/logs/django.log
- Reiniciar serviÃ§o: sudo systemctl restart otica.service
- Verificar Nginx: sudo nginx -t && sudo systemctl restart nginx
- Verificar PostgreSQL: sudo systemctl status postgresql

## ðŸ“ž Suporte
Em caso de problemas, verifique:
1. Logs da aplicaÃ§Ã£o
2. Status dos serviÃ§os
3. ConfiguraÃ§Ãµes de firewall
4. Certificado SSL
5. PermissÃµes de arquivos
