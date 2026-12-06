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
| 11 | ¿Íconos de los avatares? | Provisionales con íconos de Material (Batería = disco, Bajo = ecualizador, Paloma = pájaro, Cruz = iglesia). **Decisión del usuario:** se mantienen hasta la Fase 5, donde se reemplazan por dibujos propios de instrumentos y se agrega el violín del plan. El saxofón queda fuera (no está en el plan). Las claves existentes no cambian. |
| 12 | ¿Qué pasa si la app abre sin señal? | Entra con el último usuario guardado; las acciones que necesitan servidor muestran "No se pudo conectar…". La caché de datos llega en la Fase 7. |
| 13 | ¿Cómo se busca por fragmento de letra? | La API guarda `search_text` (título, autor y letra sin acordes, sin tildes, en minúsculas) y busca por subcadena. "corazon" encuentra "cora[C]zón". |
| 14 | ¿El tono personal es relativo a qué? | Semitonos respecto al tono original de la alabanza, por usuario y alabanza, en el teléfono. Cuando existan tonos asignados en setlists (Fase 4) se revisará si el ajuste personal se aplica sobre el tono asignado. |
| 15 | ¿Tamaño de letra y "solo letra" son por alabanza? | No: preferencias globales del teléfono (se aplican a todas las alabanzas). |
| 16 | ¿Pestañas de la pantalla de alabanza? | "Alabanza" y "Mis notas" en la Fase 3; "Chat" se agrega en la Fase 5. |
| 17 | ¿El importador de acordes y la búsqueda por letra (sección 9, mejoras) entran en la Fase 3? | Sí, porque el editor y el buscador los necesitan. Favoritos e historial por alabanza quedan para después. |
| 18 | ¿El editor exige letra? | Sí: la app no deja guardar una alabanza sin letra (la API acepta texto vacío). |
