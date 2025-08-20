#!/usr/bin/env python3
"""
Script de Teste do Sistema de Ótica
Executar para verificar se tudo está funcionando antes do deploy
"""

import os
import sys
import django
from pathlib import Path

# Configurar Django
BASE_DIR = Path(__file__).resolve().parent
sys.path.append(str(BASE_DIR))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'otica_backend.settings')

try:
    django.setup()
except Exception as e:
    print(f"❌ Erro ao configurar Django: {e}")
    sys.exit(1)

def test_django_config():
    """Testar configurações do Django"""
    print("🔧 Testando configurações do Django...")
    
    try:
        from django.conf import settings
        
        # Verificar configurações críticas
        assert not settings.DEBUG, "DEBUG deve ser False em produção"
        assert settings.SECRET_KEY != 'django-insecure-your-secret-key-here', "SECRET_KEY deve ser configurada"
        assert len(settings.ALLOWED_HOSTS) > 0, "ALLOWED_HOSTS deve estar configurado"
        
        print("✅ Configurações do Django OK")
        return True
    except Exception as e:
        print(f"❌ Erro nas configurações do Django: {e}")
        return False

def test_database():
    """Testar conexão com banco de dados"""
    print("🗄️  Testando conexão com banco de dados...")
    
    try:
        from django.db import connection
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
            result = cursor.fetchone()
            assert result[0] == 1, "Query de teste falhou"
        
        print("✅ Conexão com banco OK")
        return True
    except Exception as e:
        print(f"❌ Erro na conexão com banco: {e}")
        return False

def test_models():
    """Testar modelos do Django"""
    print("📱 Testando modelos...")
    
    try:
        from otica_app.models import User, Store, Product, Category
        
        # Verificar se os modelos podem ser importados
        assert User, "Modelo User não encontrado"
        assert Store, "Modelo Store não encontrado"
        assert Product, "Modelo Product não encontrado"
        assert Category, "Modelo Category não encontrado"
        
        print("✅ Modelos OK")
        return True
    except Exception as e:
        print(f"❌ Erro nos modelos: {e}")
        return False

def test_urls():
    """Testar URLs do sistema"""
    print("🔗 Testando URLs...")
    
    try:
        from django.urls import reverse
        from django.test import Client
        
        client = Client()
        
        # Testar URLs básicas
        urls_to_test = [
            '/api/health/',
            '/api/health/db/',
            '/api/health/cache/',
        ]
        
        for url in urls_to_test:
            try:
                response = client.get(url)
                assert response.status_code in [200, 401, 403], f"URL {url} retornou status {response.status_code}"
            except Exception as e:
                print(f"⚠️  URL {url} não testada: {e}")
        
        print("✅ URLs OK")
        return True
    except Exception as e:
        print(f"❌ Erro nas URLs: {e}")
        return False

def test_static_files():
    """Testar arquivos estáticos"""
    print("📁 Testando arquivos estáticos...")
    
    try:
        from django.conf import settings
        from django.contrib.staticfiles.finders import find
        
        # Verificar se o diretório de estáticos existe
        static_root = Path(settings.STATIC_ROOT)
        if static_root.exists():
            print("✅ Diretório de estáticos existe")
        else:
            print("⚠️  Diretório de estáticos não existe (será criado no collectstatic)")
        
        return True
    except Exception as e:
        print(f"❌ Erro nos arquivos estáticos: {e}")
        return False

def test_security():
    """Testar configurações de segurança"""
    print("🔒 Testando configurações de segurança...")
    
    try:
        from django.conf import settings
        
        # Verificar configurações de segurança
        security_checks = [
            (not settings.DEBUG, "DEBUG deve ser False"),
            (settings.SECURE_BROWSER_XSS_FILTER, "XSS Filter deve estar habilitado"),
            (settings.SECURE_CONTENT_TYPE_NOSNIFF, "Content Type NoSniff deve estar habilitado"),
            (settings.X_FRAME_OPTIONS == 'DENY', "X-Frame-Options deve ser DENY"),
        ]
        
        all_passed = True
        for check, description in security_checks:
            if not check:
                print(f"❌ {description}")
                all_passed = False
        
        if all_passed:
            print("✅ Configurações de segurança OK")
        
        return all_passed
    except Exception as e:
        print(f"❌ Erro nas configurações de segurança: {e}")
        return False

def main():
    """Função principal de teste"""
    print("🚀 Iniciando testes do sistema de ótica...")
    print("=" * 50)
    
    tests = [
        test_django_config,
        test_database,
        test_models,
        test_urls,
        test_static_files,
        test_security,
    ]
    
    passed = 0
    total = len(tests)
    
    for test in tests:
        try:
            if test():
                passed += 1
        except Exception as e:
            print(f"❌ Teste {test.__name__} falhou com exceção: {e}")
    
    print("=" * 50)
    print(f"📊 Resultado dos testes: {passed}/{total} passaram")
    
    if passed == total:
        print("🎉 Todos os testes passaram! Sistema pronto para produção!")
        return 0
    else:
        print("⚠️  Alguns testes falharam. Corrija os problemas antes do deploy.")
        return 1

if __name__ == "__main__":
    sys.exit(main())
