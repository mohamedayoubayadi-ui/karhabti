import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/echeance.dart';
import 'app_card.dart';
import 'status_chip.dart';

/// Une ligne du plan : nom, échéance en clair, pastille de statut.
class EcheanceTile extends StatelessWidget {
  const EcheanceTile({super.key, required this.echeance, this.onTap});

  final Echeance echeance;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      accent: echeance.statut.color,
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(echeance.operation.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(echeance.resume,
                    style: const TextStyle(color: AppColors.slate)),
              ],
            ),
          ),
          StatusChip(echeance.statut),
        ],
      ),
    );
  }
}
