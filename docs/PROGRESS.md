# Progreso

## Fase 0 — Cimientos (en curso)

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
