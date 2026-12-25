# idp San Blas — Plan de desarrollo

Dec 4, 2026 · @Franklin Ariel

## 1. Visión general

**idp San Blas** es una app Android, *mobile-first*, para el equipo de alabanza de la iglesia: una biblioteca común de alabanzas con acordes, setlists vinculados a un calendario, transposición de tonalidad, conversación por alabanza, setlist y día, y comunicados internos.

**Quién la usa**

- **Músicos y cantantes** (usuario normal): consultan alabanzas, cambian el tono en su propia vista, comentan y guardan notas privadas.
- **Administradores**: además agregan o quitan alabanzas, crean setlists, los asignan a días con su tonalidad, publican comunicados y administran usuarios.

**Principios de diseño**

1. Rápida y legible en pleno ensayo: letra grande, modo oscuro por defecto y pocos toques para llegar a la canción.
2. Funciona sin señal para leer: alabanzas y próximos setlists quedan en caché en el teléfono.
3. El servidor guarda solo texto y datos: sin subida de archivos (avatares y logo van dentro de la app).
4. Todo en español.

## 2. Stack tecnológico recomendado

| Capa | Elección | Por qué |
| --- | --- | --- |
| App Android | **Flutter 3 (Dart)** + Riverpod (estado) + go\_router (navegación) + drift (SQLite) + dio (HTTP) | Un solo código, `SafeArea`/insets nativos para notch, compila APK en GitHub Actions sin cuentas extra; los modelos agénticos lo manejan muy bien |
| Backend | **Node.js 22 + TypeScript + NestJS** + Prisma ORM | Estructura modular (auth, songs, setlists…) fácil de dividir en tareas para un agente; validación con DTOs |
| Base de datos | **PostgreSQL** | Relacional: encaja con usuarios ↔ setlists ↔ alabanzas ↔ días |
| Tiempo real | **SSE** (Server-Sent Events) con reconexión + *polling* de respaldo | Más tolerante que WebSocket a un servidor que se duerme (ver Riesgos) |
| Autenticación | JWT (access 15 min + refresh 30 días) + **argon2** para contraseñas | Estándar, sin dependencias externas |
| Push (opcional) | Firebase Cloud Messaging | Aviso de comunicados con la app cerrada |
| CI/CD | GitHub Actions + Render (auto-deploy) | Lo que pediste: repositorio, compilación y releases en GitHub |

> Alternativa si prefieres un solo lenguaje en todo: React Native + Expo para la app. Lo recomiendo menos aquí porque la compilación del APK suele depender de la nube de Expo, mientras que Flutter compila directo en GitHub Actions.

## 3. Arquitectura

&#91;embedded content: arquitectura · app, API, base de datos, CI/CD\]

La app nunca toca la base de datos directamente: todo pasa por la API, que aplica permisos. Las notas locales viven solo en el SQLite del teléfono. GitHub es la fuente de verdad: compila el APK en cada release y Render redespliega la API en cada push a `main`.

## 4. Modelo de datos

**Servidor (PostgreSQL)**

| Tabla | Campos principales | Notas |
| --- | --- | --- |
| `users` | id (uuid), username (el "ID", único), display\_name, password\_hash, avatar\_key, role (`user`/`admin`), status (`active`/`disabled`), token\_version, created\_at, deleted\_at | `token_version` sube al deshabilitar o cambiar contraseña → invalida sesiones |
| `songs` | id, title, author, original\_key, bpm, time\_signature, content (ChordPro), tags\[\], reference\_url, created\_by, updated\_at, deleted\_at | Borrado suave = papelera |
| `setlists` | id, name, created\_by, created\_at, source (`manual`/`calendar`) |  |
| `setlist_items` | id, setlist\_id, song\_id, position, key\_override, note | La tonalidad asignada vive aquí, no en la alabanza |
| `calendar_events` | id, date, title ("Culto dominical", "Ensayo"), setlist\_id, created\_by | Un día puede tener varios eventos |
| `comments` | id, target\_type (`song`/`setlist`/`day`/`team`), target\_id, user\_id, body, created\_at, edited\_at, deleted\_at | Una sola tabla para todos los chats (`team` = chat general del equipo, `target_id = 'general'`) |
| `announcements` | id, title, body, pinned, created\_by, created\_at |  |
| `announcement_reads` | user\_id, announcement\_id, read\_at | Calcula "no leídos" → brillo del ícono |
| `app_settings` | key, value | `master_password_hash`, `master_password_must_change` |
| `audit_log` | id, actor\_id, action, target, created\_at | Quién elevó, deshabilitó o borró qué |

**Dispositivo (SQLite con drift)**

- `local_notes`: id, user\_id, username, target\_type, target\_id, body, created\_at. Llevan el identificador del usuario que las escribió (útil si dos personas comparten un teléfono).
- Tablas de caché: copia de `songs`, `setlists`, `setlist_items`, `calendar_events` con `synced_at`.
- `outbox`: comentarios escritos sin señal, pendientes de enviar.

## 5. Usuarios, roles y Master Password

**Registro y perfil (todos)**

- Registro abierto: ID (username), nombre, contraseña y avatar.
- En Perfil se puede cambiar ID (con verificación de que esté libre), nombre, contraseña (pidiendo la actual) y avatar.
- **Avatares predefinidos**: un set de unos 24 íconos incluidos en la app (guitarra, piano, micrófono, batería, bajo, violín, paloma, cruz, nota musical… en varios colores). En el servidor solo se guarda `avatar_key` (p. ej. `guitar_blue`): cero almacenamiento de imágenes.

**Elevación a admin**

1. En Ajustes → *Administración*, el usuario escribe la Master Password.
2. La API compara contra el hash guardado en `app_settings`. Si coincide, `role = admin` y se registra en `audit_log`.
3. **Primer uso:** el valor inicial es exactamente `Master Password` (se siembra hasheado al crear la base). Mientras `master_password_must_change = true`, la app obliga a definir una nueva Master Password inmediatamente después de elevar.
4. Límite de 5 intentos cada 15 minutos por usuario e IP.

**Reglas de seguridad**

- Las contraseñas nunca se pueden ver: ni usuarios ni admins. Solo se guardan hashes argon2.
- Un admin puede deshabilitar, eliminar o quitar el rol admin a otros usuarios; nunca puede quedarse la app sin al menos un admin activo.
- Eliminar usuario = borrado suave; sus comentarios quedan como "Usuario eliminado".

| Acción | Usuario | Admin |
| --- | --- | --- |
| Ver alabanzas, setlists, calendario, comunicados | ✓ | ✓ |
| Cambiar tono en su vista personal | ✓ | ✓ |
| Comentar (nube) y notas locales | ✓ | ✓ |
| Editar su propio perfil | ✓ | ✓ |
| Agregar, editar o quitar alabanzas | — | ✓ |
| Crear setlists y asignarlos a días con tonalidad | — | ✓ |
| Publicar comunicados | — | ✓ |
| Borrar comentarios ajenos | — | ✓ |
| Deshabilitar o eliminar usuarios; quitar admin | — | ✓ |
| Cambiar la Master Password | — | ✓ |

## 6. Pantallas y navegación

**Barra inferior con 5 pestañas:** Inicio · Setlists · Calendario · Comunicados (brilla con no leídos) · Perfil.

| Pantalla | Contenido |
| --- | --- |
| Login / Registro | Logo idp, ID y contraseña; selector de avatar al registrarse |
| Inicio | Encabezado con logo idp; tarjeta "Próximo servicio"; buscador y lista de **todas** las alabanzas (filtros por etiqueta y tono); botón "+" solo para admin |
| Alabanza | Letra con acordes; selector de tono (− / + y chips de tonos); tamaño de letra; modo escenario; pestañas **Chat** (nube) y **Mis notas** (local) |
| Setlists | Lista con chip de fecha ("📅 dom 14 dic") si viene del calendario; botón "Ver en calendario" |
| Detalle de setlist | Alabanzas en orden con su tono asignado; reordenar (admin); modo presentación deslizando entre canciones; comentarios del setlist |
| Calendario | Vista mensual con punto en días que tienen setlist; al tocar un día, hoja inferior con sus eventos, setlist y comentarios del día; admin: "Asignar setlist" |
| Comunicados | Lista con no leídos resaltados; "Nuevo comunicado" (admin) |
| Perfil / Ajustes | Avatar, nombre, ID, contraseña, tema; sección Administración |
| Panel admin | Usuarios (deshabilitar, eliminar, quitar admin), cambiar Master Password, papelera de alabanzas |

**Reglas mobile-first (obligatorias en cada pantalla)**

- **Edge-to-edge**: las apps que apuntan a Android 15 (SDK 35) se dibujan bajo las barras del sistema. Envolver todo en `SafeArea` o leer `MediaQuery.viewPadding`, y habilitar `layoutInDisplayCutoutMode = shortEdges` para notch y cámara perforada.
- Respetar la barra de gestos inferior y el teclado (`viewInsets`) en el chat.
- Objetivos táctiles de al menos 48 dp; acciones principales al alcance del pulgar.
- Tamaños: compacto (< 360 dp), estándar (360–600 dp) y tablet (> 600 dp con vista de dos paneles: lista + detalle).
- Respetar el tamaño de texto del sistema (probar con escala 1.3×).
- Modo escenario: pantalla siempre encendida (`wakelock_plus`), horizontal permitido.
- Matriz de prueba mínima: 720×1280, 1080×2400 con cámara perforada y una tablet.

**Logo**: el logo idp que adjuntes va en `apps/mobile/assets/branding/` y se usa también para el ícono de la app y la pantalla de inicio (`flutter_launcher_icons`, `flutter_native_splash`).

## 7. Funciones clave

### Acordes y transposición

- Las alabanzas se guardan en formato **ChordPro**: `[G]Cuán grande es [D]Él`, con secciones `{start_of_chorus}`. La app lo convierte en acordes encima de la letra.
- Motor de transposición en 12 semitonos que respeta: sostenidos o bemoles según el tono destino (F, Bb, Eb… usan bemoles), acordes con bajo (`D/F#`), extensiones (`Cmaj7`, `Dsus4`, `Em7b5`) y tonos menores.
- **Tres niveles de tono**: el original de la alabanza → el asignado en el setlist o día (lo fija el admin) → el ajuste personal del músico (solo en su teléfono). La cabecera muestra, por ejemplo, "Tono: A (original G, +2)".
- Debe ir cubierto por pruebas unitarias extensas: es el corazón de la app.

### Comentarios

- **Nube**: cada alabanza, setlist y día tiene su propio hilo, con avatar, ID del autor y fecha. Llegan en tiempo real; paginados. El autor edita o borra los suyos; el admin puede borrar cualquiera.
- **Locales ("Mis notas")**: guardados solo en el teléfono, con el ID del usuario que las escribió; nunca se suben.
- Sin señal: el comentario queda en `outbox` y se envía al recuperar conexión.

### Calendario ↔ Setlists

1. El admin toca un día → "Asignar setlist" → crea uno nuevo o elige uno existente.
2. Agrega alabanzas de la biblioteca y fija la tonalidad de cada una.
3. Al guardar, el setlist aparece automáticamente en la pestaña Setlists con el chip de su fecha.
4. Desde el setlist, "Ver en calendario" abre ese día; desde el día se abre el setlist. El vínculo es de ida y vuelta.
5. Se puede duplicar un setlist a otra fecha.

### Comunicados

- El admin publica; la app consulta el conteo de no leídos al abrir y periódicamente.
- Con no leídos > 0, el ícono de Comunicados **brilla** (animación de pulso suave) y muestra el número; se apaga al leerlos.
- Opcional: notificación push con FCM.

### Modo sin conexión

- Lectura completa de alabanzas y de los setlists de las próximas semanas desde la caché; sincronización por deltas (`/sync?since=`).

## 8. API REST (prefijo `/api/v1`)

| Módulo | Endpoints |
| --- | --- |
| Auth | `POST /auth/register` · `POST /auth/login` · `POST /auth/refresh` · `POST /auth/logout` |
| Mi cuenta | `GET /me` · `PATCH /me` (ID, nombre, avatar) · `PATCH /me/password` · `POST /me/elevate` (Master Password) |
| Usuarios (admin) | `GET /users` · `PATCH /users/:id/status` · `PATCH /users/:id/role` · `DELETE /users/:id` |
| Admin | `PATCH /admin/master-password` · `GET /admin/audit` |
| Alabanzas | `GET /songs?q=&tag=` · `GET /songs/:id` · `POST /songs` · `PATCH /songs/:id` · `DELETE /songs/:id` (escritura solo admin) |
| Setlists | `GET /setlists` · `GET /setlists/:id` · `POST /setlists` · `PATCH /setlists/:id` · `PUT /setlists/:id/items` · `DELETE /setlists/:id` |
| Calendario | `GET /calendar?from=&to=` · `POST /calendar/events` · `PATCH /calendar/events/:id` · `DELETE /calendar/events/:id` |
| Comentarios | `GET /comments?targetType=&targetId=&cursor=` · `POST /comments` · `PATCH /comments/:id` · `DELETE /comments/:id` · `GET /stream` (SSE) |
| Comunicados | `GET /announcements` · `GET /announcements/unread-count` · `POST /announcements` (admin) · `POST /announcements/:id/read` |
| Sistema | `GET /health` · `GET /health/live` (chequeo de Render, sin base) · `GET /sync?since=` |

Todas las respuestas de error con el mismo formato `{ code, message }` en español; validación con DTOs; documentación automática con Swagger en `/docs`.

## 9. Aportes: funciones extra sugeridas

**Para la versión 1 (alto valor, bajo costo)**

- **Modo escenario**: pantalla encendida, letra grande, deslizar entre canciones del setlist y auto-scroll con velocidad ajustable.
- **Vista solo letra** para cantantes y **vista con acordes** para músicos.
- **Importador inteligente**: pegar una alabanza con acordes "encima de la letra" (como se copian de internet) y convertirla automáticamente a ChordPro.
- **Historial por alabanza**: última vez que se tocó y en qué tono, para no repetir y recordar tonos que funcionaron.
- **Favoritos** y búsqueda por fragmento de letra.
- **Aviso de nueva versión**: la app consulta el último release de GitHub y muestra "Hay una actualización" con enlace al APK.

**Para versiones siguientes**

- **Líder sincronizado**: el director cambia de canción y los teléfonos del equipo lo siguen en tiempo real.
- Asignación de músicos por servicio (voz, guitarra, teclado…) con confirmación de asistencia.
- Números Nashville y sugerencia de capo.
- Exportar setlist a PDF o compartirlo por WhatsApp.
- Recordatorio local el día antes del servicio.

## 10. Fases de desarrollo

Cada fase termina con pruebas verdes, un commit etiquetado y una revisión tuya antes de seguir.

| Fase | Entregable | Criterio de aceptación |
| --- | --- | --- |
| 0. Cimientos | Monorepo, `render.yaml`, workflows de CI, `GET /health`, app Flutter vacía con tema y navegación | Un push a `main` despliega la API; Actions genera un APK de prueba |
| 1. Backend núcleo | Auth, usuarios, elevación con Master Password, CRUD de alabanzas, migraciones Prisma, semilla | Pruebas e2e de auth y permisos pasan |
| 2. App base | Login/registro, perfil, avatares, safe areas, modo oscuro, cliente HTTP con refresh de token | Funciona en las 3 resoluciones de prueba sin recortes por notch |
| 3. Alabanzas | Lista, buscador, visor ChordPro, motor de transposición, notas locales, editor para admin | 100 % de pruebas del transpositor; alabanza creada en la app visible en otro teléfono |
| 4. Setlists y calendario | CRUD de setlists, calendario mensual, asignación con tono, vínculo de ida y vuelta | Setlist creado desde un día aparece en Setlists con su fecha |
| 5. Comunicación | Chats por alabanza/setlist/día (SSE), comunicados con brillo, outbox sin conexión | Dos teléfonos ven el mismo mensaje sin recargar |
| 6. Administración | Panel de usuarios, papelera, auditoría, cambio de Master Password | Usuario deshabilitado pierde la sesión de inmediato |
| 7. Offline y pulido | Caché, sync por deltas, accesibilidad, rendimiento, modo escenario | Abre y muestra el próximo setlist en modo avión |
| 8. Lanzamiento | APK firmado, release `v1.0.0`, aviso de actualización, piloto con el equipo | El equipo instala desde GitHub Releases y usa la app un domingo real |

## 11. CI/CD, releases y despliegue

**Estructura del repositorio**

```
idp-san-blas/
├── apps/mobile/            # Flutter
├── services/api/           # NestJS + Prisma
├── docs/                   # PLAN.md (este documento), PROGRESS.md, QUESTIONS.md, INSTALACION.md
├── .github/workflows/
│   ├── api-ci.yml          # lint + tests de la API
│   ├── mobile-ci.yml       # flutter analyze + tests + APK de prueba
│   ├── release.yml         # tag v* → APK firmado → GitHub Release
│   └── db-backup.yml       # pg_dump diario, cifrado
├── render.yaml             # Blueprint de Render
└── AGENTS.md / CLAUDE.md   # reglas para el agente
```

**Flujo**

1. Cada Pull Request corre `api-ci` o `mobile-ci` según la carpeta que toque.
2. Merge a `main` → Render redespliega la API; antes de arrancar corre `prisma migrate deploy`.
3. Tag `v1.2.0` → `release.yml` compila el APK de release firmado con el keystore guardado en GitHub Secrets (base64) y crea el Release con el APK adjunto y changelog. "Run workflow" hace un ensayo sin publicar. Pasos en `docs/INSTALACION.md`.
4. Versión de la app: el tag fija `version` (y `APP_VERSION`, que usa el aviso de actualización) y el número de ejecución fija el build number.

**Secretos**

- GitHub: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`; `DATABASE_URL` (URL directa de Neon) y `BACKUP_PASSPHRASE` para los respaldos cifrados (ver `docs/RESPALDOS.md`).
- Render: `DATABASE_URL` (URL directa de Neon, ver `docs/MIGRACION-NEON.md`), `JWT_SECRET`, `JWT_REFRESH_SECRET`, `CORS_ORIGIN`.
- La Master Password inicial no se guarda como secreto en texto: la semilla la hashea una sola vez.

## 12. Riesgos y consideraciones

| Riesgo | Impacto | Mitigación |
| --- | --- | --- |
| El servicio web gratuito de Render se duerme tras 15 minutos sin tráfico y tarda cerca de un minuto en despertar | El primer usuario del domingo espera | Pantalla "Conectando con el servidor…", caché local para leer de inmediato; evaluar plan de pago para la API |
| Borrado o cambio accidental de datos: el plan gratuito de Neon solo permite volver atrás 6 horas (la base de Render, que expiraba a los 30 días, ya no se usa) | Pérdida de datos | Respaldo diario cifrado con `db-backup.yml`, 30 días de copias (ver `docs/RESPALDOS.md`) |
| El disco de Render es efímero: archivos subidos se pierden al reiniciar | Fotos o adjuntos desaparecen | Ya resuelto: avatares predefinidos y logo dentro de la app |
| Conexiones en tiempo real se cortan cuando el servidor se duerme | Chat no llega | SSE con reconexión automática + polling cada 30 s de respaldo |
| Instalación de APK fuera de Play Store | Android pide permitir "fuentes desconocidas"; Play Protect puede advertir | Guía de instalación de una página; considerar Play Store más adelante |
| Master Password conocida por todos al inicio | Cualquiera podría volverse admin | Cambio obligatorio en el primer uso; límite de intentos; auditoría |
| Letras con derechos de autor | Uso fuera de la iglesia | Mantener la app privada (requiere cuenta); revisar si la iglesia tiene licencia de uso de letras |

## 13. Prompts para el agente

Exporta este documento como Markdown y guárdalo en `docs/PLAN.md` del repositorio. Luego usa este prompt maestro (sirve para Claude Opus o Antigravity):

```
Eres un ingeniero senior full-stack. Vas a construir "idp San Blas", una app Android de acordes para el equipo de alabanza de una iglesia.

Antes de escribir código, lee docs/PLAN.md completo. Reglas:
- Monorepo: apps/mobile (Flutter, Riverpod, go_router, drift, dio) y services/api (NestJS, Prisma, PostgreSQL).
- Trabaja UNA fase a la vez, en el orden de la sección 10. Al terminar cada fase: pruebas en verde, actualiza docs/PROGRESS.md, haz commit con mensaje convencional y detente para que yo revise.
- No inventes requisitos. Si algo es ambiguo, anótalo en docs/QUESTIONS.md y elige la opción más simple.
- Toda la interfaz en español. Mobile-first: SafeArea e insets en todas las pantallas (notch, cámara perforada, barra de gestos, teclado), objetivos táctiles de 48 dp o más, modo oscuro por defecto.
- Contraseñas solo como hash argon2. La Master Password inicial es exactamente "Master Password": siémbrala hasheada y obliga a cambiarla en el primer uso.
- Nada de subida de archivos al servidor: los avatares son íconos predefinidos en assets y se guarda solo avatar_key.
- El logo está en apps/mobile/assets/branding/logo_idp.png.

Empieza por la Fase 0.
```

**Prompts cortos por fase** (después de revisar la anterior):

- *Fase 3*: "Implementa la Fase 3. Empieza por el motor de transposición como paquete Dart puro con pruebas para sostenidos/bemoles, acordes con bajo, extensiones y tonos menores; después el visor ChordPro y la pantalla de alabanza."
- *Fase 4*: "Implementa la Fase 4. Un setlist creado desde un día del calendario debe guardarse con source='calendar' y aparecer en Setlists con su fecha; incluye la navegación de ida y vuelta."
- *Fase 5*: "Implementa la Fase 5 con SSE y reconexión exponencial; los comentarios escritos sin conexión van a la tabla outbox. El ícono de Comunicados pulsa mientras unread-count > 0."

**Archivo `AGENTS.md` / `CLAUDE.md` sugerido**: comandos para correr pruebas (`npm test` en la API, `flutter test` en la app), convenciones de nombres, y la regla "nunca hagas push directo a main; abre un PR".
