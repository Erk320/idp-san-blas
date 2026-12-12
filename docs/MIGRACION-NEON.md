# Pasar la base de datos de Render a Neon

La base gratuita de Render vence 30 días después de creada. La de Neon (plan gratuito) no vence:
se duerme a los 5 minutos sin uso y despierta en menos de un segundo con la siguiente consulta.
La API sigue en Render; solo cambia `DATABASE_URL`. La estructura (Prisma y migraciones) es la misma
y la copia incluye todo: usuarios, alabanzas, setlists, calendario, chats, comunicados y auditoría.

Mientras no cambies `DATABASE_URL` en Render (paso 6), la app sigue usando la base de Render y
nada cambia para el equipo.

## 1. Unir este cambio a `main`

Lo hace Claude cuando se lo pidas. Render vuelve a desplegar la API con el chequeo de salud
`/api/v1/health/live`, que no consulta la base (si la consultara cada 5 s, Neon nunca se dormiría
y gastaría sus 100 horas gratuitas del mes). La app sigue con la base de Render.

## 2. La base en Neon (ya creada)

Proyecto `idp-san-blas` (`little-sunset-21110844`), rama `production`, región AWS US West 2
(Oregon, junto a la API de Render), **Postgres 18**. Pasar de la 16 de Render a la 18 copiando
los datos es el camino normal para subir de versión; la CI de la API ya prueba contra la 18.

El repositorio está vinculado con `neon init`: `.neon` guarda los IDs del proyecto y
`.env.local` las credenciales (los dos fuera de git). Ojo: esas credenciales apuntan a la base
real. La API no lee `.env.local`, pero nunca las copies a `services/api/.env`: las pruebas e2e
borran todas las tablas de la base que usan.

Para la URL directa: Neon → proyecto → **Connect** → desactiva **Connection pooling** → copia.
Debe verse como `postgresql://neondb_owner:…@ep-….us-west-2.aws.neon.tech/neondb?sslmode=require…`
**sin** `-pooler` en el nombre del servidor (en `.env.local` es `DATABASE_URL_UNPOOLED`).

## 3. Guardar las dos direcciones en GitHub

En Render: base `idp-san-blas-db` → **Connect** → copia la **External Database URL**.

En GitHub: **Settings → Secrets and variables → Actions → New repository secret**:

- `SOURCE_DATABASE_URL`: la URL externa de Render.
- `TARGET_DATABASE_URL`: la URL directa de Neon.

Estas URLs incluyen contraseñas: no las pegues en chats ni en archivos del repositorio.

## 4. Revisar (no cambia nada)

**Actions → db-migrate → Run workflow → modo `revisar`**. Debe terminar en verde mostrando las
versiones de las dos bases, cuántas filas hay en cada tabla de Render y "Neon está vacía".

## 5. Copiar (a una hora sin uso, por ejemplo de noche)

Lo que se guarde en la app entre este paso y el 6 quedaría solo en Render, así que haz los pasos
5 y 6 seguidos y avisa al equipo. Mientras tanto los teléfonos siguen mostrando lo guardado.

**Actions → db-migrate → Run workflow → modo `copiar`**. Al final compara tabla por tabla:
todas deben decir `ok` y aparece "Copia completa".

Si falla a mitad de la copia, en Neon borra la base `neondb` y créala de nuevo con el mismo
nombre (**Databases**), y vuelve a ejecutar `copiar`. La base de Render no se toca.

## 6. Cambiar la API a Neon

Render → `idp-san-blas-api` → **Environment** → `DATABASE_URL` → pega la URL de Neon y agrega al
final `&connect_timeout=15` (da tiempo a que Neon despierte) → **Save, rebuild and deploy**.

## 7. Comprobar

- Abre `https://idp-san-blas-api.onrender.com/api/v1/health`: debe decir `"db":"ok"`.
- En un teléfono: inicia sesión, abre una alabanza y un setlist, envía un mensaje de chat.
- En Neon → **Tables** debería verse el mensaje nuevo en `comments`.

**Si algo sale mal**, vuelve a poner en `DATABASE_URL` la URL de Render (es la de **Internal
Database URL**): la base de Render sigue intacta hasta que la borres.

## 8. Después de unos días sin problemas

- Borra los secretos `SOURCE_DATABASE_URL` y `TARGET_DATABASE_URL` en GitHub.
- Borra la base `idp-san-blas-db` en Render (antes de que venza igual se borraría).
- Pide a Claude quitar el bloque `databases` de `render.yaml`.
- Para los respaldos diarios (`docs/RESPALDOS.md`), usa la URL directa de Neon en el secreto
  `DATABASE_URL`.
