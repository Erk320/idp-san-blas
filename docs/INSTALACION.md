# Instalar idp San Blas

La app no está en Play Store: se instala desde GitHub Releases. Solo Android.

## Para el equipo

1. En el teléfono, abre **https://github.com/Erk320/idp-san-blas/releases/latest**.
2. En **Assets**, toca `idp-san-blas-vX.Y.Z.apk` para descargarlo.
3. Abre el archivo descargado (desde la notificación o la carpeta Descargas).
4. Si Android dice que no puede instalar apps de esta fuente: toca **Configuración**, activa **Permitir de esta fuente** y vuelve atrás.
5. Si Play Protect avisa de una app desconocida: toca **Más detalles → Instalar de todas formas**. Es normal en apps que no vienen de Play Store.
6. Abre **idp San Blas** y toca **¿No tienes cuenta? Regístrate**: ID, nombre, contraseña y avatar.
7. Tu cuenta queda pendiente hasta que un administrador la apruebe. Cuando la aprueben, entras solo.

### Si tenías la versión de prueba

Desinstálala antes de instalar la oficial. La de prueba está firmada con otra llave y Android no deja instalar una encima de la otra.

- Tu cuenta, las alabanzas, los setlists y los chats están en el servidor: no se pierden.
- Se pierden solo las notas personales y los tonos guardados en ese teléfono.

### Actualizaciones

Cuando haya una versión nueva, al abrir la app verás **Hay una actualización** en Inicio.

1. Toca **Descargar** y abre el archivo.
2. Toca **Actualizar**. Se instala encima, sin desinstalar, y no se pierde nada.

**Más tarde** oculta el aviso hasta la próxima vez que abras la app. La versión instalada se ve al final de **Perfil**.

### Olvidé mi contraseña

En el login, toca **¿Olvidaste tu contraseña?** y pide ayuda. Un administrador te dará un código para elegir una contraseña nueva.

## Para los administradores

- **Aprobar cuentas:** Perfil → Panel de administración → Usuarios, donde están las cuentas pendientes.
- **Primer administrador:** en la pantalla de espera, **Soy administrador (Master Password)**. La primera vez, la app obliga a cambiarla. No la compartas con todo el equipo.

## Publicar una versión

Lo hace quien mantiene el repositorio.

1. Los cambios tienen que estar en `main` con la CI en verde.
2. **Ensayo (opcional):** GitHub → Actions → **release** → **Run workflow**.
   - Compila y firma el APK igual que un release, pero no publica nada.
   - Sirve para comprobar la llave de firma. El APK queda como artefacto `idp-san-blas-ensayo`.
3. Crea y sube el tag con la versión nueva. Siempre mayor que la anterior, con el formato `vMAYOR.MENOR.PARCHE`:

   ```
   git checkout main
   git pull
   git tag v1.0.0
   git push origin v1.0.0
   ```

4. El workflow **release** tarda unos 10 minutos. Al terminar, el release aparece en GitHub con el APK y la lista de cambios.
5. Desde ese momento, las apps instaladas muestran el aviso de actualización al abrirse.

### La llave de firma

Todas las versiones se firman con la misma llave. Así Android deja instalar una encima de la otra.

- **Está en los secretos de GitHub:** `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS` (`idp-san-blas`), `ANDROID_STORE_PASSWORD` y `ANDROID_KEY_PASSWORD`. Las dos contraseñas son la misma.
- **Hay una copia fuera de GitHub:** el archivo `idp-san-blas-release.jks` y su contraseña en un gestor de contraseñas. Nunca va dentro del repositorio.
- **Si se pierde la llave:** las versiones nuevas no se podrán instalar encima. Todo el equipo tendría que desinstalar e instalar de nuevo, perdiendo sus notas personales.
- **Si falta algún secreto:** el workflow falla en lugar de publicar un APK firmado con otra llave.
