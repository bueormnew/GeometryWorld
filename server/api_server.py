#!/usr/bin/env python3
"""
API Server ejecutable para Geometry World (Godot 4) usando Django.
Carga credenciales exclusivamente de variables de entorno (.env) para máxima seguridad.
"""
import os
import sys
import argparse
from pathlib import Path

# Configurar rutas del proyecto
SERVER_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SERVER_DIR.parent
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

# Cargar variables de entorno seguras desde .env
try:
    from dotenv import load_dotenv
    env_file = SERVER_DIR / '.env'
    if env_file.exists():
        load_dotenv(dotenv_path=env_file)
except ImportError:
    pass

# Habilitar PyMySQL para Django si es necesario
try:
    import pymysql
    pymysql.install_as_MySQLdb()
except ImportError:
    pass

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'server.django_api.settings')


def run():
    parser = argparse.ArgumentParser(description="Geometry World Secure Django API Server")
    parser.add_argument("--port", type=int, default=int(os.environ.get("API_PORT", 8000)), help="Puerto HTTP")
    parser.add_argument("--host", type=str, default="0.0.0.0", help="Host de escucha")
    args = parser.parse_args()

    import django
    django.setup()

    from django.core.management import call_command
    addrport = f"{args.host}:{args.port}"
    print(f"Geometry World Django API Server iniciando en http://{addrport} ...")
    try:
        call_command('runserver', addrport, use_reloader=False)
    except KeyboardInterrupt:
        print("\nServidor detenido.")


if __name__ == '__main__':
    run()
