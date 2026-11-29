import 'package:flutter/material.dart';

import '../styles/app_styles.dart';

// Muestro el marcador o el estado del partido en una insignia compacta para reutilizarlo sin duplicar estilos.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge({super.key, required this.label, this.isLive = false});

  final String label;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final bgColor = isLive ? Colors.red.shade700 : AppStyles.royalBlue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
// Aíslo el formato visual del marcador para mantener limpios los componentes padre.
