#!/usr/bin/env bash
# Ajusta el proyecto Android generado por `flutter create` (mientras android/ no esté versionado).
# - Permiso de Internet (el manifest principal de `flutter create` no lo incluye en release).
# - Nombre visible "idp San Blas".
# - Dibujar bajo el notch / cámara perforada (layoutInDisplayCutoutMode = shortEdges).
set -euo pipefail
cd "$(dirname "$0")/.."

MANIFEST=android/app/src/main/AndroidManifest.xml
if ! grep -q 'android.permission.INTERNET' "$MANIFEST"; then
  sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$MANIFEST"
fi
sed -i 's#android:label="[^"]*"#android:label="idp San Blas"#' "$MANIFEST"

for STYLES in android/app/src/main/res/values/styles.xml android/app/src/main/res/values-night/styles.xml; do
  [ -f "$STYLES" ] || continue
  if ! grep -q 'windowLayoutInDisplayCutoutMode' "$STYLES"; then
    sed -i 's#\(<style name="\(Launch\|Normal\)Theme"[^>]*>\)#\1\n        <item name="android:windowLayoutInDisplayCutoutMode">shortEdges</item>#' "$STYLES"
  fi
done

echo "Android configurado:"
grep -n 'INTERNET\|android:label' "$MANIFEST"
grep -n 'CutoutMode' android/app/src/main/res/values*/styles.xml || true
