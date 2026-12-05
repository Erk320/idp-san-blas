# Preguntas abiertas

| # | Pregunta | Decisión provisional |
| --- | --- | --- |
| 1 | ¿Plan de Postgres en Render? | Gratuito durante el desarrollo; pasar a pago (o a otro proveedor) antes del piloto, porque la base gratuita se borra a los 30 días. |
| 2 | ¿`android/` versionado? | Se genera en CI hasta que haya Flutter en la PC; luego se commitea. |
| 3 | Flutter stable depreca `package:flutter/material.dart` → `package:material_ui` | Se ignora `deprecated_member_use` en `analysis_options.yaml`; migrar cuando las dependencias (go_router, etc.) lo hagan. |
