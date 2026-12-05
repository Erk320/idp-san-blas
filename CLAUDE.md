# Reglas para el agente — idp San Blas

Lee `docs/PLAN.md` completo antes de escribir código.

## Comandos
- API (`services/api`): `npm run lint` · `npm test` · `npm run test:e2e` (necesita Postgres) · `npm run build`
- App (`apps/mobile`): `flutter analyze` · `flutter test`
- Prisma: `npx prisma migrate dev --name <cambio>` para nuevas migraciones; nunca editar migraciones ya aplicadas.

## Reglas
- Trabaja una fase a la vez (sección 10 del plan). Al terminar: pruebas en verde, actualiza `docs/PROGRESS.md`, commit convencional y detente para revisión.
- Nunca hagas push directo a `main`: abre un PR. (Excepción única: el commit inicial de la Fase 0.)
- No inventes requisitos; lo ambiguo va a `docs/QUESTIONS.md` con la opción más simple elegida.
- Toda la interfaz y los mensajes de error en español. Errores de la API con formato `{ code, message }`.
- Mobile-first: `SafeArea`/insets en todas las pantallas, objetivos táctiles ≥ 48 dp, modo oscuro por defecto.
- Contraseñas solo como hash argon2. Master Password inicial: "Master Password", sembrada hasheada, cambio obligatorio en el primer uso.
- Sin subida de archivos al servidor: avatares predefinidos (`avatar_key`).

## Convenciones
- API: módulos NestJS por dominio (`auth`, `users`, `songs`, …), DTOs con class-validator, prefijo `/api/v1`.
- Base de datos: tablas y columnas en snake_case (`@@map`/`@map`), modelos Prisma en PascalCase.
- App: `lib/core` (tema, router, red), `lib/features/<feature>/` (pantallas, providers, datos).
