module.exports = {
  apps: [
    {
      name: 'otica-backend',
      script: 'manage.py',
      cwd: '/opt/otica',
      interpreter: '/opt/otica/venv/bin/python',
      args: 'runserver 0.0.0.0:8000',
      instances: 1,
      autorestart: true,
      watch: false,
      max_memory_restart: '1G',
      env: {
        NODE_ENV: 'production',
        DJANGO_SETTINGS_MODULE: 'otica_backend.settings_production',
        PORT: 8000
      },
      env_production: {
        NODE_ENV: 'production',
        DJANGO_SETTINGS_MODULE: 'otica_backend.settings_production',
        PORT: 8000
      },
      error_file: '/opt/otica/logs/pm2_error.log',
      out_file: '/opt/otica/logs/pm2_out.log',
      log_file: '/opt/otica/logs/pm2_combined.log',
      time: true,
      log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
      merge_logs: true,
      max_restarts: 10,
      min_uptime: '10s',
      restart_delay: 4000,
      kill_timeout: 5000,
      wait_ready: true,
      listen_timeout: 8000,
      kill_retry_time: 100
    }
  ],

  deploy: {
    production: {
      user: 'otica',
      host: '147.93.33.122',
      ref: 'origin/main',
      repo: 'git@github.com:seu-usuario/otica2.git',
      path: '/opt/otica',
      'pre-deploy-local': '',
      'post-deploy': 'source venv/bin/activate && pip install -r requirements.txt && python manage.py migrate && python manage.py collectstatic --noinput && pm2 reload ecosystem.config.js --env production',
      'pre-setup': ''
    }
  }
};
