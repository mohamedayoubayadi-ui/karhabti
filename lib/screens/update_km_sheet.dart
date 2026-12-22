import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/vehicle.dart';
import '../services/maintenance_service.dart';

/// Feuille du bas : saisie rapide du kilométrage.
/// Renvoie le véhicule mis à jour, ou null si l'utilisateur annule.
Future<Vehicle?> showUpdateKmSheet(
  BuildContext context,
  Vehicle v,
  MaintenanceService service,
) {
  return showModalBottomSheet<Vehicle>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _UpdateKmSheet(vehicle: v, service: service),
  );
}

class _UpdateKmSheet extends StatefulWidget {
  const _UpdateKmSheet({required this.vehicle, required this.service});

  final Vehicle vehicle;
  final MaintenanceService service;

  @override
  State<_UpdateKmSheet> createState() => _UpdateKmSheetState();
}

class _UpdateKmSheetState extends State<_UpdateKmSheet> {
  late final _km = TextEditingController(text: '${widget.vehicle.lastKm}');
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final km = int.tryParse(_km.text.replaceAll(' ', ''));
    if (km == null) {
      setState(() => _erreur = 'Saisissez un nombre.');
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final maj =
          await widget.service.mettreAJourKilometrage(widget.vehicle, km);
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
    return Padding(
      // Remonte la feuille au-dessus du clavier.
      padding: EdgeInsets.fromLTRB(
          16, 20, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mettre à jour le kilométrage',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: _km,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: champ('Kilométrage', suffix: 'km'),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 8),
            Text(_erreur!, style: const TextStyle(color: AppColors.red)),
          ],
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _envoi ? null : _valider,
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
}
