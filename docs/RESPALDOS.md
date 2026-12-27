# Respaldos de la base de datos

El workflow `db-backup` (`.github/workflows/db-backup.yml`) copia la base de Neon todos los días
a las 07:00 UTC y guarda el archivo 30 días en GitHub Actions.

**Para qué sirven:** los datos de Neon no vencen, pero su plan gratuito solo permite volver atrás
6 horas. Si alguien borra algo por error y se nota al día siguiente, hace falta un respaldo.

El repositorio es público y cualquier persona con cuenta de GitHub puede descargar esos archivos.
Por eso el respaldo se sube **solo cifrado** (AES-256 con GnuPG) con una contraseña que guarda
el administrador fuera de GitHub. Sin esa contraseña nadie, ni siquiera nosotros, puede abrirlo.
Si falta la contraseña o la URL de la base, el workflow falla (en rojo): nunca sube el respaldo sin
cifrar ni aparece como correcto sin haberlo hecho.

## Activarlo (una vez)

1. En [Neon](https://console.neon.tech): proyecto `idp-san-blas` → **Connect** → rama `production`,
   base `neondb` → apaga **Connection pooling** → copia la URL.
   - El nombre del servidor **no** debe llevar `-pooler`.
   - Cópiala de Neon, no de Render: la de Render puede llevar `schema=public`, que aquí no sirve.
2. En GitHub: repositorio → **Settings → Secrets and variables → Actions → New repository secret**,
   con estos nombres exactos:
   - `DATABASE_URL`: la URL del paso 1.
   - `BACKUP_PASSPHRASE`: una frase larga (cinco o seis palabras al azar). Los archivos cifrados
     son públicos, así que una contraseña corta se podría adivinar.
3. Guarda la misma frase en tu gestor de contraseñas o en papel en un lugar seguro.
   **Si se pierde, los respaldos no sirven.** GitHub no deja volver a leer un secreto.
4. Prueba: **Actions → db-backup → Run workflow**. Al terminar, el artefacto debe llamarse
   `idp-san-blas-AAAAMMDD-HHMM.dump.gpg`.

## Restaurar (en Windows)

**Si pasaron menos de 6 horas**, es más fácil con Neon: proyecto → **Backup & Restore** → elige la
hora anterior al error. No necesitas el respaldo.

Si pasó más tiempo, necesitas [Gpg4win](https://gpg4win.org) y las herramientas de línea de comandos
de PostgreSQL 18 (`pg_restore`), la versión de la base en Neon.

1. Descarga el artefacto desde Actions (llega como `.zip`) y descomprímelo.
2. Descifra (pide la frase):
   ```powershell
   gpg --decrypt -o respaldo.dump idp-san-blas-AAAAMMDD-HHMM.dump.gpg
   ```
3. En Neon crea una base vacía (**Databases → New database**, por ejemplo `restaurada`) y copia su URL
   directa. Así no tocas los datos actuales hasta comprobar el respaldo.
4. Restaura en esa base:
   ```powershell
   pg_restore --no-owner --exit-on-error -d "URL-de-la-base-restaurada" respaldo.dump
   ```
5. Revisa los datos en Neon (**Tables**). Si están bien, pon la URL de la base restaurada en
   `DATABASE_URL`, en Render (igual que en `docs/MIGRACION-NEON.md`) y en GitHub.
   Lo que se haya escrito después del respaldo queda solo en la base anterior.
6. Borra `respaldo.dump` al terminar: ese archivo ya no está cifrado.

## Importante

- GitHub **apaga los workflows programados** de un repositorio público tras 60 días sin actividad.
  Si pasa, vuelve a encenderlo en **Actions → db-backup → Enable workflow**.
- Cada tanto mira en **Actions → db-backup** que la última ejecución sea reciente y esté en verde.
- Si cambias la contraseña de la base en Neon, actualiza `DATABASE_URL` en Render y en GitHub.
