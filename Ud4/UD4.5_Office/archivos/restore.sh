#!/usr/bin/env bash
# ==========================================================
#  UD4 · Restauración de la copia de seguridad (Linux / macOS / WSL / Git Bash)
#  Uso:  ./restore.sh FECHA        ej.: ./restore.sh 20261214_1849
#  Ejecutar en la carpeta donde están compose.yaml, .env y backups/
# ==========================================================
set -euo pipefail
cd "$(dirname "$0")"

# Git Bash: no convertir rutas como /backup en rutas de Windows
export MSYS_NO_PATHCONV=1
CARPETA="$(pwd -W 2>/dev/null || pwd)"

FECHA="${1:-}"
SQL="backups/nc_db_${FECHA}.sql"
TGZ="backups/nc_files_${FECHA}.tar.gz"
if [ -z "$FECHA" ] || [ ! -f "$SQL" ] || [ ! -f "$TGZ" ]; then
  echo "Uso: ./restore.sh FECHA   (FECHA = la parte AAAAMMDD_HHMM del nombre)"
  echo "Copias disponibles en backups/:"
  ls -1 backups/
  exit 1
fi

echo "[1/4] Modo mantenimiento y parada de Nextcloud"
docker compose exec -T -u www-data app php occ maintenance:mode --on
docker compose stop app

echo "[2/4] Restaurando archivos desde $TGZ"
docker run --rm \
  -v ud4nube_nextcloud:/datos \
  -v "$CARPETA/backups:/backup:ro" \
  alpine sh -c "find /datos -mindepth 1 -delete && tar xzf /backup/nc_files_${FECHA}.tar.gz -C /datos"

echo "[3/4] Restaurando base de datos desde $SQL"
docker compose exec -T db sh -c \
  'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE" < /backups/nc_db_'"$FECHA"'.sql'

echo "[4/4] Arrancando Nextcloud"
docker compose restart redis
docker compose start app
sleep 10
docker compose exec -T -u www-data app php occ maintenance:mode --off
docker compose exec -T -u www-data app php occ maintenance:data-fingerprint
docker compose exec -T -u www-data app php occ files:scan --all

echo "Restauración terminada. Entra en Nextcloud y comprueba tus archivos."
