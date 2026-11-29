import 'package:flutter/material.dart';

import '../styles/app_styles.dart';

class StatRow extends StatelessWidget {
  const StatRow({
    super.key,
    required this.icon,
    required this.label,
    this.iconColor,
    this.textStyle,
  });

  final IconData icon;
  final String label;
  final Color? iconColor;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: iconColor ?? AppStyles.primaryLight),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: textStyle ?? AppStyles.subtitleStyle,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
// Estandarizo cada fila de estadística comparativa entre ambos equipos para evitar repetir maquetación.
