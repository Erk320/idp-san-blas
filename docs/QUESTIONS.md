# Preguntas abiertas

| # | Pregunta | Decisión provisional |
| --- | --- | --- |
| 1 | ¿Plan de Postgres en Render? | Gratuito durante el desarrollo; pasar a pago (o a otro proveedor) antes del piloto, porque la base gratuita se borra a los 30 días. |
| 2 | ¿`android/` versionado? | Se genera en CI hasta que haya Flutter en la PC; luego se commitea. |
| 3 | Flutter stable depreca `package:flutter/material.dart` → `package:material_ui` | Se ignora `deprecated_member_use` en `analysis_options.yaml`; migrar cuando las dependencias (go_router, etc.) lo hagan. |
| 4 | ¿Qué hace `POST /auth/logout`? | Sube `token_version`: cierra la sesión en **todos** los dispositivos del usuario (no hay tabla de refresh tokens). |
| 5 | ¿Límite de intentos en el login? | Sí, además del de Master Password: 10 intentos fallidos / 15 min por ID y por IP (en memoria; una sola instancia). |
| 6 | ¿`PATCH /users/:id/role` puede ascender? | No: solo `role: "user"` (quitar admin). Para ser admin se usa la Master Password. |
| 7 | ¿Qué pasa con el ID (username) de un usuario eliminado? | Se libera (se renombra a `eliminado_<uuid>`) para que pueda reutilizarse; la fila se conserva para los comentarios. |
| 8 | ¿Set de avatares? | 8 íconos (guitar, piano, mic, drums, bass, dove, cross, note) × 3 colores (blue, green, orange) = 24 claves `icono_color`. Ver `services/api/src/common/avatars.ts`. |
| 9 | ¿Filtro por tono en `GET /songs`? | Se agregó `key=` (tono original), porque Inicio filtra por etiqueta y tono. |
| 10 | ¿URL de la API en la app? | Por defecto `https://idp-san-blas-api.onrender.com/api/v1`; se cambia al compilar con `--dart-define=API_BASE_URL=...`. |
| 11 | ¿Íconos de los avatares? | Provisionales con íconos de Material (Batería = disco, Bajo = ecualizador, Paloma = pájaro, Cruz = iglesia). Reemplazar por ilustraciones propias cuando estén listas; las claves no cambian. |
| 12 | ¿Qué pasa si la app abre sin señal? | Entra con el último usuario guardado; las acciones que necesitan servidor muestran "No se pudo conectar…". La caché de datos llega en la Fase 7. |
