# UD4.3 · Sesión 1 · Nube privada con Nextcloud en Docker

Entorno: Docker + Compose en Fedora Linux. Servicios: `app` (Nextcloud), `db` (MariaDB 11), `redis`.

## E1 · `docker compose ps`

Evidencia: [`archivos/evidencias/e1_compose_ps.txt`](archivos/evidencias/e1_compose_ps.txt)

![docker compose ps](img/e1_compose_ps.png)

Contexto: ejecuté `docker compose ps` tras `docker compose up -d`.

Deducción: `db` aparece `healthy`, así que el healthcheck confirma que MariaDB ya acepta conexiones y por eso `app` (que depende de `db: service_healthy`) pudo arrancar. Solo `app` publica un puerto al host (`0.0.0.0:8080->80/tcp`). `db` (3306) y `redis` (6379) solo están expuestos dentro de la red de Docker, por lo que no son accesibles desde fuera.

## E2 · Nextcloud funcionando y `occ status`

Evidencia: [`archivos/evidencias/e2_occ_status.txt`](archivos/evidencias/e2_occ_status.txt).

![Nextcloud en el navegador](img/e2a_nextcloud_archivos.jpg)
![occ status](img/e2b_occ_status.png)

Contexto: ejecuté `docker compose exec -u www-data app php occ status` y `occ user:list`, y abrí `http://localhost:8080`.

Deducción: `installed: true`, versión 35.0.3 y `maintenance: false` indican que la instalación automática terminó y que la app está operativa. `user:list` muestra solo `admin`, el usuario definido en `.env`. Se usa `-u www-data` porque los archivos de Nextcloud pertenecen a ese usuario; como root, `occ` se niega a funcionar. La respuesta `302 Found` de `curl -I` es la redirección normal hacia la página de login.

## E3 · El PDF en `data/` y en `oc_filecache`

Evidencia: [`archivos/evidencias/e3_pdf_volumen_bd.txt`](archivos/evidencias/e3_pdf_volumen_bd.txt)

![PDF en volumen y BD](img/e3_pdf_volumen_bd.png)

Contexto: subí `informe.pdf` y comprobé dónde queda guardado, primero con `ls -l /var/www/html/data/admin/files/` y después con una consulta SQL a `oc_filecache`.

Deducción: el contenido del archivo está en el volumen `nextcloud` (`data/admin/files/informe.pdf`, 193 bytes, propietario `www-data`). Sus metadatos (`fileid` 76, ruta `files/informe.pdf`, tamaño 193) están en la base de datos MariaDB. Son dos almacenes distintos: el volumen guarda el archivo y la BD guarda los datos sobre el archivo.

## E4 · `down` + `up` y `down -v`

Evidencia: [`archivos/evidencias/e4_down_up.txt`](archivos/evidencias/e4_down_up.txt)

![down y up](img/e4_down_up.png)

Contexto: ejecuté `docker compose down` y luego `docker compose up -d`, y volví a listar el directorio de datos.

Deducción: `informe.pdf` sigue ahí. `down` elimina contenedores y red, pero no los volúmenes `db` y `nextcloud`, donde viven los datos.

Pregunta sobre `docker compose down -v` (no ejecutado): la opción `-v` también borra los volúmenes con nombre. Se perderían los archivos y la base de datos, es decir, toda la instalación, y habría que empezar desde cero.

## Autoevaluación

1. **¿Pierdo los archivos si borro el contenedor `app`?** No. Los archivos están en el volumen `nextcloud`, que es independiente del ciclo de vida del contenedor.
2. **¿Cómo encuentra Nextcloud a la base de datos?** Por el nombre del servicio: `MYSQL_HOST: db`. Docker resuelve ese nombre dentro de la red del proyecto.
3. **¿Qué servicios no publican ningún puerto?** `db` y `redis`. Es mejor para la seguridad porque quedan inaccesibles desde fuera del host: solo `app` puede hablar con ellos.
