import 'package:flutter/material.dart';

/// Logo de idp. Usa `assets/branding/logo_idp.png`; mientras no exista, muestra el texto "idp".
class IdpLogo extends StatelessWidget {
  const IdpLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Logo idp San Blas',
      image: true,
      excludeSemantics: true,
      child: Image.asset(
        'assets/branding/logo_idp.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(size * 0.25),
          ),
          child: Text(
            'idp',
            style: TextStyle(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w800,
              color: scheme.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}
