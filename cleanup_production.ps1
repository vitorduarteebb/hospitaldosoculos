# Script de Limpeza e Otimização para Produção - Sistema de Ótica
# Executar no PowerShell como administrador

Write-Host "🧹 Iniciando limpeza e otimização para produção..." -ForegroundColor Green

# Verificar se está no diretório correto
if (-not (Test-Path "manage.py")) {
    Write-Host "❌ Execute este script no diretório raiz do projeto" -ForegroundColor Red
    exit 1
}

Write-Host "`n[STEP] 1. Limpando arquivos de desenvolvimento..." -ForegroundColor Blue

# Remover arquivos de desenvolvimento
Write-Host "Removendo arquivos de desenvolvimento..." -ForegroundColor Green
if (Test-Path "venv") { Remove-Item -Recurse -Force "venv" }
if (Test-Path "node_modules") { Remove-Item -Recurse -Force "node_modules" }
if (Test-Path "build") { Remove-Item -Recurse -Force "build" }
if (Test-Path "dist") { Remove-Item -Recurse -Force "dist" }
if (Test-Path ".pytest_cache") { Remove-Item -Recurse -Force ".pytest_cache" }
if (Test-Path "__pycache__") { Remove-Item -Recurse -Force "__pycache__" }
if (Test-Path ".coverage") { Remove-Item -Force ".coverage" }
if (Test-Path "htmlcov") { Remove-Item -Recurse -Force "htmlcov" }
if (Test-Path ".tox") { Remove-Item -Recurse -Force ".tox" }
if (Test-Path ".mypy_cache") { Remove-Item -Recurse -Force ".mypy_cache" }
if (Test-Path ".ruff_cache") { Remove-Item -Recurse -Force ".ruff_cache" }

# Remover arquivos temporários
Write-Host "Removendo arquivos temporários..." -ForegroundColor Green
Get-ChildItem -Recurse -Include "*.pyc", "*.pyo", "*.pyd", ".Python", "*.log", "*.tmp", "*.swp", "*.swo", "*~" | Remove-Item -Force

# Remover arquivos de IDE
Write-Host "Removendo arquivos de IDE..." -ForegroundColor Green
if (Test-Path ".vscode") { Remove-Item -Recurse -Force ".vscode" }
if (Test-Path ".idea") { Remove-Item -Recurse -Force ".idea" }
if (Test-Path "*.sublime-*") { Remove-Item -Force "*.sublime-*" }
if (Test-Path ".DS_Store") { Remove-Item -Force ".DS_Store" }
if (Test-Path "Thumbs.db") { Remove-Item -Force "Thumbs.db" }

Write-Host "`n[STEP] 2. Limpando banco de dados SQLite..." -ForegroundColor Blue

# Fazer backup do banco SQLite se existir
if (Test-Path "db.sqlite3") {
    Write-Host "Fazendo backup do banco SQLite..." -ForegroundColor Green
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    Copy-Item "db.sqlite3" "db.sqlite3.backup.$timestamp"
    Write-Host "⚠️  Backup salvo como db.sqlite3.backup.$timestamp" -ForegroundColor Yellow
}

Write-Host "`n[STEP] 3. Otimizando configurações do Django..." -ForegroundColor Blue

# Verificar se as configurações de produção estão corretas
Write-Host "Verificando configurações de produção..." -ForegroundColor Green
if (Test-Path "otica_backend/settings_production.py") {
    Write-Host "✅ Arquivo de configuração de produção encontrado" -ForegroundColor Green
} else {
    Write-Host "❌ Arquivo de configuração de produção não encontrado" -ForegroundColor Red
}

Write-Host "`n[STEP] 4. Otimizando frontend..." -ForegroundColor Blue

# Verificar se o package.json está otimizado
if (Test-Path "package.json") {
    Write-Host "Verificando dependências do frontend..." -ForegroundColor Green
    
    $packageContent = Get-Content "package.json" -Raw
    
    # Verificar se as dependências de desenvolvimento estão separadas
    if ($packageContent -match '"devDependencies"') {
        Write-Host "✅ Dependências de desenvolvimento separadas" -ForegroundColor Green
    } else {
        Write-Host "⚠️  Considere separar dependências de desenvolvimento" -ForegroundColor Yellow
    }
    
    # Verificar se o build está otimizado
    if ($packageContent -match "GENERATE_SOURCEMAP=false") {
        Write-Host "✅ Build otimizado (sem source maps)" -ForegroundColor Green
    } else {
        Write-Host "⚠️  Considere desabilitar source maps em produção" -ForegroundColor Yellow
    }
}

Write-Host "`n[STEP] 5. Verificando arquivos de configuração..." -ForegroundColor Blue

# Verificar arquivos de configuração necessários
$requiredFiles = @(
    "requirements.txt",
    "gunicorn.conf.py",
    "nginx.conf",
    "otica.service",
    "deploy_production.sh"
)

foreach ($file in $requiredFiles) {
    if (Test-Path $file) {
        Write-Host "✅ $file encontrado" -ForegroundColor Green
    } else {
        Write-Host "❌ $file não encontrado" -ForegroundColor Red
    }
}

Write-Host "`n[STEP] 6. Limpando arquivos de teste e demo..." -ForegroundColor Blue

# Remover arquivos de teste desnecessários
Write-Host "Removendo arquivos de teste desnecessários..." -ForegroundColor Green
if (Test-Path "test_local.bat") { Remove-Item -Force "test_local.bat" }
if (Test-Path "setup_demo.py") { Remove-Item -Force "setup_demo.py" }
if (Test-Path "fix_product_codes.py") { Remove-Item -Force "fix_product_codes.py" }
if (Test-Path "fix_deploy.sh") { Remove-Item -Force "fix_deploy.sh" }

# Manter apenas os arquivos essenciais
Write-Host "Arquivos essenciais mantidos:" -ForegroundColor Green
Write-Host "  - manage.py"
Write-Host "  - requirements.txt"
Write-Host "  - package.json"
Write-Host "  - otica_backend/"
Write-Host "  - otica_app/"
Write-Host "  - src/"
Write-Host "  - public/"
Write-Host "  - Arquivos de configuração de produção"

Write-Host "`n[STEP] 7. Otimizando estrutura de diretórios..." -ForegroundColor Blue

# Criar diretório de produção se não existir
if (-not (Test-Path "production")) {
    New-Item -ItemType Directory -Path "production" -Force
}

# Mover arquivos de configuração para o diretório de produção
Write-Host "Organizando arquivos de configuração..." -ForegroundColor Green
if (-not (Test-Path "production/config")) {
    New-Item -ItemType Directory -Path "production/config" -Force
}

# Mover arquivos de configuração
$configFiles = @("gunicorn.conf.py", "nginx.conf", "otica.service", "production.env")
foreach ($file in $configFiles) {
    if (Test-Path $file) {
        Move-Item $file "production/config/" -Force
        Write-Host "✅ $file movido para production/config/" -ForegroundColor Green
    }
}

Write-Host "`n[STEP] 8. Criando arquivo de instruções de produção..." -ForegroundColor Blue

# Criar arquivo de instruções
$instructions = @"
# 🚀 Instruções para Produção - Sistema de Ótica

## 📋 Pré-requisitos
- Servidor Ubuntu 20.04+ ou Debian 11+
- Acesso root ou sudo
- Domínio configurado (oticahospitaldosoculos.com.br)
- IP público configurado (147.93.33.122)

## 🔧 Instalação

### 1. Preparar o servidor
```bash
# Executar como root
sudo ./deploy_production.sh
```

### 2. Configurar variáveis de ambiente
```bash
# Editar o arquivo de configuração
sudo nano /opt/otica/.env

# Configurar as seguintes variáveis:
SECRET_KEY=sua-chave-secreta-super-segura
DEBUG=False
DB_PASSWORD=sua-senha-segura
```

### 3. Executar migrações
```bash
sudo -u otica bash
cd /opt/otica
source venv/bin/activate
python manage.py migrate
python manage.py createsuperuser
```

### 4. Configurar SSL
```bash
sudo certbot --nginx -d oticahospitaldosoculos.com.br -d www.oticahospitaldosoculos.com.br
```

### 5. Build do frontend
```bash
# No seu ambiente de desenvolvimento
npm run build:prod

# Copiar para o servidor
scp -r build/ user@server:/opt/otica/frontend/
```

## 📁 Estrutura de Diretórios
```
/opt/otica/
├── venv/                 # Ambiente virtual Python
├── backend/              # Código Django
├── frontend/build/       # Build do React
├── staticfiles/          # Arquivos estáticos Django
├── media/                # Arquivos de mídia
├── logs/                 # Logs da aplicação
├── backups/              # Backups automáticos
└── .env                  # Variáveis de ambiente
```

## 🔍 Monitoramento
- Logs: `/opt/otica/logs/`
- Status dos serviços: `systemctl status otica.service`
- Logs do Nginx: `/var/log/nginx/`

## 🚨 Segurança
- Firewall configurado (UFW)
- SSL/TLS habilitado
- Usuário dedicado (otica)
- Permissões restritas
- Headers de segurança

## 📊 Backup
- Backup automático diário
- Banco de dados + arquivos de mídia
- Retenção de 7 dias
- Localização: `/opt/otica/backups/`

## 🆘 Troubleshooting
- Verificar logs: `tail -f /opt/otica/logs/django.log`
- Reiniciar serviço: `sudo systemctl restart otica.service`
- Verificar Nginx: `sudo nginx -t && sudo systemctl restart nginx`
- Verificar PostgreSQL: `sudo systemctl status postgresql`

## 📞 Suporte
Em caso de problemas, verifique:
1. Logs da aplicação
2. Status dos serviços
3. Configurações de firewall
4. Certificado SSL
5. Permissões de arquivos
"@

Set-Content -Path "PRODUCAO_INSTRUCOES.md" -Value $instructions -Encoding UTF8
Write-Host "✅ Arquivo de instruções criado: PRODUCAO_INSTRUCOES.md" -ForegroundColor Green

Write-Host "`n[STEP] 9. Verificação final..." -ForegroundColor Blue

# Verificar tamanho do projeto
$projectSize = (Get-ChildItem -Recurse | Measure-Object -Property Length -Sum).Sum
$projectSizeMB = [math]::Round($projectSize / 1MB, 2)
Write-Host "Tamanho total do projeto: $projectSizeMB MB" -ForegroundColor Green

# Verificar arquivos restantes
$fileCount = (Get-ChildItem -Recurse -File).Count
Write-Host "Total de arquivos: $fileCount" -ForegroundColor Green

# Verificar se há arquivos grandes
Write-Host "Verificando arquivos grandes..." -ForegroundColor Green
Get-ChildItem -Recurse -File | Where-Object { $_.Length -gt 10MB } | Select-Object -First 5 | ForEach-Object {
    $sizeMB = [math]::Round($_.Length / 1MB, 2)
    Write-Host "⚠️  Arquivo grande encontrado: $($_.Name) ($sizeMB MB)" -ForegroundColor Yellow
}

Write-Host "`n[STEP] 10. Limpeza concluída! 🎉" -ForegroundColor Blue

Write-Host "✅ Sistema otimizado para produção" -ForegroundColor Green
Write-Host "📁 Arquivos de configuração organizados em production/config/" -ForegroundColor Green
Write-Host "📖 Instruções detalhadas em PRODUCAO_INSTRUCOES.md" -ForegroundColor Green
Write-Host ""
Write-Host "🚀 Próximos passos:" -ForegroundColor Green
Write-Host "1. Revise as configurações em production/config/" -ForegroundColor White
Write-Host "2. Execute o deploy: sudo ./deploy_production.sh" -ForegroundColor White
Write-Host "3. Configure as variáveis de ambiente" -ForegroundColor White
Write-Host "4. Execute as migrações" -ForegroundColor White
Write-Host "5. Configure SSL" -ForegroundColor White
Write-Host "6. Faça o build e deploy do frontend" -ForegroundColor White
Write-Host ""
Write-Host "🎯 Sistema pronto para produção!" -ForegroundColor Green
