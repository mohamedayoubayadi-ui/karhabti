import 'package:flutter/material.dart';

import '../models/echeance.dart';
import '../models/vehicle.dart';
import '../services/maintenance_service.dart';
import '../widgets/echeance_tile.dart';
import 'operation_detail_screen.dart';

/// Plan d'entretien complet, filtrable par statut.
class PlanScreen extends StatefulWidget {
  const PlanScreen({
    super.key,
    required this.vehicle,
    required this.service,
    required this.onChanged,
  });

  final Vehicle vehicle;
  final MaintenanceService service;
  final void Function([Vehicle?]) onChanged;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late final Future<List<Echeance>> _plan =
      widget.service.plan(widget.vehicle);
  Statut? _filtre; // null = tout

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Echeance>>(
      future: _plan,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return const Center(child: Text('Impossible de charger le plan.'));
        }
        final toutes = snap.data!;
        final visibles = _filtre == null
            ? toutes
            : toutes.where((e) => e.statut == _filtre).toList();
        return Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  _filtreChip('Tout', null),
                  _filtreChip('En retard', Statut.enRetard),
                  _filtreChip('Bientôt', Statut.bientot),
                  _filtreChip('OK', Statut.ok),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: visibles.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => EcheanceTile(
                  echeance: visibles[i],
                  onTap: () async {
                    final vehicule = await Navigator.push<Vehicle>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OperationDetailScreen(
                          vehicle: widget.vehicle,
                          echeance: visibles[i],
                          service: widget.service,
                        ),
                      ),
                    );
                    if (vehicule != null) widget.onChanged(vehicule);
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _filtreChip(String label, Statut? valeur) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _filtre == valeur,
          onSelected: (_) => setState(() => _filtre = valeur),
        ),
      );
}
