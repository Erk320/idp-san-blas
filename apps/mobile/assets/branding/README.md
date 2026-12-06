Logo "Alabanza San Blas".

- `logo_idp.png`: logo con fondo transparente; se usa en el encabezado, el login y la pantalla de carga.
- `source/logo.svg`: logo vectorial (monocromo). Las PNG se generan desde él en el color primario
  del tema oscuro (`#B1C5FF`) con Chrome sin interfaz y PIL.
- `source/`: imágenes para el ícono de la app y la pantalla de inicio de Android (no van dentro del APK
  como recursos de Flutter). Si cambia el logo, regenerarlas y ejecutar:

```
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```
