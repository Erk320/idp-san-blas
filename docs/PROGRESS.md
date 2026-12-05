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

## Fase 2 — App base (en revisión)

- [x] Cliente HTTP (dio) con access token automático y renovación con refresh token ante 401 (una sola renovación aunque fallen varias peticiones a la vez); cuenta deshabilitada o refresh rechazado → vuelve al login
- [x] Tokens en almacenamiento seguro (Android Keystore); usuario en caché para entrar sin señal
- [x] Pantalla "Conectando con el servidor…" mientras despierta Render (tiempos de espera de 70 s)
- [x] Login y registro con validación igual a la API y errores en español; selector de 24 avatares
- [x] Perfil: nombre, ID, avatar, contraseña, tema (oscuro por defecto / claro / sistema), cerrar sesión
- [x] Administración: elevar con Master Password; si es la inicial, pantalla obligatoria para cambiarla (no se puede salir); cambio voluntario para admins
- [x] Router con redirecciones según la sesión (carga → login → pestañas)
- [x] Android: permiso de Internet, nombre "idp San Blas" y `layoutInDisplayCutoutMode = shortEdges` (`tool/configure_android.sh`)
- [x] Pruebas: interceptor de refresh, redirecciones, validaciones, avatares, flujos de login/registro/perfil/elevación y **matriz de pantallas** (720×1280, 1080×2400 con cámara perforada, tablet) con letra 1.3× sin desbordes ni contenido bajo el notch
