import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/echeance.dart';

extension StatutUi on Statut {
  String get label => switch (this) {
        Statut.enRetard => 'EN RETARD',
        Statut.bientot => 'BIENTÔT',
        Statut.inconnu => 'À SAISIR',
        Statut.ok => 'OK',
      };

  Color get color => switch (this) {
        Statut.enRetard => AppColors.red,
        Statut.bientot => AppColors.orange,
        Statut.inconnu => AppColors.slate,
        Statut.ok => AppColors.green,
      };

  /// Texte sombre sur l'orange, blanc sur les autres (contraste).
  Color get textColor =>
      this == Statut.bientot ? AppColors.night : Colors.white;
}

/// Pastille de statut : la couleur n'est jamais seule, le texte la double.
class StatusChip extends StatelessWidget {
  const StatusChip(this.statut, {super.key});

  final Statut statut;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: statut.color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        statut.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: statut.textColor,
        ),
      ),
    );
  }
}
