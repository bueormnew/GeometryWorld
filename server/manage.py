#!/usr/bin/env python
"""
Django's command-line utility for administrative tasks and server management.
"""
import os
import sys
from pathlib import Path


def main():
    """Run administrative tasks."""
    # Asegurar que el directorio server está en sys.path
    server_dir = Path(__file__).resolve().parent
    project_root = server_dir.parent
    if str(project_root) not in sys.path:
        sys.path.insert(0, str(project_root))

    # Cargar variables de entorno desde server/.env
    try:
        from dotenv import load_dotenv
        env_file = server_dir / '.env'
        if env_file.exists():
            load_dotenv(dotenv_path=env_file)
    except ImportError:
        pass

    # Inicializar PyMySQL para Django si mysqlclient no está presente
    try:
        import pymysql
        pymysql.install_as_MySQLdb()
    except ImportError:
        pass

    os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'server.django_api.settings')
    try:
        from django.core.management import execute_from_command_line
    except ImportError as exc:
        raise ImportError(
            "Couldn't import Django. Are you sure it's installed and "
            "available on your PYTHONPATH environment variable? Did you "
            "forget to activate a virtual environment?"
        ) from exc
    execute_from_command_line(sys.argv)


if __name__ == '__main__':
    main()
