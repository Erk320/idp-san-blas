# Progreso

## Fase 0 — Cimientos (completa)

- [x] Monorepo: `apps/mobile`, `services/api`, `docs`, `.github/workflows`
- [x] `render.yaml` (API web + Postgres, plan gratuito por ahora)
- [x] API NestJS: prefijo `/api/v1`, `GET /health` (con chequeo de base de datos), Swagger en `/docs`, filtro de errores `{ code, message }`
- [x] Esquema Prisma completo (sección 4) + migración inicial + semilla de Master Password
- [x] App Flutter: tema oscuro, go_router con 5 pestañas, pantallas vacías con `SafeArea`
- [x] Workflows: `api-ci`, `mobile-ci`, `release`, `db-backup`
- [x] Verificar: push a `main` despliega la API en Render (`https://idp-san-blas-api.onrender.com`)
- [x] Verificar: `api-ci` en verde (lint, unitarias, migración, semilla, e2e con Postgres, build)
- [x] Verificar: `mobile-ci` en verde y genera el APK de prueba (artefacto `idp-san-blas-debug-apk`)

Notas:
- Flutter no está instalado en la PC de desarrollo; la carpeta `android/` se genera en CI con `flutter create`. Al instalar Flutter, generarla localmente y commitearla (quitarla de `.gitignore`).

## Fase 1 — Backend núcleo (completa, desplegada en Render)

- [x] Auth: `POST /auth/register`, `/login`, `/refresh` (rota el par), `/logout`; JWT access 15 min + refresh 30 días; argon2id
- [x] Guard global: todo requiere sesión salvo `health`, `register`, `login`, `refresh`; `@Roles('admin')` para escritura
- [x] La sesión se valida contra la base en cada petición (`token_version`, estado, borrado): deshabilitar, eliminar, cambiar contraseña o cerrar sesión corta los tokens al instante
- [x] Mi cuenta: `GET/PATCH /me`, `PATCH /me/password`, `POST /me/elevate` (5 intentos / 15 min por usuario y por IP; auditoría; `mustChangeMasterPassword`)
- [x] Usuarios (admin): listar, deshabilitar/habilitar, quitar admin, eliminar (borrado suave); nunca queda la app sin admin activo
- [x] Admin: `PATCH /admin/master-password`, `GET /admin/audit` (paginado por cursor)
- [x] Alabanzas: `GET /songs?q=&tag=&key=`, `GET /songs/:id`, `POST`, `PATCH`, `DELETE` (papelera); validación de tonalidad, compás, etiquetas
- [x] Errores `{ code, message }` en español con códigos estables
- [x] Pruebas: unitarias (health, limitador) + e2e de auth, permisos, Master Password, usuarios, alabanzas y límite de intentos

## Fase 2 — App base (completa)

- [x] Cliente HTTP (dio) con access token automático y renovación con refresh token ante 401 (una sola renovación aunque fallen varias peticiones a la vez); cuenta deshabilitada o refresh rechazado → vuelve al login
- [x] Tokens en almacenamiento seguro (Android Keystore); usuario en caché para entrar sin señal
- [x] Pantalla "Conectando con el servidor…" mientras despierta Render (tiempos de espera de 70 s)
- [x] Login y registro con validación igual a la API y errores en español; selector de 24 avatares
- [x] Perfil: nombre, ID, avatar, contraseña, tema (oscuro por defecto / claro / sistema), cerrar sesión
- [x] Administración: elevar con Master Password; si es la inicial, pantalla obligatoria para cambiarla (no se puede salir); cambio voluntario para admins
- [x] Router con redirecciones según la sesión (carga → login → pestañas)
- [x] Android: permiso de Internet, nombre "idp San Blas" y `layoutInDisplayCutoutMode = shortEdges` (`tool/configure_android.sh`)
- [x] Pruebas: interceptor de refresh, redirecciones, validaciones, avatares, flujos de login/registro/perfil/elevación y **matriz de pantallas** (720×1280, 1080×2400 con cámara perforada, tablet) con letra 1.3× sin desbordes ni contenido bajo el notch

## Fase 3 — Alabanzas (completa)

- [x] Motor de transposición como paquete Dart puro (`apps/mobile/packages/chords`): sostenidos/bemoles según el tono destino (C y Am mixtos: Bb y F#), acordes con bajo, extensiones, tonos menores; **100 % de líneas cubiertas** por pruebas
- [x] Parser ChordPro (secciones, comentarios, `{chorus}`, tablaturas) e importador de "acordes encima de la letra"
- [x] API: búsqueda por fragmento de letra sin tildes y aunque un acorde parta la palabra (columna `search_text`, migración con relleno)
- [x] Inicio: buscador (con espera de 350 ms, busca en el servidor), chips de etiqueta y tono, lista con tono original, arrastrar para recargar, botón "+" solo admin
- [x] Alabanza: acordes sobre la letra sin partir palabras al saltar de renglón, coro resaltado, cabecera "Tono: A (original G, +2)", − / + y chips de tonos, tamaño de letra y vista solo letra (se recuerdan en el teléfono)
- [x] Tono personal por usuario y alabanza guardado en SQLite (drift)
- [x] Mis notas: privadas en SQLite (`local_notes` con usuario), agregar, editar y borrar
- [x] Editor (admin): crear, editar y quitar (papelera); importar acordes sobre la letra; vista previa; validación igual a la API; aviso al salir con cambios
- [x] CI: pruebas del paquete `chords` y verificación de que el código generado de drift está al día
- [x] Pruebas: widget de lista, búsqueda, filtros, visor, tono personal, notas, editor, permisos y matriz de pantallas
- [x] Verificado en teléfonos: alabanza creada en un teléfono visible en otro (criterio de la fase)
- [x] Logo "Alabanza San Blas": encabezado, login, ícono de la app y pantalla de inicio; firma "by Ker320" en Perfil

Pendiente de otras fases: tarjeta "Próximo servicio" (Fase 4), pestaña Chat (Fase 5), modo escenario y caché sin señal (Fase 7).

## Fase 4 — Setlists y calendario (completa)

- [x] API Setlists: listar (con sus fechas), ver, crear (desde un día: `source = calendar`), renombrar, reemplazar alabanzas/orden/tonos/notas, duplicar a otra fecha, borrar
- [x] API Calendario: eventos por rango (`from`/`to`, máx. un año), crear, editar (asignar o quitar setlist), borrar; fechas `AAAA-MM-DD` sin zona horaria
- [x] Pestaña Setlists: próximos primero, chip de fecha ("📅 dom 13 dic"), "+" para admin
- [x] Detalle: alabanzas en orden con tono asignado (y original), notas, "Ver en calendario"
- [x] Editor (admin): agregar desde la biblioteca con buscador, arrastrar para ordenar, tono por alabanza, nota, quitar; aviso al salir con cambios
- [x] Tocar: deslizar entre alabanzas; tres niveles de tono (original → asignado → ajuste personal)
- [x] Calendario mensual (lunes a domingo) con punto lleno (con setlist) o hueco (sin setlist); hoja del día con sus eventos; admin: "Asignar setlist" (nuevo, existente o ninguno), cambiar/quitar setlist, renombrar y borrar eventos
- [x] Vínculo de ida y vuelta: setlist → día del calendario → setlist
- [x] Inicio: tarjeta "Próximo servicio" (abre el setlist o el día)
- [x] Pruebas: e2e de la API (criterio de la fase, permisos, validaciones, duplicar, borrar) y widget (flujo del criterio, editor, calendario, tocar, matriz de pantallas)
- [x] Verificado en teléfonos: setlist creado desde un día aparece en Setlists con su fecha (criterio de la fase)
- [x] Logo vectorial en el color del tema; recuperación de la Master Password con `RESET_MASTER_PASSWORD`

## Fase 5 — Comunicación (completa)

- [x] API Comentarios: `GET /comments` (paginado con cursor), `POST` (con `clientId` para reenvíos sin duplicar), `PATCH` (autor), `DELETE` (autor o admin, auditado)
- [x] API Comunicados: lista con leído/no leído, `unread-count`, publicar (admin), marcar leído
- [x] `GET /stream` (SSE): eventos `comment` y `announcement`, `ready` al conectar, `ping` cada 25 s
- [x] App: chat por alabanza (pestaña Chat), por setlist y por día (pantalla completa), en vivo
- [x] Reconexión exponencial (1 s → 30 s) y polling cada 30 s mientras no hay conexión en vivo
- [x] Outbox sin conexión (SQLite): pendientes visibles, se envían al reconectar; rechazados con Reintentar/Descartar
- [x] Comunicados: no leídos resaltados, se marcan al abrirlos o con "Marcar todo"; "Nuevo comunicado" (admin, con fijado)
- [x] Ícono de Comunicados con número y pulso mientras haya no leídos
- [x] Avatares: dibujos propios de instrumentos (guitarra, piano, micrófono, batería, bajo, violín) más paloma, cruz y nota
- [x] Pruebas: e2e (dos clientes reciben el mismo comentario por SSE, permisos, outbox, comunicados) y widget (chat en vivo, outbox, reconexión, comunicados, matriz de pantallas con teclado abierto)
- [x] Verificado en teléfonos: dos teléfonos ven el mismo mensaje sin recargar (criterio de la fase)

## Fase 6 — Administración (completa)

- [x] Aprobación de cuentas nuevas: se registran como pendientes (`status = pending`) y no ven nada del equipo (`403 CUENTA_PENDIENTE`) hasta que un admin las apruebe; con la Master Password quedan aprobadas y admin (así entra el primer usuario)
- [x] API: papelera de alabanzas (`GET /songs/trash`, `POST /songs/:id/restore`), auditoría con nombres legibles (`targetLabel`) y nuevas acciones `user.approve` y `song.restore`
- [x] Sesión en vivo: al aprobar, deshabilitar, quitar admin o eliminar una cuenta, la API envía el evento `session` a ese usuario y cierra su stream; su app revalida y, si ya no tiene acceso, vuelve al login (criterio de la fase); los admins reciben `users` para actualizar la lista
- [x] App: pantalla "Tu cuenta espera la aprobación" (Revisar de nuevo, Master Password, Cerrar sesión) que entra sola al ser aprobada
- [x] Panel de administración (Perfil): Usuarios (pendientes primero con Aprobar/Rechazar; Deshabilitar/Habilitar, Quitar admin, Eliminar con confirmación), Papelera (Restaurar), Auditoría ("Ver más") y Cambiar Master Password; aviso con el número de cuentas pendientes
- [x] Pruebas: e2e (pendiente sin acceso, aviso a admins, aprobación en vivo, deshabilitado pierde la sesión y el stream, quitar admin, papelera, auditoría) y widget (flujo pendiente, sesión revocada en vivo, usuarios, papelera, auditoría, redirecciones, matriz de pantallas)
- [x] Agregado: mensajes sin leer en los chats de setlists (como Comunicados): número con pulso en la pestaña Setlists, en cada setlist de la lista y en su ícono de chat; se apagan al abrir el chat (`GET /comments/unread`, `POST /comments/read`)
- [x] Agregado: restablecer contraseña con código de un solo uso. El usuario pide ayuda desde "¿Olvidaste tu contraseña?" (los admins lo ven en vivo en Usuarios) o un admin lo inicia desde el menú del usuario; el código (`XXX-XXX`, 24 h, 5 intentos) cierra sus sesiones y se entrega en persona; con ID + código + contraseña nueva entra directo
- [x] Verificado en teléfonos: usuario deshabilitado pierde la sesión de inmediato (criterio de la fase), aprobación de cuentas, avisos de chat y restablecer contraseña en sus dos variantes

## Fase 7 — Offline y pulido (completa)

- [x] API `GET /sync?since=`: alabanzas, setlists (con sus alabanzas) y eventos cambiados desde la última vez, más los IDs borrados (tabla `sync_deletions`); 5 s de margen para no perder cambios simultáneos; evento en vivo `sync` tras cada cambio
- [x] App: caché en SQLite (drift) de toda la biblioteca, setlists y calendario; se abre al instante con lo guardado y se pone al día por deltas al abrir, al reconectar y al recibir `sync`
- [x] Búsqueda de alabanzas local (sin tildes, aunque un acorde parta la palabra), igual que el servidor
- [x] Aviso "Sin conexión: mostrando lo guardado (actualizado …)" con Reintentar sobre la barra de navegación; la caché se borra al cerrar sesión
- [x] Modo escenario: desde una alabanza (🎞 en la barra) o activándolo al tocar un setlist (se recuerda); pantalla completa y siempre encendida (`wakelock_plus`), horizontal permitido, letra grande (A− / A+), auto-scroll con velocidad 1–10 que se pausa al tocar la letra y se detiene al final
- [x] Tocar un setlist mantiene la pantalla encendida y cubre la barra de navegación
- [x] Tabletas (lado corto > 600 dp): lista y detalle lado a lado en Inicio y Setlists, con el elegido resaltado; un teléfono en horizontal sigue con una columna
- [x] Accesibilidad: pruebas con las pautas de Flutter (objetivos táctiles ≥ 48 dp, botones con nombre para TalkBack, contraste de texto) en login, registro, inicio, alabanza, escenario, setlists, detalle, tocar, calendario, comunicados y perfil
- [x] Rendimiento: listas perezosas (`ListView.builder`), búsqueda y relaciones en memoria sin red, una sola petición `/sync` pequeña en lugar de recargar cada pantalla
- [x] Pruebas: e2e de `/sync` (completo, deltas, borrados, evento en vivo, permisos) y widget (criterio en modo avión, volver la señal, auto-scroll, pantalla encendida, horizontal, tableta, accesibilidad)
- [x] Base de datos en Neon (Postgres 18, plan gratuito que no vence) en lugar de la base gratuita de Render; se empezó de cero sin copiar los datos de prueba; verificado en teléfonos (`docs/MIGRACION-NEON.md`)
- [x] Verificado en teléfonos: abre y muestra el próximo setlist en modo avión (criterio de la fase), modo escenario y reconexión automática
- [x] Ajustes tras la prueba: con la cuenta guardada la app abre al instante con lo guardado y despierta al servidor en segundo plano (antes esperaba hasta ~1 min con señal); "Escuchar referencia" en la alabanza abre el enlace de referencia (YouTube, etc.)
- [x] Agregado: chat general del equipo, botón flotante en Inicio con aviso de no leídos (`targetType = team`, `targetId = general`)
- [x] Verificado en teléfonos: inicio instantáneo con el servidor dormido, enlace de referencia y chat del equipo

## Fase 8 — Lanzamiento (en revisión)

- [x] Llave de firma del equipo creada fuera del repositorio y guardada en los secretos de GitHub (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`)
- [x] `release.yml`: tag `vX.Y.Z` → APK firmado con la llave del equipo → GitHub Release; falla si falta un secreto o el tag no es `vX.Y.Z`; "Run workflow" hace un ensayo (compila y firma sin publicar, APK como artefacto)
- [x] Aviso de actualización: al abrir, la app consulta el último release de GitHub y muestra "Hay una actualización" en Inicio (Descargar / Más tarde); sin conexión no avisa; las compilaciones de prueba no consultan
- [x] Versión instalada al final de Perfil ("Versión 1.0.0" o "Versión de prueba")
- [x] Guía de instalación de una página para el equipo y para publicar versiones (`docs/INSTALACION.md`)
- [x] Pruebas: versiones, lectura del release de GitHub, aviso (nueva, al día, sin conexión, compilación de prueba, Más tarde, Descargar) y versión en Perfil
- [x] Ensayo del workflow `release` en verde (llave de firma comprobada); el APK del ensayo probado en un teléfono muestra "Versión 1.0.0"
- [x] Release `v1.0.0` publicado (15 dic 2026): https://github.com/Erk320/idp-san-blas/releases/tag/v1.0.0, APK firmado `idp-san-blas-v1.0.0.apk`
- [x] Respaldo diario cifrado de la base de Neon (`db-backup.yml`, guía en `docs/RESPALDOS.md`); ensayado en GitHub con una base de prueba: respaldar, cifrar, descifrar y restaurar deja una base idéntica
- [x] Respaldos activos: secretos en GitHub y primer respaldo real de Neon, cifrado (26 dic 2026); si falta un secreto el workflow falla en lugar de omitir el respaldo
- [ ] Piloto: el equipo instala desde GitHub Releases y usa la app un domingo real (criterio de la fase)
