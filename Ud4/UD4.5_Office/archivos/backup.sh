#!/usr/bin/env bash
# ==========================================================
#  UD4 · Extra · Copia de seguridad de la nube (Linux / macOS / WSL)
#  Uso:  chmod +x backup.sh && ./backup.sh
#  Ejecutar en la carpeta donde están compose.yaml y .env
# ==========================================================
set -euo pipefail
cd "$(dirname "$0")"

FECHA=$(date +%Y%m%d_%H%M)
mkdir -p backups

mantenimiento() { docker compose exec -T -u www-data app php occ maintenance:mode "$1"; }

echo "[1/4] Activando modo mantenimiento (nadie escribe mientras copiamos)"
mantenimiento --on
# Si algo falla, el trap desactiva el mantenimiento igualmente
trap 'echo "!! Error: desactivando mantenimiento"; mantenimiento --off' ERR

echo "[2/4] Volcado lógico de la base de datos -> backups/nc_db_${FECHA}.sql"
docker compose exec -T db sh -c \
  'mariadb-dump --single-transaction -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE" > /backups/nc_db_'"$FECHA"'.sql'

echo "[3/4] Copia física del volumen ud4nube_nextcloud -> backups/nc_files_${FECHA}.tar.gz"
docker run --rm \
  -v ud4nube_nextcloud:/origen:ro \
  -v "$PWD/backups:/destino" \
  alpine tar czf "/destino/nc_files_${FECHA}.tar.gz" -C /origen .

echo "[4/4] Desactivando modo mantenimiento"
trap - ERR
mantenimiento --off

echo "Copia terminada:"
ls -lh backups/*"${FECHA}"*
