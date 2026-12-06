# idp San Blas

App Android para el equipo de alabanza: biblioteca de alabanzas con acordes, setlists vinculados al calendario, transposición, comentarios y comunicados.

- Plan completo: [docs/PLAN.md](docs/PLAN.md)
- Avance: [docs/PROGRESS.md](docs/PROGRESS.md)
- Preguntas abiertas: [docs/QUESTIONS.md](docs/QUESTIONS.md)

## Estructura

```
apps/mobile/      App Flutter (Riverpod, go_router, drift, dio)
services/api/     API NestJS + Prisma + PostgreSQL
docs/             Plan, progreso y preguntas
.github/workflows CI de API y app, releases, backups
render.yaml       Blueprint de Render (API + Postgres)
```

## API en local

```bash
cd services/api
cp .env.example .env      # ajustar DATABASE_URL
npm install
npx prisma migrate deploy
npm run prisma:seed
npm run start:dev         # http://localhost:3000/api/v1/health · /docs
```

## App en local

Requiere Flutter 3 stable.

```bash
cd apps/mobile
flutter pub get
flutter run
```

## Recuperar la Master Password

Si se olvida la Master Password: en Render → `idp-san-blas-api` → **Environment**, agrega
`RESET_MASTER_PASSWORD` = `true` y guarda (el servicio se reinicia). Al arrancar vuelve a ser
"Master Password" y la app pide cambiarla al usarla. **Después borra la variable** y guarda;
si no, cada reinicio la vuelve a restablecer.
