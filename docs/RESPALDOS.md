# Respaldos de la base de datos

El workflow `db-backup` (`.github/workflows/db-backup.yml`) copia la base de Render todos los días
a las 07:00 UTC y guarda el archivo 30 días en GitHub Actions.

El repositorio es público y cualquier persona con cuenta de GitHub puede descargar esos archivos.
Por eso el respaldo se sube **solo cifrado** (AES-256 con GnuPG) con una contraseña que guarda
el administrador fuera de GitHub. Sin esa contraseña nadie, ni siquiera nosotros, puede abrirlo.
Si falta la contraseña, el workflow falla en lugar de subir el respaldo sin cifrar.

## Activarlo (una vez)

1. En Render: base `idp-san-blas-db` → **Connect** → copia la **External Database URL**.
2. En GitHub: repositorio → **Settings → Secrets and variables → Actions → New repository secret**:
   - `DATABASE_URL`: la URL del paso 1.
   - `BACKUP_PASSPHRASE`: una frase larga (por ejemplo cinco o seis palabras al azar).
3. Guarda la misma frase en tu gestor de contraseñas o en papel en un lugar seguro.
   **Si se pierde, los respaldos no sirven.** GitHub no deja volver a leer un secreto.
4. Prueba: **Actions → db-backup → Run workflow**. Al terminar, el artefacto debe llamarse
   `idp-san-blas-AAAAMMDD-HHMM.dump.gpg`.

## Restaurar (en Windows)

Necesitas [Gpg4win](https://gpg4win.org) y las herramientas de línea de comandos de
PostgreSQL 18 (`pg_restore`), la versión de la base en Neon.

1. Descarga el artefacto desde Actions (llega como `.zip`) y descomprímelo.
2. Descifra (pide la frase):
   ```powershell
   gpg --decrypt -o respaldo.dump idp-san-blas-AAAAMMDD-HHMM.dump.gpg
   ```
3. Restaura sobre la base de destino (**reemplaza lo que tenga**):
   ```powershell
   pg_restore --clean --if-exists --no-owner -d "URL-de-la-base-de-destino" respaldo.dump
   ```
4. Borra `respaldo.dump` al terminar: ese archivo ya no está cifrado.

## Importante

- La base **gratuita** de Render vence 30 días después de creada (y se borra unos 14 días después).
  Pásala a un plan de pago en Render antes de esa fecha: el cambio conserva todos los datos.
- Los respaldos son la red de seguridad, no el plan: si la base vence, hay que restaurar en una
  base nueva y actualizar `DATABASE_URL` en Render y en GitHub.
