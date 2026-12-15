# UD4.5 · Sesión 3 · Ofimática en la nube, copia de seguridad y restauración

**Entorno:** Nextcloud de las sesiones 1–2 (proyecto Docker `ud4nube`) + Collabora Online (perfil `office`) · **Usuarios:** `ven_ana` y `ven_luis` (grupo Ventas) · **Scripts:** `backup.sh` y `restore.sh` de *Recursos*

> Estado: BORRADOR. Cada `📸 Pendiente` se sustituye por la captura real (con el nombre indicado en `img/`) y se ajustan contexto y deducción a lo que se ve de verdad.

## Estructura de la entrega

```
Ud4/UD4.5_Office/
├── README.md
├── img/
└── archivos/
    ├── Acta.pdf
    ├── Prevision.ods
    ├── backup.sh
    └── restore.sh
```

Las copias de seguridad (`.sql`, `.tar.gz`) y el `.env` **no** se suben: el `.gitignore` del repositorio los excluye.

## Índice

1. [E1 · Collabora arrancado y conectado (2,5 pt)](#e1--collabora-arrancado-y-conectado-25-pt)
2. [E2 · Edición a la vez: comentario y SUMA (2 pt)](#e2--edición-a-la-vez-comentario-y-suma-2-pt)
3. [E3 · Versión restaurada y PDF (1 pt)](#e3--versión-restaurada-y-pdf-1-pt)
4. [E4 · Copia de seguridad (2 pt)](#e4--copia-de-seguridad-2-pt)
5. [E5 · Restauración y RTO (2,5 pt)](#e5--restauración-y-rto-25-pt)
6. [Autoevaluación](#autoevaluación)

---

## E1 · Collabora arrancado y conectado (2,5 pt)

**Contexto.** Collabora corre en otro contenedor: para él `localhost` es él mismo, no Nextcloud. Por eso los dos se comunican por la **IP del equipo** (`HOST_IP`), y entramos en Nextcloud por `http://TU_IP:8080`. Primero comprobamos la IP y la añadimos a los dominios de confianza:

```bash
ip -4 addr show | grep inet
occ config:system:get trusted_domains
occ config:system:set trusted_domains 2 --value=TU_IP
```

![IP y dominios de confianza](img/e1_ip_trusted.png)

> 📸 Pendiente: la IP del equipo y la lista de `trusted_domains` con esa IP.

**Contexto.** Arrancamos el perfil `office` y preguntamos a Collabora por su *discovery*:

```bash
sudo docker compose --profile office up -d
sudo docker compose ps
curl http://TU_IP:9980/hosting/discovery | head
```

![Collabora arrancado y discovery](img/e1_discovery.png)

> 📸 Pendiente: `docker compose ps` con `collabora` en marcha y el XML que empieza por `<wopi-discovery>`.

**Contexto.** Conectamos Nextcloud con Collabora:

```bash
occ app:enable richdocuments
occ config:system:set allow_local_remote_servers --value=true --type=boolean
occ config:app:set richdocuments wopi_url --value="http://TU_IP:9980"
occ richdocuments:activate-config
```

![Conexión de richdocuments](img/e1_occ_richdocuments.png)

> 📸 Pendiente: salida de los cuatro comandos.

![Panel Office en verde](img/e1_panel_office.png)

> 📸 Pendiente: *Administración → Office* con el mensaje en **verde** (servidor de Collabora Online accesible).

**Deducción.** 📝 *(Se completa con lo que se vea en las capturas.)*

---

## E2 · Edición a la vez: comentario y SUMA (2 pt)

**Contexto.** Dos ventanas por `http://TU_IP:8080`: una normal con `ven_ana` y otra de incógnito con `ven_luis`. Ana crea en `Ventas/` el documento `Acta` y la hoja `Prevision`; Luis abre el mismo documento y los dos escriben a la vez.

![Los dos editando el acta](img/e2_acta_dos_usuarios.png)

> 📸 Pendiente: las dos ventanas lado a lado con el acta abierta, donde se vean los dos usuarios conectados (avatares o cursores con nombre).

![Comentario en el acta](img/e2_comentario.png)

> 📸 Pendiente: un comentario en el acta (autor visible), visto desde la ventana del otro usuario.

![Hoja con SUMA](img/e2_hoja_suma.png)

> 📸 Pendiente: `Prevision` con las cifras de uno y la `=SUMA(...)` del otro, con la barra de fórmulas visible.

**Deducción.** 📝

---

## E3 · Versión restaurada y PDF (1 pt)

**Contexto.** En Nextcloud, *Detalles → Versiones* del acta, restauramos una versión anterior. Después descargamos el acta en PDF.

![Versiones del acta](img/e3_versiones.png)

> 📸 Pendiente: lista de versiones y el acta tras restaurar la versión anterior.

![Acta en PDF](img/e3_pdf.png)

> 📸 Pendiente: el PDF descargado abierto. El archivo va en [`archivos/Acta.pdf`](archivos/Acta.pdf) y la hoja en [`archivos/Prevision.ods`](archivos/Prevision.ods).

**Deducción.** 📝

---

## E4 · Copia de seguridad (2 pt)

**Contexto.** Como `ven_luis`, subimos `ANTES.txt` a `Ventas/`. Después, desde la carpeta del proyecto `ud4nube`, lanzamos el script: modo mantenimiento → copia de la BD → copia del volumen → fin del mantenimiento.

![ANTES.txt antes de la copia](img/e4_antes_txt.png)

> 📸 Pendiente: `Ventas/` de Luis con `ANTES.txt`.

```bash
chmod +x backup.sh
sudo ./backup.sh
```

![Salida del backup](img/e4_backup.png)

> 📸 Pendiente: salida completa del script con *Copia terminada* y los dos archivos.

```bash
ls -lh backups/
grep -c "INSERT INTO" backups/nc_db_*.sql
tar tzf backups/nc_files_*.tar.gz | grep Acta
```

![Comprobación de la copia](img/e4_comprobacion.png)

> 📸 Pendiente: tamaño de los dos archivos, número de `INSERT INTO` y la ruta del acta dentro del `.tar.gz`.

**Deducción.** 📝

---

## E5 · Restauración y RTO (2,5 pt)

**Contexto.** Provocamos el desastre: como `ven_luis` borramos `ANTES.txt`, vaciamos la papelera y subimos `DESPUES.txt`.

![Después del desastre](img/e5_desastre.png)

> 📸 Pendiente: `Ventas/` con `DESPUES.txt` y sin `ANTES.txt` (y la papelera vacía).

**Contexto.** Restauramos la copia midiendo el tiempo:

```bash
chmod +x restore.sh
time sudo ./restore.sh AAAAMMDD_HHMM
```

![Salida del restore](img/e5_restore.png)

> 📸 Pendiente: salida del script y la línea `real` de `time`.

![Resultado de la restauración](img/e5_resultado.png)

> 📸 Pendiente: `Ventas/` de Luis: `ANTES.txt` sí, `DESPUES.txt` no.

| Archivo | ¿Debe estar? | Resultado |
|---|:---:|:---:|
| `ANTES.txt` | ✅ | 📝 |
| `DESPUES.txt` | ❌ | 📝 |

**RTO medido:** 📝 minutos (desde lanzar `restore` hasta ver `ANTES.txt`).

**Deducción.** 📝

---

## Autoevaluación

**1. ¿Por qué Collabora no puede configurarse con `localhost`?** 📝

**2. ¿Qué hace Nextcloud y qué hace Collabora cuando editas un documento?** 📝

**3. ¿Por qué no basta con copiar solo los archivos?** 📝

**4. Copia cada noche a las 02:00 y fallo a las 18:00: ¿cuántos datos pierdes? ¿Cómo se llama eso?** 📝

**5. "Un Google Docs pero con los datos en su oficina": ¿qué le montarías?** 📝
