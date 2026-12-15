# UD4.4 · Sesión 2 · Usuarios, carpetas compartidas y 2FA

**Entorno:** Nextcloud de la sesión 1 (Docker) · **Empresa simulada:** NubeASIR · **Móvil:** app de autenticación TOTP (Aegis / FreeOTP / Google / Microsoft Authenticator)

> Estado: BORRADOR. Cada `📸 Pendiente` se sustituye por la captura real (con el nombre de archivo indicado en `img/`) y se ajustan contexto y deducción a lo que se ve de verdad.

## Estructura de la entrega

```
Ud4/UD4.4_Usuarios_Seguridad/
├── README.md
└── img/
```

## Índice

0. [Plan de la empresa NubeASIR](#0-plan-de-la-empresa-nubeasir)
1. [E1 · Usuarios y grupos por web y por occ (2 pt)](#e1--usuarios-y-grupos-por-web-y-por-occ-2-pt)
2. [E2 · Cuota y rechazo del archivo de 15 MB (1,5 pt)](#e2--cuota-y-rechazo-del-archivo-de-15-mb-15-pt)
3. [E3 · Carpetas compartidas y pruebas de Luis y Pablo (3 pt)](#e3--carpetas-compartidas-y-pruebas-de-luis-y-pablo-3-pt)
4. [E4 · Enlace público con contraseña (1 pt)](#e4--enlace-público-con-contraseña-1-pt)
5. [E5 · 2FA: activación y login con código (2,5 pt)](#e5--2fa-activación-y-login-con-código-25-pt)
6. [Autoevaluación](#autoevaluación)
7. [Pasos que debe hacer el alumno](#pasos-que-debe-hacer-el-alumno)

---

## 0. Plan de la empresa NubeASIR

| Usuario | Nombre | Grupo | Cuota | Cómo se crea |
|---|---|---|---|---|
| `dir_marta` | Marta | Direccion | 5 GB | Web |
| `ven_luis` | Luis García | Ventas | 2 GB | `occ` |
| `ven_ana` | Ana | Ventas | **10 MB** (para probar la cuota) | `occ` |
| `tec_pablo` | Pablo | Tecnico | 2 GB | `occ` |

| Recurso de Marta | Compartido con | Permiso |
|---|---|---|
| `Ventas/` | grupo Ventas | Puede editar |
| `Normativa/` | grupos Ventas y Tecnico | Solo lectura |
| `Catalogo.pdf` | enlace público | Contraseña + caducidad |

El Nextcloud de la sesión 1 corre en el proyecto Docker `ud4nube` (contenedores `ud4nube-app-1`, `ud4nube-db-1` y `ud4nube-redis-1`) y se publica en `http://localhost:8080`. Para no escribir el comando completo creamos un alias que llama al contenedor por su nombre, así funciona desde cualquier carpeta:

```bash
alias occ='sudo docker exec -it -u www-data ud4nube-app-1 php occ'
occ status
```

![Alias occ y estado de Nextcloud](img/00_occ_status.png)

**Deducción.** `installed: true`, `maintenance: false` y `needsDbUpgrade: false`: Nextcloud **35.0.3** está instalado, accesible y con la base de datos al día, así que podemos administrarlo por terminal. `-u www-data` ejecuta `occ` con el usuario dueño de los archivos de Nextcloud (como root dejaría ficheros que el servidor web no puede leer). Más tarde se añadió `-it` al alias: sin terminal interactiva, `occ user:add` no puede pedir la contraseña.

---

## E1 · Usuarios y grupos por web y por occ (2 pt)

**Contexto.** Como administrador, en **Avatar → Cuentas** creamos los tres grupos de la empresa con el botón **+** del apartado *Grupos* del panel izquierdo: `Direccion`, `Ventas` y `Tecnico`, sin tildes para evitar problemas al escribirlos en la terminal.

![Grupos creados desde la web](img/e1_web_grupos.png)

**Deducción.** Los tres grupos ya existen, pero solo `Direccion` muestra un contador (**1**): es el único que tiene un miembro, porque en ese momento solo se había creado `dir_marta`. Un grupo vacío no da acceso a nada; tendrá efecto cuando le compartamos carpetas (E3).

**Contexto.** Con **+ Nueva cuenta** creamos la primera cuenta desde la web: nombre de cuenta `dir_marta`, nombre mostrado *Marta*, grupo **Direccion** y cuota de 5 GB.

![dir_marta creada desde la web](img/e1_web_marta.png)

**Deducción.** La web distingue el **nombre de la cuenta** (`dir_marta`), que es el identificador fijo con el que se inicia sesión y con el que trabaja `occ`, del **nombre mostrado** (*Marta*), que es solo una etiqueta y se puede cambiar. Por eso los comandos de la práctica usan siempre `dir_marta`. *(El correo de la captura está pixelado.)*

**Contexto.** El resto de cuentas las creamos desde la terminal con `occ`, que pide la contraseña de forma interactiva (por eso el alias lleva `-it`). Después damos 2 GB de cuota a Luis y a Pablo:

```bash
occ user:add --display-name="Luis García" --group=Ventas ven_luis
occ user:add --display-name="Ana" --group=Ventas ven_ana
occ user:add --display-name="Pablo" --group=Tecnico tec_pablo
occ user:setting ven_luis files quota "2 GB"
occ user:setting tec_pablo files quota "2 GB"
```

![Creación de usuarios con occ](img/e1_occ_user_add.png)

**Deducción.**
- Cada `user:add` hace tres cosas en una sola orden: crea la cuenta (*was created successfully*), pone el nombre mostrado (*Display name set to*) y la mete en su grupo (*added to group*). Desde la web serían varios clics por persona; con `occ` se puede meter en un script para dar de alta a toda una plantilla.
- Al lanzar por error dos veces el alta de Luis, `occ` responde **`The account "ven_luis" already exists.`** y no hace nada: el nombre de cuenta es **único**, así que no se pueden crear duplicados aunque se repita el comando.
- `user:setting … quota` no muestra salida cuando funciona: en Linux, la ausencia de mensaje es la señal de éxito. Lo comprobamos después con `user:info` (E2).

```bash
occ user:list
occ group:list
```

![Listado de usuarios y grupos](img/e1_occ_listado.png)

**Deducción.** `user:list` muestra las 5 cuentas (`nombre de cuenta: nombre mostrado`) y `group:list` confirma que cada persona está en su departamento: Direccion → `dir_marta`, Tecnico → `tec_pablo`, Ventas → `ven_ana` y `ven_luis`; el grupo `admin` solo tiene a `admin`. Ningún empleado es administrador, que es lo correcto: administrar Nextcloud no forma parte de su trabajo.

![Cuentas finales en la web](img/e1_web_cuentas_final.png)

**Deducción.** Las cuentas creadas con `occ` aparecen en la web exactamente igual que la de Marta, con su nombre mostrado y su grupo. Los dos métodos escriben en la **misma base de datos** de Nextcloud: la web es cómoda para un alta suelta y la terminal sirve para automatizar. Al dar de alta a cada persona ya dentro de su grupo, recibirá automáticamente todo lo que se comparta con ese grupo, sin tocar nada más.

---

## E2 · Cuota y rechazo del archivo de 15 MB (1,5 pt)

**Contexto.** Ponemos a `ven_ana` una cuota de **10 MB** para comprobar que el límite se aplica, y consultamos su ficha:

```bash
occ user:setting ven_ana files quota "10 MB"
occ user:info ven_ana
```

![Cuota de Ana por occ](img/e2_occ_cuota.png)

**Deducción.**
- `quota: 10 MB` confirma la cuota, y el bloque `storage` lo traduce a bytes: `total` y `free` valen **10485760**, es decir, 10 × 1024 × 1024. Nextcloud usa unidades binarias (1 MB = 1024 KB), así que el límite real es de 10 MiB.
- `used: 0` y `last_seen: never`: Ana todavía no ha iniciado sesión ni subido nada, así que tiene la cuota entera libre. Cualquier archivo de más de 10 MB debería ser rechazado.
- `user_directory: /var/www/html/data/ven_ana` indica dónde se guardarán sus archivos dentro del contenedor (en el volumen `ud4nube_nextcloud`): la cuota limita lo que puede ocupar esa carpeta.

**Contexto.** Entramos por primera vez como `ven_ana` en una ventana de incógnito, todavía sin subir nada.

![Cuota de Ana llena en el primer inicio de sesión](img/e2_ana_cuota_llena.png)

**Deducción.**
- Sorpresa: Ana ya marca **10 MB usados de 10 MB** sin haber subido nada. En su primer inicio de sesión Nextcloud le copia los archivos de ejemplo del *skeleton* (carpetas `Documents`, `Photos` y `Templates`: 1,1 + 5,4 + 3,5 MB = **10 MB**), y esos archivos **cuentan en su cuota**. Antes (`user:info`) tenía `used: 0` porque aún no había entrado.
- Con una cuota tan pequeña, el contenido por defecto se come todo el espacio. En una empresa real con cuotas ajustadas convendría vaciar el *skeleton* (`occ config:system:set skeletondirectory --value=""`) para que las cuentas nuevas empiecen vacías.

**Deducción (rechazo de los 15 MB).**
- Con **0 bytes libres**, cualquier subida a la carpeta personal de Ana queda bloqueada, y el archivo de 15 MB no cabría ni con la cuota vacía, porque ya supera por sí solo el límite de 10 MB. Nextcloud comprueba la cuota **antes** de aceptar la subida: el archivo no llega a guardarse, y así un usuario no puede llenar el disco del servidor y dejar sin servicio al resto.
- La barra de *Archivos* (**10 MB usados de 10 MB**) avisa al propio usuario de que está al límite, sin que tenga que preguntar al administrador.
- Detalle importante: lo que Ana suba a una carpeta **compartida por Marta** (`Ventas/`) cuenta en la cuota de **Marta**, que es la dueña, no en la de Ana. La cuota limita lo que **posee** cada usuario, no lo que puede tocar.

---

## E3 · Carpetas compartidas y pruebas de Luis y Pablo (3 pt)

**Contexto.** Entramos como `dir_marta` y creamos dos carpetas: `Ventas/` y `Normativa/`, con un documento `Vacaciones.md` dentro de esta última. Las compartimos desde la pestaña **Sharing** del panel lateral de cada carpeta, eligiendo el **grupo** en el buscador (el que aparece como *(group)*), no a cada persona. La interfaz de Marta sale en inglés porque el idioma es una preferencia de cada cuenta.

![Ventas compartida con el grupo Ventas](img/e3_compartir_ventas.png)

**Deducción.** `Ventas` está compartida con **Ventas (group)** con permiso **Can edit**: los comerciales pueden crear, modificar y borrar dentro. La dueña sigue siendo Marta (aparece bajo el nombre de la carpeta), así que lo que suban sus compañeros ocupará espacio de **su** cuota, no de la de ellos.

![Normativa compartida en solo lectura](img/e3_compartir_normativa.png)

**Deducción.** `Normativa` está compartida con **Tecnico (group)** y **Ventas (group)**, los dos en **View only**: todos los empleados la pueden leer, pero solo Dirección la puede cambiar. Es el **mínimo privilegio** aplicado: cada grupo tiene justo el permiso que necesita para su trabajo y nada más.

**Pruebas** (una ventana de incógnito por usuario):

| Quién | Qué intenta | Esperado | Resultado |
|---|---|:---:|:---:|
| `ven_luis` | Crear un archivo en `Ventas/` | ✅ | ✅ Crea `prueba.md` |
| `ven_luis` | Borrar algo de `Normativa/` | ❌ | ❌ No aparece *Eliminar* |
| `tec_pablo` | Ver `Ventas/` | ❌ | ❌ No le aparece la carpeta |

**Contexto.** Como `ven_luis` (avatar *LG* arriba a la derecha) entramos en `Ventas/` y creamos un archivo con **+ Nuevo → Nuevo documento de texto**.

![Luis crea un archivo en Ventas](img/e3_luis_crea_ventas.png)

**Deducción.** Luis crea `prueba.md` sin problemas porque el grupo Ventas tiene *Puede editar*. Junto al archivo aparece **Compartido** con el avatar **M**: aunque lo ha creado Luis, está dentro de una carpeta de Marta, así que el recurso sigue siendo de ella. Si Marta deja de compartir la carpeta, Luis deja de ver también lo que creó dentro.

**Contexto.** Sin salir de la sesión de Luis, entramos en `Normativa/` y abrimos el menú **⋯** de `Vacaciones.md`.

![Luis no puede borrar en Normativa](img/e3_luis_normativa.png)

**Deducción.**
- El menú solo ofrece *Añadir a favoritos, Detalles, Ver, Copiar, Establecer recordatorio* y *Descargar*: **no aparecen Eliminar, Renombrar ni Mover**. Nextcloud no muestra un error al intentarlo, sino que directamente **no ofrece** las acciones que el permiso no permite. Cualquier comercial nuevo que entre en el grupo Ventas tendrá la misma restricción.
- Matiz importante: *solo lectura* no impide **copiar** ni **descargar**. Luis puede llevarse una copia a su espacio y editarla allí, pero el original de Marta no cambia. Si el contenido fuera confidencial, la solución no sería un permiso de lectura, sino no compartirlo (o, en versiones con esa opción, ocultar la descarga).

**Contexto.** Entramos como `tec_pablo` y miramos *Todos los archivos*.

![Pablo no ve Ventas](img/e3_pablo_archivos.png)

**Deducción.**
- Las carpetas salen primero y en orden alfabético: `Documents`, **`Normativa`** (con *Compartido* y el avatar **M** de Marta), `Photos` y `Plantillas`. **`Ventas` no aparece**: lo que no se comparte con su grupo, para Pablo no existe, así que no hay forma de que el departamento técnico acceda a los datos comerciales.
- Pablo recibe `Normativa` sin que Marta lo haya nombrado a él: le llega por ser del grupo **Tecnico**. Compartir con grupos hace que las altas y bajas de empleados no obliguen a revisar carpeta por carpeta.
- Comparación con E2: Pablo, con 2 GB, recibió todos los archivos de ejemplo (solo `Plantillas` ocupa 22,4 MB y `Nextcloud Manual.pdf`, 29 MB), mientras que a Ana, con 10 MB, solo le cupo una parte. La copia de los archivos de ejemplo también respeta la cuota.

---

## E4 · Enlace público con contraseña (1 pt)

**Contexto.** Un cliente sin cuenta en Nextcloud necesita el catálogo. Como `dir_marta` subimos `catalogo.pdf` y en **Sharing → Share link** creamos un enlace público. En *Advanced settings* lo dejamos en **View only**, activamos **Set password** (con una contraseña) y **Set expiration date** (23/12/2026, una semana después de la práctica).

![Configuración del enlace público](img/e4_enlace_config.png)

**Deducción.**
- **View only**: el cliente puede ver el catálogo pero no modificarlo. Es el mínimo privilegio aplicado a alguien de fuera de la empresa.
- Una vez guardada, la contraseña **no se vuelve a mostrar**: el campo aparece vacío con la opción *Replace current password*. Nextcloud guarda solo un *hash* de la contraseña, así que ni la propia Marta la puede consultar; si se olvida, se sustituye por otra.
- La **fecha de caducidad** hace que el enlace deje de funcionar solo, aunque Marta se olvide de retirarlo. Así un enlace antiguo reenviado o filtrado no queda abierto para siempre.
- *Hide download* está desmarcado: el cliente puede descargar el PDF, que es lo que queremos con un catálogo. Para un documento sensible lo marcaríamos (aunque una captura de pantalla seguiría siendo posible).

**Contexto.** Copiamos el enlace y lo abrimos en una ventana de incógnito, sin ninguna sesión iniciada en Nextcloud.

![El enlace pide contraseña](img/e4_incognito_password.png)

**Deducción.**
- Antes de mostrar nada, Nextcloud redirige a `/s/<token>/authenticate/showshare` y pide la contraseña: **no se ve ni el nombre del archivo**. Hacen falta dos datos, el enlace y la contraseña, así que lo ideal es mandarlos por canales distintos (el enlace por correo y la contraseña por teléfono o mensaje). Así filtrar uno solo no basta.
- El *token* `kw4dQMXTPFkTtCR` es aleatorio, así que no se puede adivinar el enlace probando URLs. Pero sin contraseña, quien tuviera la URL entraría directamente: **el enlace funcionaría como una llave**.
- La página sale en español, aunque la cuenta de Marta está en inglés: sin sesión, Nextcloud usa el idioma del navegador del visitante.

---

## E5 · 2FA: activación y login con código (2,5 pt)

**Contexto.** TOTP (*Time-based One-Time Password*): el servidor y el móvil comparten una clave secreta (va en el QR) y cada 30 s generan el mismo código de 6 dígitos a partir de esa clave y la hora. Primero activamos la app en el servidor como administrador:

```bash
occ app:enable twofactor_totp
```

![App TOTP activada](img/e5_occ_app_enable.png)

> 📸 Pendiente: salida *twofactor_totp … enabled*.

**Contexto.** Como `dir_marta`: **Avatar → Configuración personal → Seguridad → Autenticación en dos pasos → Activar TOTP**, escaneamos el QR con la app del móvil y confirmamos con el código.

![QR de vinculación (tapado)](img/e5_qr_tapado.png)

> 📸 Pendiente: página con el QR y la clave secreta **tapados**.

![TOTP activado y códigos de respaldo](img/e5_totp_activo_codigos.png)

> 📸 Pendiente: TOTP ya activado y los 10 códigos de respaldo generados (**tapados**). Opcional: captura del móvil con la entrada *Nextcloud: dir_marta* (código tapado o caducado).

**Contexto.** Cerramos sesión y entramos de nuevo como `dir_marta`.

![Nextcloud pide el código tras la contraseña](img/e5_login_pide_codigo.png)

> 📸 Pendiente: tras la contraseña, pantalla que pide el código TOTP (y la opción de usar un código de respaldo).

![Código inventado rechazado](img/e5_codigo_invalido.png)

> 📸 Pendiente: escribir `123456` → mensaje de error / vuelta a pedir código.

```bash
occ twofactorauth:state dir_marta
```

![Estado del 2FA de Marta](img/e5_occ_state.png)

> 📸 Pendiente: salida que indica que el 2FA está activado para `dir_marta` y los proveedores activos (`totp`, `backup_codes`).

**Deducción.**
- La contraseña sola ya no basta: si roban la de Marta, sin su móvil no entran. Es **algo que sabes + algo que tienes**.
- Un código capturado no sirve después: caduca a los 30 s. Por eso `123456` se rechaza, y por eso la hora del móvil y la del anfitrión deben estar bien (si no coinciden, ningún código coincide).
- El QR, la clave secreta y los códigos de respaldo equivalen a la cuenta: se tapan en las capturas y los códigos se guardan **fuera del portátil**.
- `occ twofactorauth:state` permite al administrador comprobar qué cuentas lo tienen activo sin entrar en ellas.

---

## Autoevaluación

**1. ¿Por qué es mejor compartir con un grupo que persona a persona?**
📝 *(Pista: altas y bajas de empleados, errores al olvidar a alguien, revisar quién tiene acceso.)*

**2. ¿Qué es el principio de mínimo privilegio? Pon un ejemplo de esta práctica.**
📝 *(Pista: `Normativa/` en solo lectura para Ventas y Tecnico; Pablo sin acceso a `Ventas/`.)*

**3. Si Marta pierde el móvil, ¿cómo entra?**
📝 *(Pista: códigos de respaldo; si tampoco los tiene, el administrador puede desactivar su TOTP con `occ twofactorauth:disable dir_marta totp` tras comprobar su identidad, y ella vuelve a vincular un móvil nuevo.)*

---

## Pasos que debe hacer el alumno

Guarda cada captura en `img/` con el nombre indicado; así el README las muestra sin tocar nada.

**Preparación**
- [x] Comprobar que el Nextcloud de la sesión 1 (`ud4nube`) está en marcha y crear el alias `occ` (captura `00_occ_status.png`).
- [ ] Preparar un archivo de 15 MB:
  - Linux: `dd if=/dev/zero of=prueba_15MB.bin bs=1M count=15`
  - PowerShell: `$f=[IO.File]::Create("$PWD\prueba_15MB.bin"); $f.SetLength(15MB); $f.Close()`
- [ ] Tener un PDF cualquiera renombrado a `Catalogo.pdf` y la app de autenticación instalada en el móvil (hora automática activada).

**Capturas (en este orden)**

| # | Archivo | Qué se ve |
|---|---|---|
| 1 | `e1_web_grupos.png` + `e1_web_marta.png` ✅ | Cuentas: 3 grupos + `dir_marta` |
| 2 | `e1_occ_user_add.png` ✅ | Terminal con los `occ user:add` |
| 3 | `e1_occ_listado.png` ✅ | `occ user:list` y `occ group:list` |
| 4 | `e1_web_cuentas_final.png` ✅ | Cuentas: los 4 usuarios con grupo y cuota |
| 5 | `e2_occ_cuota.png` ✅ | `occ user:info ven_ana` con 10 MB |
| 6 | `e2_ana_cuota_llena.png` ✅ | Ana: 10 MB usados de 10 MB |
| 7 | `e3_compartir_ventas.png` ✅ | Compartir `Ventas/` → grupo Ventas, editar |
| 8 | `e3_compartir_normativa.png` ✅ | Compartir `Normativa/` → Ventas + Tecnico, solo lectura |
| 9 | `e3_luis_crea_ventas.png` ✅ | Luis crea archivo en `Ventas/` |
| 10 | `e3_luis_normativa.png` ✅ | Luis: sin *Eliminar* en `Normativa/` |
| 11 | `e3_pablo_archivos.png` ✅ | Pablo: ve `Normativa/`, no `Ventas/` |
| 12 | `e4_enlace_config.png` ✅ | Enlace con contraseña y caducidad |
| 13 | `e4_incognito_password.png` ✅ | Incógnito: pide contraseña |
| 14 | `e5_occ_app_enable.png` | `occ app:enable twofactor_totp` |
| 15 | `e5_qr_tapado.png` | QR y secreto **tapados** |
| 16 | `e5_totp_activo_codigos.png` | TOTP activo + códigos **tapados** |
| 17 | `e5_login_pide_codigo.png` | Login pide el código |
| 18 | `e5_codigo_invalido.png` | `123456` rechazado |
| 19 | `e5_occ_state.png` | `occ twofactorauth:state dir_marta` |

**Cierre**
- [ ] Rellenar la columna *Resultado* de la tabla de pruebas de E3 y responder la autoevaluación.
- [ ] Sustituir cada `📸 Pendiente` por lo que se ve de verdad (mensajes, nombres, fechas) y ajustar contexto y deducción.
- [ ] `git add Ud4/UD4.4_Usuarios_Seguridad` · `git commit -m "UD4.4: evidencias sesión 2"` · `git push`.
