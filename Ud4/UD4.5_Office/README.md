# UD4.5 · Sesión 3 · Ofimática en la nube, copia de seguridad y restauración

**Entorno:** Nextcloud de las sesiones 1–2 (proyecto Docker `ud4nube`) + Collabora Online (perfil `office`) · **Usuarios:** `ven_ana` y `ven_luis` (grupo Ventas) · **Scripts:** `backup.sh` y `restore.sh` de *Recursos*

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
    └── evidencias/      (salida real de cada comando de terminal, en .txt)
```

Las copias de seguridad (`.sql`, `.tar.gz`) y el `.env` **no** se suben: el `.gitignore` del repositorio los excluye. Las capturas de terminal son la salida real de cada comando, guardada en `archivos/evidencias/*.txt`, y no están retocadas.

## Cambios que hubo que hacer en el entorno

El `compose.yaml` de la sesión 1 no estaba preparado para esta sesión. Se ajustó así:

- **Puerto de Collabora:** el servicio `collabora` no publicaba nada. Se añadió `ports: ["9980:9980"]` para que Nextcloud y el navegador lleguen a `http://IP:9980`.
- **Copia de la base de datos:** `backup.sh` ejecuta `mariadb-dump` **dentro** del contenedor `db`, que lee `$MARIADB_USER`, `$MARIADB_PASSWORD` y `$MARIADB_DATABASE` y escribe en `/backups`. Nuestro compose solo definía las variables `MYSQL_*` y no montaba esa carpeta. Se añadieron las tres variables `MARIADB_*` y el bind `./backups:/backups`. Los volúmenes `ud4nube_db` y `ud4nube_nextcloud` no cambiaron, así que no se perdió ningún dato.
- **Autorización de Collabora:** se sustituyó `domain: ${HOST_IP}` por `aliasgroup1: http://${HOST_IP}:8080` (nombre actual del parámetro).
- **Formato de los documentos:** por defecto Nextcloud crea `.docx`/`.xlsx`. Se cambió con `occ config:app:set richdocuments doc_format --value=odf` para crear `Acta.odt` y `Prevision.ods`, como pide el enunciado.
- **`sudo`:** en este equipo el usuario ya puede usar `docker` sin `sudo`, así que `backup.sh` y `restore.sh` se lanzaron sin él. En las capturas aparece el comando tal como se ejecutó.
- **Cuota de Ana:** `ven_ana` sigue con su cuota de 10 MB llena, pero no dio error: los archivos creados dentro de `Ventas/` pertenecen a Marta y cuentan en la cuota de la dueña, no en la de Ana.

## Índice

1. [E1 · Collabora arrancado y conectado (2,5 pt)](#e1--collabora-arrancado-y-conectado-25-pt)
2. [E2 · Edición a la vez: comentario y SUMA (2 pt)](#e2--edición-a-la-vez-comentario-y-suma-2-pt)
3. [E3 · Versión restaurada y PDF (1 pt)](#e3--versión-restaurada-y-pdf-1-pt)
4. [E4 · Copia de seguridad (2 pt)](#e4--copia-de-seguridad-2-pt)
5. [E5 · Restauración y RTO (2,5 pt)](#e5--restauración-y-rto-25-pt)
6. [Autoevaluación](#autoevaluación)

---

## E1 · Collabora arrancado y conectado (2,5 pt)

**Contexto.** Collabora corre en otro contenedor: para él `localhost` es él mismo, no Nextcloud. Por eso los dos se comunican por la **IP del equipo** (`HOST_IP`), y entramos en Nextcloud por `http://TU_IP:8080`. Primero comprobamos la IP y la lista de dominios de confianza:

```bash
ip -4 addr show | grep inet
occ config:system:get trusted_domains
```

![IP y dominios de confianza](img/e1_ip_trusted.png)

**Deducción.** El equipo tiene dos redes con salida: `eno1` (172.16.204.39) y la wifi `wlp3s0` (**10.248.113.36**). La práctica usa la segunda, que es la que tiene el `.env` en `HOST_IP`. `trusted_domains` ya incluye `10.248.113.36` (última línea), así que no hizo falta ejecutar `trusted_domains 2 --value=...`: Nextcloud aceptará peticiones que lleguen por esa IP. Los demás `inet` (`172.17–172.31`, `br-…` y `docker0`) son las redes internas de Docker, no sirven para entrar desde otros equipos.

**Contexto.** Arrancamos el perfil `office` y preguntamos a Collabora por su *discovery*:

```bash
docker compose --profile office up -d
docker compose ps
curl http://10.248.113.36:9980/hosting/discovery | head
```

![Collabora arrancado y discovery](img/e1_discovery.png)

**Deducción.** `ud4nube-collabora-1` está `Up … (healthy)` y publica `0.0.0.0:9980->9980/tcp`, algo que antes no ocurría (ver «Cambios que hubo que hacer»). El `curl` devuelve XML que empieza por `<wopi-discovery>`: es el catálogo con el que Collabora dice qué tipos de archivo edita (aquí `odt` con acciones `edit`, `view`…) y en qué URL abre el editor (`…:9980/browser/…/cool.html`). Si esta respuesta llega, la red entre el anfitrión y Collabora funciona.

**Contexto.** Conectamos Nextcloud con Collabora:

```bash
occ app:enable richdocuments
occ config:system:set allow_local_remote_servers --value=true --type=boolean
occ config:app:set richdocuments wopi_url --value="http://10.248.113.36:9980"
occ richdocuments:activate-config
```

![Conexión de richdocuments](img/e1_occ_richdocuments.png)

**Deducción.** `richdocuments 12.0.3 enabled` confirma que la app está activa. `allow_local_remote_servers` es necesario porque Collabora está en una IP privada y Nextcloud, por seguridad, no habla con servidores locales si no se le permite. `activate-config` hace él mismo una comprobación: `Fetched /hosting/discovery endpoint`, `Fetched /hosting/capabilities endpoint` y `Detected WOPI server: Collabora Online Development Edition 26.04.6.2`. La URL de callback queda *autodetected*: Collabora volverá a Nextcloud por la misma dirección que use el navegador.

![Panel Office en verde](img/e1_panel_office.png)

**Deducción.** En *Administración → Office* aparece el recuadro **verde** «El servidor Collabora Online está accesible» con la versión `26.04.6.2`, la URL del navegador (`http://10.248.113.36:9980`) y la URL de Nextcloud que usa Collabora (`http://10.248.113.36:8080`). El aviso **amarillo** de debajo («No ha configurado la lista de permitidos para las peticiones WOPI») no impide editar: recomienda restringir qué IPs pueden hacer peticiones WOPI, y en un laboratorio sin salida a Internet lo dejamos sin configurar.

---

## E2 · Edición a la vez: comentario y SUMA (2 pt)

**Contexto.** Dos ventanas por `http://10.248.113.36:8080`, cada una con su propio contexto de navegador (equivale a la ventana de incógnito): `ven_ana` y `ven_luis`. Ana crea en `Ventas/` el documento `Acta.odt` y la hoja `Prevision.ods`; Luis abre el mismo documento y los dos escriben a la vez.

![Los dos editando el acta](img/e2_acta_dos_usuarios.png)

**Deducción.** Las dos ventanas muestran el mismo texto: las líneas «Luis: preparar el informe de visitas.» y «Ana: reunion de seguimiento el lunes a las 10:00.» se escribieron al mismo tiempo desde cuentas distintas y aparecen en las dos sin recargar. Arriba a la derecha de cada ventana se ven **dos círculos con las iniciales `A` y `LG`**: son los usuarios conectados al documento. El texto lo guarda un único proceso de Collabora, por eso no hay conflictos ni copias duplicadas (a diferencia de dos personas con el mismo `.odt` en local).

![Comentario en el acta](img/e2_comentario.png)

**Deducción.** Luis seleccionó la primera línea y añadió un comentario. La captura es de la ventana de **Ana**: el comentario aparece en la columna derecha con autor **Luis García**, la fecha (`mar, 15 dic 2026, 12:09`) y el texto «Pendiente: confirmar con Marta quien prepara el informe.». Es decir, Ana ve en directo lo que anota Luis, sin que él tenga que enviarle nada.

![Hoja con SUMA](img/e2_hoja_suma.png)

**Deducción.** Ana escribió las cifras `1200`, `1850`, `990` y `2300` en `A1:A4` y Luis, desde su ventana, la fórmula `=SUMA(A1:A4)` en `A5`. La barra de fórmulas muestra `=SUMA(A1:A4)` y la celda calcula **6340** (1200 + 1850 + 990 + 2300 = 6340), así que la fórmula ve los datos del otro usuario. En la barra superior siguen los dos usuarios conectados (`LG` y `A`).

---

## E3 · Versión restaurada y PDF (1 pt)

**Contexto.** En Nextcloud, *Detalles → Versiones* del acta, restauramos una versión anterior. Después descargamos el acta en PDF.

![Versiones del acta](img/e3_versiones.png)

**Deducción.** A la izquierda, la lista de versiones del acta con el aviso «**Versión restaurada**»: cada guardado de Collabora (de Ana o de Luis García) generó una versión, de unos 12–15 KB, y tras restaurar una de las primeras, la «Versión actual» pasó a ser la de **13 KB**. A la derecha, el acta abierta de nuevo muestra solo **«ACTA DE REUNION DE VENTAS – Version inicial redactada por Ana.» (10 palabras)**: han desaparecido las líneas posteriores de Luis y Ana. Restaurar no destruye nada: las versiones más nuevas siguen en la lista y se podría volver a ellas. *(Primero se probó con una versión casi igual a la actual y otra, anterior, que era el documento vacío; la de 13 KB era la que enseñaba un cambio claro.)*

![Acta en PDF](img/e3_pdf.png)

**Deducción.** El PDF descargado desde Collabora (*Archivo → Descargar → Documento PDF*) tiene 1 página y contiene la versión **restaurada**, no la última: el PDF es una foto del documento en el momento de exportarlo. Los archivos entregados son [`archivos/Acta.pdf`](archivos/Acta.pdf) y [`archivos/Prevision.ods`](archivos/Prevision.ods).

---

## E4 · Copia de seguridad (2 pt)

**Contexto.** Como `ven_luis`, subimos `ANTES.txt` a `Ventas/`. Después, desde la carpeta del proyecto `ud4nube`, lanzamos el script, que hace: modo mantenimiento → volcado de la BD → copia del volumen → fin del mantenimiento. Antes de ejecutarlo se leyó entero y se comprobó que usa el proyecto `ud4nube`, los servicios `app` y `db` y el volumen `ud4nube_nextcloud`, igual que nuestro compose.

![ANTES.txt antes de la copia](img/e4_antes_txt.png)

**Deducción.** `Ventas/` de Luis (avatar `LG` arriba a la derecha) contiene `ANTES.txt` junto a `Acta.odt`, `Prevision.ods` y `prueba.md`: 4 archivos. Es el archivo «testigo» que debe sobrevivir a la restauración.

```bash
chmod +x backup.sh
./backup.sh
```

![Salida del backup](img/e4_backup.png)

**Deducción.** Las 4 fases se ejecutaron sin error: mantenimiento activado → volcado → copia del volumen → mantenimiento desactivado. Con el modo mantenimiento nadie escribe mientras se copia, y así el volcado de la BD y los archivos corresponden al mismo instante. Queda la copia `20261215_1216`: `nc_db_20261215_1216.sql` (2,3 MB) y `nc_files_20261215_1216.tar.gz` (546 MB). Terminó en pocos minutos, de 12:16 a 12:17.

```bash
ls -lh backups/
grep -c "INSERT INTO" backups/nc_db_*.sql
tar tzf backups/nc_files_*.tar.gz | grep Acta
```

![Comprobación de la copia](img/e4_comprobacion.png)

**Deducción.** `backups/` tiene exactamente los dos archivos (total 548 MB). El `.sql` contiene **47** instrucciones `INSERT INTO`: `mariadb-dump` agrupa muchas filas en cada `INSERT`, así que son unas pocas por tabla, no una por fila; basta para demostrar que el volcado lleva datos y no solo la estructura. Dentro del `.tar.gz` aparece `./data/dir_marta/files/Ventas/Acta.odt`: el acta vive en la carpeta de **Marta** (su dueña) y Ana y Luis la ven por compartición. También hay varias `Acta.odt.v…` (las versiones de E3) y restos de la papelera. Además se comprobó que `ANTES.txt` está dentro de la copia (`./data/dir_marta/files/Ventas/ANTES.txt`).

---

## E5 · Restauración y RTO (2,5 pt)

**Contexto.** Provocamos el desastre: como `ven_luis` borramos `ANTES.txt`, vaciamos la papelera y subimos `DESPUES.txt`. Antes de restaurar se confirmó que la copia de E4 estaba verificada.

![Después del desastre](img/e5_desastre.png)

**Deducción.** `Ventas/` ya no tiene `ANTES.txt` y sí `DESPUES.txt`, y la papelera muestra «No hay archivos eliminados» (aviso «Todos los archivos han sido eliminados de forma permanente»). Sin papelera ni versiones, desde la web **no hay vuelta atrás**: la única salvación es la copia de las 12:16, que no incluye `DESPUES.txt` porque se subió después.

**Contexto.** Restauramos la copia midiendo el tiempo:

```bash
chmod +x restore.sh
time ./restore.sh 20261215_1216
```

![Salida del restore](img/e5_restore.png)

**Deducción.** El script pone Nextcloud en mantenimiento y para `app`, **borra** el volumen y extrae el `.tar.gz`, importa el `.sql` en MariaDB, reinicia `redis` y arranca `app`, quita el mantenimiento y ejecuta `maintenance:data-fingerprint` y `files:scan --all`. La línea `real` de `time` marca **0 min 34,7 s**. El `files:scan` revisó los 5 usuarios (44 carpetas, 315 archivos, 0 errores): `Updated 108` y `Removed 2` indican que el índice de archivos se reajustó al estado de la copia. El nuevo *data-fingerprint* avisa a los clientes de sincronización de que los datos han «viajado atrás en el tiempo».

![Resultado de la restauración](img/e5_resultado.png)

| Archivo | ¿Debe estar? | Resultado |
|---|:---:|:---:|
| `ANTES.txt` | ✅ | ✅ está |
| `DESPUES.txt` | ❌ | ❌ no está (0 resultados) |

**RTO medido:** **48 segundos (≈ 0,8 minutos)**: se lanzó `restore.sh` a las 12:19:17 y `ANTES.txt` apareció en la web de Luis a las 12:20:05. De ellos, 35 s son del script y los ~13 s restantes los tarda el navegador en iniciar sesión y listar `Ventas/`.

**Deducción.** La restauración funcionó: `ANTES.txt` está de vuelta y `DESPUES.txt` desapareció, porque **toda** la nube (archivos y base de datos) volvió al instante de la copia. Cuesta lo mismo que se ve: lo creado después de las 12:16 se pierde. El RTO es muy bueno porque los datos son pequeños (546 MB) y todo es local; con cientos de GB subiría proporcionalmente, y aquí no cuenta la decisión de «restaurar» (el tiempo que tarda una persona en detectar el fallo y decidirlo).

---

## Autoevaluación

**1. ¿Por qué Collabora no puede configurarse con `localhost`?** Porque cada contenedor tiene su propia red: `localhost` dentro del contenedor de Nextcloud es Nextcloud, y dentro de Collabora es Collabora. Si `wopi_url` fuese `http://localhost:9980`, Nextcloud buscaría Collabora en su propio contenedor y no lo encontraría; y al revés, Collabora no podría volver a Nextcloud para leer y guardar el archivo. Además el navegador del usuario también debe llegar a Collabora (abre el editor en un iframe en `:9980`) y para él `localhost` sería su propio equipo. Hace falta una dirección que todos alcancen: la IP del anfitrión (`10.248.113.36`) con los puertos publicados 8080 y 9980.

**2. ¿Qué hace Nextcloud y qué hace Collabora cuando editas un documento?** Es el protocolo **WOPI**. Nextcloud es el que tiene los archivos y los permisos: al abrir `Acta.odt` comprueba que el usuario puede editarlo y le da al navegador un token y la dirección de Collabora. Collabora (que no guarda nada) abre el editor en el navegador, pide el archivo a Nextcloud con ese token (`CheckFileInfo` / `GetFile`), lo carga en memoria, sincroniza a varios usuarios en la misma sesión, y cuando hay cambios se los devuelve a Nextcloud (`PutFile`), que los guarda y crea una versión. Nextcloud = almacenamiento y usuarios; Collabora = motor de edición.

**3. ¿Por qué no basta con copiar solo los archivos?** Porque la nube son **dos cosas que van juntas**: los archivos en el volumen `ud4nube_nextcloud` y la base de datos MariaDB con usuarios, comparticiones, permisos, versiones, papelera y el índice de qué hay en cada carpeta. Con solo los archivos, Nextcloud no sabría quién es dueño de qué ni a quién está compartido (en E4 el acta está en `dir_marta`, pero la ven Ana y Luis por una compartición que solo existe en la BD). Con solo la BD, tendría referencias a archivos que no están. Además deben ser del **mismo instante**: por eso el script activa el modo mantenimiento mientras copia ambas partes y `restore.sh` restaura las dos y reindexa.

**4. Copia cada noche a las 02:00 y fallo a las 18:00: ¿cuántos datos pierdes? ¿Cómo se llama eso?** Se pierde todo lo hecho desde las 02:00 hasta las 18:00: **16 horas de trabajo**. Esa pérdida máxima aceptable de datos es el **RPO** (*Recovery Point Objective*). Es distinto del **RTO**, que es el tiempo que tardas en volver a funcionar (aquí, 48 s). Para bajar el RPO hay que copiar más a menudo (cada hora), o añadir réplica/binlog de la base de datos y versiones; cuanto menor el RPO, más cuesta.

**5. «Un Google Docs pero con los datos en su oficina»: ¿qué le montaría?** Lo que se ha hecho en esta práctica: un servidor propio en su oficina con **Nextcloud** (archivos, usuarios, grupos, compartición y 2FA) y **Collabora Online** (edición en el navegador y en tiempo real, con comentarios y fórmulas), en Docker con Compose. Los datos no salen de su red. Para uso real añadiría: acceso por HTTPS con certificado (proxy inverso), contraseñas y 2FA, **copias automáticas** programadas con `backup.sh` y guardadas **fuera del propio servidor** (un NAS o disco externo), y probar la restauración de vez en cuando.
