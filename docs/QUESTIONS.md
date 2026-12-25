# Preguntas abiertas

| # | Pregunta | Decisión provisional |
| --- | --- | --- |
| 1 | ¿Plan de Postgres en Render? | Gratuito durante el desarrollo; pasar a pago (o a otro proveedor) antes del piloto, porque la base gratuita se borra a los 30 días. |
| 2 | ¿`android/` versionado? | Sí: desde la Fase 3 se commitea (`flutter create` local). |
| 3 | Flutter stable depreca `package:flutter/material.dart` → `package:material_ui` | Se ignora `deprecated_member_use` en `analysis_options.yaml`; migrar cuando las dependencias (go_router, etc.) lo hagan. |
| 4 | ¿Qué hace `POST /auth/logout`? | Sube `token_version`: cierra la sesión en **todos** los dispositivos del usuario (no hay tabla de refresh tokens). |
| 5 | ¿Límite de intentos en el login? | Sí, además del de Master Password: 10 intentos fallidos / 15 min por ID y por IP (en memoria; una sola instancia). |
| 6 | ¿`PATCH /users/:id/role` puede ascender? | No: solo `role: "user"` (quitar admin). Para ser admin se usa la Master Password. |
| 7 | ¿Qué pasa con el ID (username) de un usuario eliminado? | Se libera (se renombra a `eliminado_<uuid>`) para que pueda reutilizarse; la fila se conserva para los comentarios. |
| 8 | ¿Set de avatares? | 8 íconos (guitar, piano, mic, drums, bass, dove, cross, note) × 3 colores (blue, green, orange) = 24 claves `icono_color`. Ver `services/api/src/common/avatars.ts`. |
| 9 | ¿Filtro por tono en `GET /songs`? | Se agregó `key=` (tono original), porque Inicio filtra por etiqueta y tono. |
| 10 | ¿URL de la API en la app? | Por defecto `https://idp-san-blas-api.onrender.com/api/v1`; se cambia al compilar con `--dart-define=API_BASE_URL=...`. |
| 11 | ¿Íconos de los avatares? | **Hecho en la Fase 5:** dibujos propios (SVG en la app) de guitarra, piano, micrófono, batería, bajo y violín, más paloma, cruz y nota: 9 × 3 colores = 27 avatares (el plan dice "unos 24"). El saxofón queda fuera. Las claves existentes no cambian. |
| 12 | ¿Qué pasa si la app abre sin señal? | Entra con el último usuario guardado; las acciones que necesitan servidor muestran "No se pudo conectar…". La caché de datos llega en la Fase 7. |
| 13 | ¿Cómo se busca por fragmento de letra? | La API guarda `search_text` (título, autor y letra sin acordes, sin tildes, en minúsculas) y busca por subcadena. "corazon" encuentra "cora[C]zón". |
| 14 | ¿El tono personal es relativo a qué? | Semitonos por usuario y alabanza, en el teléfono, que se suman al tono base: el original en la biblioteca o el asignado en el setlist. Ej.: asignado A, ajuste +1 → "Tono: Bb (asignado A, +1; original G)". |
| 15 | ¿Tamaño de letra y "solo letra" son por alabanza? | No: preferencias globales del teléfono (se aplican a todas las alabanzas). |
| 16 | ¿Pestañas de la pantalla de alabanza? | "Alabanza" y "Mis notas" en la Fase 3; "Chat" se agrega en la Fase 5. |
| 17 | ¿El importador de acordes y la búsqueda por letra (sección 9, mejoras) entran en la Fase 3? | Sí, porque el editor y el buscador los necesitan. Favoritos e historial por alabanza quedan para después. |
| 18 | ¿El editor exige letra? | Sí: la app no deja guardar una alabanza sin letra (la API acepta texto vacío). |
| 19 | ¿Cómo se duplica un setlist a otra fecha? | `POST /setlists/:id/duplicate` con `{ event: { date, title } }` (no estaba en la sección 8): copia alabanzas, tonos y notas en un setlist nuevo con `source = calendar`. |
| 20 | ¿Cómo se crea un setlist desde un día? | En una sola petición: `POST /setlists` con `event: { date, title }` (crea el evento) o `eventId` (evento existente). Así nunca queda un setlist sin su día si algo falla. |
| 21 | ¿Qué pasa al borrar un setlist o un evento? | Setlist: se borra (sin papelera) y sus días quedan "Sin setlist". Evento: se borra y el setlist sigue en la pestaña Setlists. |
| 22 | ¿Qué tonos se pueden asignar en un setlist? | Solo del mismo modo que la alabanza (mayor o menor). |
| 23 | ¿Alabanzas quitadas de la biblioteca dentro de un setlist? | Siguen en el setlist, tachadas y sin poder abrirse; no se pueden agregar a setlists nuevos. |
| 24 | ¿Título sugerido del evento? | "Culto dominical" si es domingo; "Culto" los demás días. Se puede cambiar. |
| 25 | ¿Modo presentación y modo escenario? | Fase 4: deslizar entre las alabanzas del setlist con su tono. Pantalla siempre encendida, horizontal y auto-scroll quedan para el modo escenario (Fase 7). |
| 26 | ¿Vista de dos paneles en tablet? | Queda para la Fase 7 (pulido); por ahora las pantallas se adaptan al ancho sin desbordes. |
| 27 | ¿Comentarios del setlist y del día? | Fase 5 (chats en tiempo real). |
| 28 | ¿Dónde están los chats? | Alabanza: pestaña "Chat" (entre la letra y "Mis notas"). Setlist: botón 💬 en la barra superior. Día: "Comentarios del día" en la hoja del día. Setlist y día abren el chat a pantalla completa para dejar lugar al teclado. |
| 29 | ¿Cómo se borran los comentarios? | Borrado suave: desaparecen para todos. El autor edita y borra los suyos; el admin borra cualquiera y queda en la auditoría. Sin papelera de comentarios. |
| 30 | ¿Comentarios de una alabanza en la papelera? | Se pueden leer, pero no se agregan nuevos. |
| 31 | ¿Paginación de los chats? | 30 por página, del más nuevo al más antiguo; "Ver mensajes anteriores" carga la siguiente. |
| 32 | ¿Qué pasa con los eventos en vivo mientras el teléfono está desconectado? | Se pierden (un solo servidor, sin historial de eventos), pero al reconectar se recargan las conversaciones abiertas y el conteo de no leídos. Mientras no hay conexión en vivo, los chats abiertos se recargan cada 30 s. |
| 33 | ¿Comentarios rechazados por la API desde el outbox? | Solo se reintentan solos los fallos de red. Si la API los rechaza (p. ej. la alabanza se quitó) quedan marcados con el motivo y opciones Reintentar / Descartar. |
| 34 | ¿Editar o borrar comunicados? | No está en el plan: por ahora solo publicar (con "fijado"). Se puede sumar en la Fase 6 (administración). La lista muestra los últimos 100. |
| 35 | ¿Cuándo se marca un comunicado como leído? | Al abrirlo (tocar la tarjeta) o con "Marcar todo como leído". El autor lo tiene leído al publicarlo. El conteo llega en vivo y además se consulta cada minuto. |
| 36 | ¿Notificaciones push (FCM)? | Opcionales en el plan: no se incluyen en esta fase. |
| 37 | ¿El stream sigue si vence el token de acceso? | Sí: la sesión se valida al conectar. Cortar el stream de una cuenta deshabilitada queda para la Fase 6. |
| 38 | ¿Quién puede entrar con el APK? | Cualquiera puede registrarse, pero la cuenta queda pendiente y no ve nada del equipo hasta que un admin la apruebe (pedido del usuario en la Fase 6). Las cuentas que ya existían siguen activas. |
| 39 | ¿Cómo entra el primer usuario si nadie puede aprobarlo? | Con la Master Password ("Soy administrador" en la pantalla de espera): la cuenta queda aprobada y admin. |
| 40 | ¿Rechazar una cuenta pendiente? | La elimina (borrado suave); el ID queda libre y la persona puede volver a registrarse. |
| 41 | ¿Papelera: se puede vaciar o borrar para siempre? | No: solo listar y restaurar. Sin borrado definitivo para no perder letras por error. |
| 42 | ¿Qué ve un admin sobre su propia cuenta en Usuarios? | Sin acciones (marcada "tú"); se cambia desde Perfil. La API además impide dejar la app sin un admin activo (`ULTIMO_ADMIN`). |
| 43 | ¿Qué pasa en el teléfono de un usuario deshabilitado o eliminado? | Recibe el aviso en vivo y vuelve al login con el mensaje de la API. Si no estaba conectado, su próxima petición falla con sesión inválida y también vuelve al login. |
| 44 | ¿Qué cuenta como mensaje sin leer en un chat de setlist? | Comentarios de otros (no borrados) posteriores a la última vez que se abrió ese chat; la marca se guarda en el servidor (`comment_reads`), así que vale para todos los teléfonos de la cuenta. Sin marca previa cuentan todos. El aviso se muestra en la pestaña Setlists (total), en la lista y en el ícono de chat. Alabanzas y días también guardan la marca, pero por ahora sin aviso. |
| 45 | ¿Cómo se restablece una contraseña olvidada? | Con un código de un solo uso que genera un admin y entrega en persona o por mensaje (no basta el ID: los IDs se ven en la app). Vale 24 h, se anula tras 5 intentos fallidos y al generarlo se cierran las sesiones de ese usuario. Se guarda solo como hash. |
| 46 | ¿Qué responde "Pedir ayuda" si el ID no existe? | Lo mismo que si existe, para no revelar qué IDs hay. Un pedido abierto por usuario; el admin lo atiende (genera el código) o lo descarta. |
| 47 | ¿Un admin puede restablecer su propia contraseña así? | No: usa "Cambiar contraseña" en Perfil. Sí puede restablecer la de otro admin. La Master Password no se recupera por aquí (`RESET_MASTER_PASSWORD`). |
| 48 | ¿Qué se guarda en el teléfono para usarlo sin señal? | Todo: biblioteca completa, todos los setlists y todos los eventos del calendario (son pocos datos para un equipo). Los chats y comunicados no: necesitan conexión (los mensajes escritos sin señal ya esperan en el outbox). |
| 49 | ¿La búsqueda de alabanzas usa el servidor? | Ya no: busca en la caché del teléfono con las mismas reglas (sin tildes, ignora acordes), así funciona sin señal y responde al instante. |
| 50 | ¿Qué pasa con la caché al cerrar sesión? | Se borra, para que otra cuenta en el mismo teléfono no vea datos ajenos. Las notas y tonos personales siguen guardados por usuario. |
| 51 | ¿Valores iniciales del modo escenario? | Letra 28 (de 18 a 64), velocidad 3 de 10 (≈ 24 px/s). Velocidad, tamaño y si está activado al tocar un setlist se recuerdan en el teléfono. El auto-scroll empieza en pausa. |
| 52 | ¿Qué pantallas tienen dos paneles en tableta? | Inicio (lista de alabanzas + alabanza) y Setlists (lista + detalle). Calendario, Comunicados y Perfil ya aprovechan el ancho. Se usa el lado corto (> 600 dp) para que un teléfono en horizontal no se parta en dos. Tocar y el modo escenario siempre son a pantalla completa. |
| 53 | ¿Respaldos en un repositorio público? | Se suben solo cifrados (AES-256, GnuPG) con `BACKUP_PASSPHRASE`, que el admin guarda fuera de GitHub; sin ella el workflow falla en vez de subirlos sin cifrar. El repositorio sigue público para que el equipo instale el APK desde Releases y la app vea si hay versión nueva (Fase 8). |
| 54 | ¿Dónde vive la base de datos? | En Neon (proyecto `idp-san-blas`, Postgres 18, Oregon; plan gratuito, no vence; se duerme sin uso). Render tenía la 16: la copia con las herramientas 18 sube de versión y la CI de la API prueba contra Postgres 18. La API sigue en Render gratis. El chequeo de salud de Render usa `/health/live`, que no consulta la base, para que Neon pueda dormirse y no gaste sus 100 horas del mes. Se usa la conexión directa de Neon (sin pooler) para la API y las migraciones. |
| 55 | ¿Qué pasa al abrir la app con señal pero con el servidor dormido? | Si hay una cuenta guardada, entra al instante con lo guardado y confirma la cuenta en segundo plano (eso despierta al servidor); al responder se sincroniza solo. Si el servidor ya no acepta la cuenta, vuelve al login con el motivo. Sin cuenta guardada (primera vez) sí espera al servidor. |
| 56 | ¿Dónde se ve el enlace de referencia? | En la alabanza, bajo el autor: "Escuchar referencia · youtube.com", abre el enlace fuera de la app. No aparece en el modo escenario. |
| 57 | ¿Cómo es el chat general? | Uno solo para todo el equipo (pedido del usuario tras la Fase 7): botón flotante en Inicio, con número de no leídos y pulso como los chats de setlists. Mismas reglas que los demás chats (editar/borrar el propio; el admin borra cualquiera). |
| 58 | ¿Cómo sabe la app qué versión es? | `release.yml` la pasa al compilar (`--dart-define=APP_VERSION`, la misma del tag). Las compilaciones de prueba (CI, `flutter run`) no la tienen: muestran "Versión de prueba" y no buscan actualizaciones. Sin dependencias nuevas. |
| 59 | ¿Cuándo y dónde avisa de una actualización? | Una vez por arranque consulta `releases/latest` de GitHub (público, sin token). Si hay una versión mayor, tarjeta en Inicio con Descargar (abre el APK en el navegador) y Más tarde (oculta hasta el próximo arranque). Sin conexión o si GitHub falla, no avisa. No es obligatorio actualizar. |
| 60 | ¿Qué pasa con la versión de prueba ya instalada? | Está firmada con otra llave: hay que desinstalarla antes de instalar la oficial. Solo se pierden notas y tonos personales de ese teléfono; todo lo demás está en el servidor. |
| 61 | ¿Se puede publicar un release sin la llave del equipo? | No: el workflow falla. Un APK firmado con otra llave no se instalaría encima de la versión anterior. |
