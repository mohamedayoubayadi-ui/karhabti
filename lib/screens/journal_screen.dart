import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../services/maintenance_service.dart';
import '../widgets/app_card.dart';

/// Journal : historique des entretiens réalisés, du plus récent au plus ancien.
class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key, required this.vehicle, required this.service});

  final Vehicle vehicle;
  final MaintenanceService service;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Donnees>(
      future: _charger(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return const Center(child: Text('Impossible de charger le journal.'));
        }
        final d = snap.data!;
        if (d.entretiens.isEmpty) {
          return const Center(
            child: Text('Aucun entretien enregistré.',
                style: TextStyle(color: AppColors.slate)),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: d.entretiens.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final r = d.entretiens[i];
            return AppCard(
              child: Row(
                children: [
                  const Icon(Icons.build_circle_outlined,
                      color: AppColors.teal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.noms[r.operationId] ?? 'Opération',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${formatDate(r.doneOn)} · ${formatKm(r.km)} km',
                            style: const TextStyle(color: AppColors.slate)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<_Donnees> _charger() async {
    final operations = await service.repo.operationsPour(vehicle);
    final entretiens = await service.repo.entretiensDe(vehicle.id);
    entretiens.sort((a, b) => b.doneOn.compareTo(a.doneOn));
    return _Donnees(
      entretiens,
      {for (final o in operations) o.id: o.name},
    );
  }
}

class _Donnees {
  _Donnees(this.entretiens, this.noms);
  final List<MaintenanceRecord> entretiens;
  final Map<String, String> noms;
}
