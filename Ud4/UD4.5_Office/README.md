# UD4.5 Sesión 3. Ofimática en la nube, copia de seguridad y restauración

Entorno: el Nextcloud de las sesiones 1 y 2 (proyecto Docker `ud4nube`) con Collabora Online (perfil `office`). Usuarios: `ven_ana` y `ven_luis`, del grupo Ventas. Scripts: `backup.sh` y `restore.sh`, sacados de Recursos.

## Estructura de la entrega

```
Ud4/UD4.5_Office/
├── README.md
├── img/
└── archivos/
    ├── Acta.pdf
    ├── Prevision.ods
    ├── backup.sh
    ├── restore.sh
    └── evidencias/   (salida real de cada comando de terminal, en .txt)
```

En `evidencias/` guardé la salida real de cada comando, sin retocar. Las copias (`.sql` y `.tar.gz`) y el `.env` no están subidos porque el `.gitignore` del repositorio los excluye.

## Cambios que hubo que hacer en el entorno

El `compose.yaml` de la sesión 1 no estaba preparado para esta sesión y tuve que cambiar varias cosas.

El servicio `collabora` no publicaba ningún puerto. Le añadí `ports: ["9980:9980"]` para que Nextcloud y el navegador puedan llegar a `http://10.248.113.36:9980`.

Para la copia de la base de datos, `backup.sh` lanza `mariadb-dump` dentro del contenedor `db`. Ese comando lee `$MARIADB_USER`, `$MARIADB_PASSWORD` y `$MARIADB_DATABASE` y escribe en `/backups`, pero mi compose solo tenía las variables `MYSQL_*` y no montaba esa carpeta. Añadí las tres `MARIADB_*` y el bind `./backups:/backups`. Los volúmenes `ud4nube_db` y `ud4nube_nextcloud` no cambiaron, así que no se perdió nada.

En Collabora cambié `domain: ${HOST_IP}` por `aliasgroup1: http://${HOST_IP}:8080`, que es como se llama ahora ese parámetro.

Nextcloud crea por defecto `.docx` y `.xlsx`. Como el enunciado pide `Acta.odt` y `Prevision.ods`, cambié el formato con:

```bash
occ config:app:set richdocuments doc_format --value=odf
```

Mi usuario puede usar `docker` sin `sudo`, así que lancé `backup.sh` y `restore.sh` sin él. En las capturas sale el comando tal como lo ejecuté.

Por último, `ven_ana` sigue con la cuota de 10 MB llena y aun así pudo crear archivos. No da error porque lo que se crea dentro de `Ventas/` pertenece a Marta, la dueña de la carpeta, y cuenta en su cuota, no en la de Ana.

## E1. Collabora arrancado y conectado (2,5 pt)

Contexto. Collabora va en otro contenedor, y para él `localhost` es él mismo, no Nextcloud. Por eso se comunican por la IP del equipo (`HOST_IP`), y a Nextcloud entro por `http://10.248.113.36:8080`. Lo primero fue mirar la IP y la lista de dominios de confianza:

```bash
ip -4 addr show | grep inet
occ config:system:get trusted_domains
```

![IP y dominios de confianza](img/e1_ip_trusted.png)

Deducción. El equipo tiene dos redes con salida: `eno1` (172.16.204.39) y la wifi `wlp3s0` (10.248.113.36). Uso la segunda, que es la que tengo en `HOST_IP` dentro del `.env`. `trusted_domains` ya incluye `10.248.113.36` (última línea), así que no tuve que añadirla con `trusted_domains 2 --value=...`. El resto de `inet` (de 172.17 a 172.31, los `br-…` y `docker0`) son redes internas de Docker y no sirven para entrar desde otro equipo.

Contexto. Arranqué el perfil `office` y le pedí a Collabora su discovery:

```bash
docker compose --profile office up -d
docker compose ps
curl http://10.248.113.36:9980/hosting/discovery | head
```

![Collabora arrancado y discovery](img/e1_discovery.png)

Deducción. `ud4nube-collabora-1` está `Up (healthy)` y publica `0.0.0.0:9980->9980/tcp`, cosa que antes no pasaba. El `curl` devuelve un XML que empieza por `<wopi-discovery>`. Es el catálogo donde Collabora indica qué tipos de archivo puede editar (aquí `odt`, con las acciones `edit`, `view`…) y en qué URL abre el editor (`…:9980/browser/…/cool.html`). Si llega esta respuesta, la red entre el anfitrión y Collabora funciona.

Contexto. Después conecté Nextcloud con Collabora:

```bash
occ app:enable richdocuments
occ config:system:set allow_local_remote_servers --value=true --type=boolean
occ config:app:set richdocuments wopi_url --value="http://10.248.113.36:9980"
occ richdocuments:activate-config
```

![Conexión de richdocuments](img/e1_occ_richdocuments.png)

Deducción. `richdocuments 12.0.3 enabled` confirma que la app está activa. `allow_local_remote_servers` hace falta porque Collabora está en una IP privada y Nextcloud no se conecta a servidores locales si no se le permite. `activate-config` hace su propia comprobación y muestra `Fetched /hosting/discovery endpoint`, `Fetched /hosting/capabilities endpoint` y `Detected WOPI server: Collabora Online Development Edition 26.04.6.2`. La URL de callback queda en autodetected, es decir, Collabora vuelve a Nextcloud por la misma dirección que usa el navegador.

![Panel Office en verde](img/e1_panel_office.png)

Deducción. En Administración → Office sale el recuadro verde «El servidor Collabora Online está accesible», con la versión 26.04.6.2, la URL para el navegador (`http://10.248.113.36:9980`) y la URL de Nextcloud que usa Collabora (`http://10.248.113.36:8080`). Debajo hay un aviso amarillo, «No ha configurado la lista de permitidos para las peticiones WOPI». No impide editar, solo recomienda limitar qué IPs pueden hacer peticiones WOPI. Como es un laboratorio, lo dejé sin configurar.

## E2. Edición a la vez: comentario y SUMA (2 pt)

Contexto. Abrí dos ventanas en `http://10.248.113.36:8080`, cada una con su propio contexto de navegador (como una de incógnito): una con `ven_ana` y otra con `ven_luis`. Ana crea en `Ventas/` el documento `Acta.odt` y la hoja `Prevision.ods`, Luis abre el mismo documento y los dos escriben a la vez.

![Los dos editando el acta](img/e2_acta_dos_usuarios.png)

Deducción. Las dos ventanas muestran el mismo texto. Las líneas «Luis: preparar el informe de visitas.» y «Ana: reunion de seguimiento el lunes a las 10:00.» se escribieron a la vez desde cuentas distintas y aparecen en las dos sin recargar. Arriba a la derecha de cada ventana están los círculos `A` y `LG`, que son los usuarios conectados al documento. Como el documento lo mantiene un único proceso de Collabora, no hay conflictos ni copias duplicadas, cosa que sí pasaría si dos personas editasen el mismo `.odt` en local.

![Comentario en el acta](img/e2_comentario.png)

Deducción. Luis seleccionó la primera línea y añadió un comentario. La captura es de la ventana de Ana: el comentario sale en la columna derecha con autor Luis García, fecha `mar, 15 dic 2026, 12:09` y el texto «Pendiente: confirmar con Marta quien prepara el informe.». Ana ve lo que anota Luis en el momento, sin que él le mande nada.

![Hoja con SUMA](img/e2_hoja_suma.png)

Deducción. En la hoja, Ana escribió `1200`, `1850`, `990` y `2300` en `A1:A4`, y Luis puso desde su ventana `=SUMA(A1:A4)` en `A5`. La barra de fórmulas muestra `=SUMA(A1:A4)` y la celda da 6340 (1200 + 1850 + 990 + 2300), así que la fórmula usa los datos que metió el otro usuario. Arriba siguen conectados `LG` y `A`.

## E3. Versión restaurada y PDF (1 pt)

Contexto. En Nextcloud, en Detalles → Versiones del acta, restauré una versión anterior y luego descargué el acta en PDF.

![Versiones del acta](img/e3_versiones.png)

Deducción. A la izquierda está la lista de versiones con el aviso «Versión restaurada». Cada guardado de Collabora, de Ana o de Luis García, generó una versión de unos 12 a 15 KB, y al restaurar una de las primeras la «Versión actual» pasó a ser la de 13 KB. A la derecha, el acta abierta otra vez solo tiene «ACTA DE REUNION DE VENTAS – Version inicial redactada por Ana.» (10 palabras). Las líneas que añadieron después Luis y Ana ya no están. Restaurar no borra nada: las versiones más nuevas siguen en la lista y podría volver a ellas. Antes probé con otras dos que no servían para la captura, una casi igual a la actual y otra más antigua que era el documento vacío. La de 13 KB era la que enseñaba un cambio claro.

![Acta en PDF](img/e3_pdf.png)

Deducción. El PDF lo descargué desde Collabora (Archivo → Descargar → Documento PDF). Tiene una página y contiene la versión restaurada, no la última, porque el PDF recoge el documento tal como estaba al exportarlo. Lo entrego en [archivos/Acta.pdf](archivos/Acta.pdf), junto con [archivos/Prevision.ods](archivos/Prevision.ods).

## E4. Copia de seguridad (2 pt)

Contexto. Con `ven_luis` subí `ANTES.txt` a `Ventas/`. Después, desde la carpeta del proyecto `ud4nube`, lancé el script, que activa el modo mantenimiento, vuelca la BD, copia el volumen y quita el mantenimiento. Antes de ejecutarlo lo leí entero y comprobé que usa el proyecto `ud4nube`, los servicios `app` y `db` y el volumen `ud4nube_nextcloud`, igual que mi compose.

![ANTES.txt antes de la copia](img/e4_antes_txt.png)

Deducción. En `Ventas/` de Luis (avatar `LG` arriba a la derecha) hay 4 archivos: `ANTES.txt`, `Acta.odt`, `Prevision.ods` y `prueba.md`. `ANTES.txt` es el archivo testigo que tiene que sobrevivir a la restauración.

```bash
chmod +x backup.sh
./backup.sh
```

![Salida del backup](img/e4_backup.png)

Deducción. Las cuatro fases terminaron sin error. Con el modo mantenimiento nadie escribe mientras se copia, y así el volcado de la BD y los archivos son del mismo instante. La copia queda con la marca `20261215_1216`: `nc_db_20261215_1216.sql` (2,3 MB) y `nc_files_20261215_1216.tar.gz` (546 MB). Empezó a las 12:16 y acabó a las 12:17.

```bash
ls -lh backups/
grep -c "INSERT INTO" backups/nc_db_*.sql
tar tzf backups/nc_files_*.tar.gz | grep Acta
```

![Comprobación de la copia](img/e4_comprobacion.png)

Deducción. En `backups/` están exactamente esos dos archivos (548 MB en total). `grep` cuenta 47 líneas con `INSERT INTO`. `mariadb-dump` mete muchas filas en cada `INSERT`, así que no hay uno por fila, sino uno o pocos por cada tabla que tiene datos. Con eso se ve que el volcado lleva datos y no solo la estructura. Dentro del `.tar.gz` aparece `./data/dir_marta/files/Ventas/Acta.odt`: el acta está en la carpeta de Marta, que es la dueña, y Ana y Luis la ven porque está compartida. También salen varios `Acta.odt.v…` (las versiones de E3) y restos de la papelera. Comprobé además que `ANTES.txt` está en la copia (`./data/dir_marta/files/Ventas/ANTES.txt`).

## E5. Restauración y RTO (2,5 pt)

Contexto. Provoqué el desastre: con `ven_luis` borré `ANTES.txt`, vacié la papelera y subí `DESPUES.txt`. Antes de restaurar confirmé que la copia de E4 estaba verificada.

![Después del desastre](img/e5_desastre.png)

Deducción. En `Ventas/` ya no está `ANTES.txt` y sí `DESPUES.txt`, y la papelera dice «No hay archivos eliminados» (con el aviso «Todos los archivos han sido eliminados de forma permanente»). Sin papelera ni versiones, desde la web no hay forma de recuperarlo. Solo queda la copia de las 12:16, que no tiene `DESPUES.txt` porque lo subí después.

Contexto. Restauré la copia midiendo el tiempo:

```bash
chmod +x restore.sh
time ./restore.sh 20261215_1216
```

![Salida del restore](img/e5_restore.png)

Deducción. El script pone Nextcloud en mantenimiento y para `app`, borra el volumen y extrae el `.tar.gz`, importa el `.sql` en MariaDB, reinicia `redis`, arranca `app`, quita el mantenimiento y al final ejecuta `maintenance:data-fingerprint` y `files:scan --all`. `time` marca 0 min 34,7 s. El `files:scan` revisó los 5 usuarios (44 carpetas, 315 archivos, 0 errores), y `Updated 108` y `Removed 2` indican que el índice de archivos se ajustó al estado de la copia. El data-fingerprint nuevo avisa a los clientes de sincronización de que los datos han vuelto atrás en el tiempo.

![Resultado de la restauración](img/e5_resultado.png)

Comprobación en la web de Luis: `ANTES.txt` está, como tenía que estar. `DESPUES.txt` no está y la búsqueda da 0 resultados, que es lo correcto.

RTO medido: 48 segundos (unos 0,8 minutos). Lancé `restore.sh` a las 12:19:17 y `ANTES.txt` apareció en la web de Luis a las 12:20:05. De esos 48 s, unos 35 son del script y los otros 13 los tarda el navegador en iniciar sesión y listar `Ventas/`.

Deducción. La restauración funcionó. `ANTES.txt` ha vuelto y `DESPUES.txt` ha desaparecido porque toda la nube (archivos y base de datos) volvió al momento de la copia, y por lo mismo se pierde todo lo creado después de las 12:16. El RTO sale tan bajo porque hay pocos datos (546 MB) y todo es local. Con cientos de GB tardaría mucho más, y este número tampoco incluye el tiempo que tarda alguien en darse cuenta del fallo y decidir restaurar.

## Autoevaluación

1. ¿Por qué Collabora no puede configurarse con `localhost`?

Porque cada contenedor tiene su propia red. Dentro del contenedor de Nextcloud, `localhost` es Nextcloud, y dentro del de Collabora es Collabora. Si `wopi_url` fuese `http://localhost:9980`, Nextcloud buscaría Collabora en su propio contenedor y no lo encontraría, y Collabora tampoco podría volver a Nextcloud para leer y guardar el archivo. Además, el navegador del usuario abre el editor en un iframe en el puerto 9980, y para él `localhost` sería su propio equipo. Hace falta una dirección a la que lleguen todos: la IP del anfitrión (`10.248.113.36`) con los puertos publicados 8080 y 9980.

2. ¿Qué hace Nextcloud y qué hace Collabora cuando editas un documento?

Se comunican con el protocolo WOPI. Nextcloud tiene los archivos y los permisos: al abrir `Acta.odt` comprueba que el usuario puede editarlo y le pasa al navegador un token y la dirección de Collabora. Collabora no guarda nada. Abre el editor en el navegador, pide el archivo a Nextcloud con ese token (`CheckFileInfo` y `GetFile`), lo carga en memoria y sincroniza a todos los usuarios de la sesión. Cuando hay cambios se los devuelve a Nextcloud (`PutFile`), que los guarda y crea una versión. En resumen, Nextcloud pone el almacenamiento y los usuarios y Collabora pone el editor.

3. ¿Por qué no basta con copiar solo los archivos?

Porque la nube son dos partes que van juntas: los archivos del volumen `ud4nube_nextcloud` y la base de datos MariaDB, donde están los usuarios, las comparticiones, los permisos, las versiones, la papelera y el índice de lo que hay en cada carpeta. Solo con los archivos, Nextcloud no sabría de quién es cada cosa ni con quién está compartida. En E4 el acta está en `dir_marta`, y Ana y Luis la ven por una compartición que solo existe en la BD. Solo con la BD habría referencias a archivos que no existen. Además, las dos partes tienen que ser del mismo instante, por eso el script activa el modo mantenimiento mientras copia y `restore.sh` restaura las dos y reindexa.

4. Copia cada noche a las 02:00 y fallo a las 18:00: ¿cuántos datos pierdes? ¿Cómo se llama eso?

Se pierde todo lo hecho entre las 02:00 y las 18:00, 16 horas de trabajo. La pérdida máxima de datos que se acepta es el RPO (Recovery Point Objective). No es lo mismo que el RTO, que es lo que tardas en volver a funcionar (aquí, 48 s). Para bajar el RPO hay que copiar más a menudo, por ejemplo cada hora, o añadir réplica o binlog en la base de datos además de las versiones. Cuanto menor es el RPO, más cuesta.

5. «Un Google Docs pero con los datos en su oficina»: ¿qué le montaría?

Lo que he montado en esta práctica: un servidor en su oficina con Nextcloud para archivos, usuarios, grupos y compartición, y Collabora Online para editar en el navegador y en tiempo real, con comentarios y fórmulas, todo en Docker con Compose. Los datos no salen de su red. Para usarlo de verdad le añadiría HTTPS con certificado detrás de un proxy inverso, contraseñas fuertes con 2FA, copias automáticas programadas con `backup.sh` guardadas fuera del servidor (en un NAS o un disco externo) y pruebas de restauración cada cierto tiempo.
