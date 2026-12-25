import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/echeance.dart';
import '../models/vehicle.dart';
import '../services/maintenance_service.dart';
import '../widgets/app_card.dart';
import '../widgets/echeance_tile.dart';
import 'update_km_sheet.dart';

/// Tableau de bord : kilométrage estimé + les 3 échéances les plus urgentes.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.vehicle,
    required this.service,
    required this.onChanged,
  });

  final Vehicle vehicle;
  final MaintenanceService service;
  final void Function([Vehicle?]) onChanged;

  @override
  Widget build(BuildContext context) {
    final estime = service.moteur.kmEstime(vehicle, DateTime.now());
    return FutureBuilder<List<Echeance>>(
      future: service.plan(vehicle),
      builder: (context, snap) {
        final plan = snap.data;
        final urgentes = (plan ?? const <Echeance>[])
            .where((e) => e.statut != Statut.ok && e.statut != Statut.inconnu)
            .take(3)
            .toList();
        final aucunEntretien = plan != null &&
            plan.isNotEmpty &&
            plan.every((e) => e.statut == Statut.inconnu);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.teal,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Kilométrage estimé',
                      style: TextStyle(color: Colors.white70)),
                  Text('${formatKm(estime)} km',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800)),
                  Text('Dernière saisie : ${formatKm(vehicle.lastKm)} km '
                      'le ${formatDate(vehicle.lastKmDate)}',
                      style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: () async {
                      final maj = await showUpdateKmSheet(
                          context, vehicle, service);
                      if (maj != null) onChanged(maj);
                    },
                    child: const Text('Mettre à jour le km'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('À surveiller',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (snap.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (snap.hasError)
              const Text('Impossible de calculer le plan.')
            else if (aucunEntretien)
              const AppCard(
                child: Text('Aucun entretien saisi. '
                    'Ouvrez l’onglet Plan pour commencer.'),
              )
            else if (urgentes.isEmpty)
              const AppCard(
                accent: AppColors.green,
                child: Text('Tout est à jour. Rien d’urgent.'),
              )
            else
              for (final e in urgentes) ...[
                EcheanceTile(echeance: e),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}
