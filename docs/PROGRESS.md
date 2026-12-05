# Progreso

## Fase 0 — Cimientos (completa)

- [x] Monorepo: `apps/mobile`, `services/api`, `docs`, `.github/workflows`
- [x] `render.yaml` (API web + Postgres, plan gratuito por ahora)
- [x] API NestJS: prefijo `/api/v1`, `GET /health` (con chequeo de base de datos), Swagger en `/docs`, filtro de errores `{ code, message }`
- [x] Esquema Prisma completo (sección 4) + migración inicial + semilla de Master Password
- [x] App Flutter: tema oscuro, go_router con 5 pestañas, pantallas vacías con `SafeArea`
- [x] Workflows: `api-ci`, `mobile-ci`, `release`, `db-backup`
- [ ] Verificar: push a `main` despliega la API en Render
- [x] Verificar: `api-ci` en verde (lint, unitarias, migración, semilla, e2e con Postgres, build)
- [x] Verificar: `mobile-ci` en verde y genera el APK de prueba (artefacto `idp-san-blas-debug-apk`)

Notas:
- Flutter no está instalado en la PC de desarrollo; la carpeta `android/` se genera en CI con `flutter create`. Al instalar Flutter, generarla localmente y commitearla (quitarla de `.gitignore`).

## Fase 1 — Backend núcleo (en revisión)

- [x] Auth: `POST /auth/register`, `/login`, `/refresh` (rota el par), `/logout`; JWT access 15 min + refresh 30 días; argon2id
- [x] Guard global: todo requiere sesión salvo `health`, `register`, `login`, `refresh`; `@Roles('admin')` para escritura
- [x] La sesión se valida contra la base en cada petición (`token_version`, estado, borrado): deshabilitar, eliminar, cambiar contraseña o cerrar sesión corta los tokens al instante
- [x] Mi cuenta: `GET/PATCH /me`, `PATCH /me/password`, `POST /me/elevate` (5 intentos / 15 min por usuario y por IP; auditoría; `mustChangeMasterPassword`)
- [x] Usuarios (admin): listar, deshabilitar/habilitar, quitar admin, eliminar (borrado suave); nunca queda la app sin admin activo
- [x] Admin: `PATCH /admin/master-password`, `GET /admin/audit` (paginado por cursor)
- [x] Alabanzas: `GET /songs?q=&tag=&key=`, `GET /songs/:id`, `POST`, `PATCH`, `DELETE` (papelera); validación de tonalidad, compás, etiquetas
- [x] Errores `{ code, message }` en español con códigos estables
- [x] Pruebas: unitarias (health, limitador) + e2e de auth, permisos, Master Password, usuarios, alabanzas y límite de intentos
