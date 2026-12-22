import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/echeance.dart';
import '../models/vehicle.dart';
import '../services/maintenance_service.dart';
import '../widgets/app_card.dart';
import '../widgets/status_chip.dart';

/// Détail d'une opération + formulaire « Entretien effectué ».
/// Renvoie le véhicule mis à jour si un entretien a été enregistré.
class OperationDetailScreen extends StatefulWidget {
  const OperationDetailScreen({
    super.key,
    required this.vehicle,
    required this.echeance,
    required this.service,
  });

  final Vehicle vehicle;
  final Echeance echeance;
  final MaintenanceService service;

  @override
  State<OperationDetailScreen> createState() => _OperationDetailScreenState();
}

class _OperationDetailScreenState extends State<OperationDetailScreen> {
  late final _km = TextEditingController(
    text: '${widget.service.moteur.kmEstime(widget.vehicle, DateTime.now())}',
  );
  DateTime _date = DateTime.now();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  Future<void> _choisirDate() async {
    final choisie = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (choisie != null) setState(() => _date = choisie);
  }

  Future<void> _enregistrer() async {
    final km = int.tryParse(_km.text.replaceAll(' ', ''));
    if (km == null || km < 0) {
      setState(() => _erreur = 'Kilométrage invalide.');
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await widget.service.enregistrerEntretien(
        widget.vehicle,
        widget.echeance.operation,
        _date,
        km,
        null,
      );
      final maj = await widget.service.vehicule(widget.vehicle.id);
      if (mounted) Navigator.pop(context, maj);
    } on KilometrageInvalide catch (e) {
      setState(() => _erreur = e.message);
    } catch (_) {
      setState(() => _erreur = 'Enregistrement impossible.');
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.echeance;
    final op = e.operation;
    final intervalles = [
      if (op.intervalKm != null) 'tous les ${formatKm(op.intervalKm!)} km',
      if (op.intervalMonths != null) 'tous les ${op.intervalMonths} mois',
    ].join(' ou ');
    return Scaffold(
      appBar: AppBar(title: Text(op.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            accent: e.statut.color,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Expanded(
                    child: Text('Échéance',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  StatusChip(e.statut),
                ]),
                const SizedBox(height: 6),
                Text(e.resume),
                Text('Intervalle : $intervalles',
                    style: const TextStyle(color: AppColors.slate)),
                if (e.dernier != null)
                  Text(
                    'Dernier : ${formatDate(e.dernier!.doneOn)} '
                    'à ${formatKm(e.dernier!.km)} km',
                    style: const TextStyle(color: AppColors.slate),
                  ),
              ],
            ),
          ),
          if (op.instructions != null) ...[
            const SizedBox(height: 12),
            AppCard(child: Text(op.instructions!)),
          ],
          const SizedBox(height: 20),
          const Text('Entretien effectué',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _choisirDate,
            icon: const Icon(Icons.event),
            label: Text(formatDate(_date)),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _km,
            keyboardType: TextInputType.number,
            decoration: champ('Kilométrage au moment de l’entretien',
                suffix: 'km'),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 8),
            Text(_erreur!, style: const TextStyle(color: AppColors.red)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _envoi ? null : _enregistrer,
            child: const Text('Marquer comme fait'),
          ),
        ],
      ),
    );
  }
}
