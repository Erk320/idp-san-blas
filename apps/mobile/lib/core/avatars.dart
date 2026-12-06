import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Avatares predefinidos: 9 dibujos × 3 colores = 27 claves `icono_color`.
/// Los dibujos están en `assets/avatars/<icono>.svg` (blancos; el círculo da el color).
/// Mantener sincronizado con services/api/src/common/avatars.ts.
const Map<String, String> avatarIconLabels = {
  'guitar': 'Guitarra',
  'piano': 'Piano',
  'mic': 'Micrófono',
  'drums': 'Batería',
  'bass': 'Bajo',
  'violin': 'Violín',
  'dove': 'Paloma',
  'cross': 'Cruz',
  'note': 'Nota musical',
};

const Map<String, Color> avatarColors = {
  'blue': Color(0xFF3F6FD8),
  'green': Color(0xFF2E9D6A),
  'orange': Color(0xFFE07B2A),
};

const Map<String, String> avatarColorLabels = {
  'blue': 'azul',
  'green': 'verde',
  'orange': 'naranja',
};

const String defaultAvatarKey = 'note_blue';

final List<String> avatarKeys = [
  for (final icon in avatarIconLabels.keys)
    for (final color in avatarColors.keys) '${icon}_$color',
];

class AvatarSpec {
  const AvatarSpec(this.icon, this.color, this.label);

  /// Nombre del dibujo (`guitar`, `violin`…).
  final String icon;
  final Color color;
  final String label;
}

/// Convierte una clave en ícono, color y nombre accesible; claves desconocidas → avatar por defecto.
AvatarSpec avatarSpec(String key) {
  final parts = key.split('_');
  final icon = parts.isNotEmpty ? parts.first : '';
  final color = parts.length > 1 ? parts[1] : '';
  if (!avatarIconLabels.containsKey(icon) || !avatarColors.containsKey(color)) {
    return avatarSpec(defaultAvatarKey);
  }
  return AvatarSpec(
    icon,
    avatarColors[color]!,
    '${avatarIconLabels[icon]} ${avatarColorLabels[color]}',
  );
}

class AvatarView extends StatelessWidget {
  const AvatarView({super.key, required this.avatarKey, this.size = 48});

  final String avatarKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final spec = avatarSpec(avatarKey);
    return Semantics(
      label: 'Avatar: ${spec.label}',
      image: true,
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: spec.color,
        child: SvgPicture.asset(
          'assets/avatars/${spec.icon}.svg',
          width: size * 0.62,
          height: size * 0.62,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

/// Cuadrícula de selección de avatar (objetivos de 56 dp).
class AvatarPicker extends StatelessWidget {
  const AvatarPicker({super.key, required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final key in avatarKeys)
          Semantics(
            button: true,
            selected: key == selected,
            label: avatarSpec(key).label,
            excludeSemantics: true,
            child: InkWell(
              key: ValueKey('avatar_$key'),
              customBorder: const CircleBorder(),
              onTap: () => onChanged(key),
              child: Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: key == selected ? scheme.primary : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: AvatarView(avatarKey: key, size: 44),
              ),
            ),
          ),
      ],
    );
  }
}
