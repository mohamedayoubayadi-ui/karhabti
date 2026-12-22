import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme.dart';
import '../services/vehicle_repository.dart';

class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key});

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _km = TextEditingController();
  final _engine = TextEditingController();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    for (final c in [_brand, _model, _year, _km, _engine]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _requis(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  String? _annee(String? v) {
    final n = int.tryParse(v ?? '');
    if (n == null || n < 1980 || n > DateTime.now().year + 1) {
      return 'Année invalide';
    }
    return null;
  }

  String? _kilometrage(String? v) {
    final n = int.tryParse((v ?? '').replaceAll(' ', ''));
    return (n == null || n < 0) ? 'Kilométrage invalide' : null;
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await VehicleRepository(Supabase.instance.client).ajouterVehicule(
        brand: _brand.text.trim(),
        model: _model.text.trim(),
        year: int.parse(_year.text),
        km: int.parse(_km.text.replaceAll(' ', '')),
        engine: _engine.text.trim().isEmpty ? null : _engine.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      setState(() => _erreur = e.message);
    } catch (_) {
      setState(() => _erreur = 'Enregistrement impossible. Vérifiez le réseau.');
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un véhicule')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
                controller: _brand,
                decoration: champ('Marque'),
                validator: _requis),
            const SizedBox(height: 12),
            TextFormField(
                controller: _model,
                decoration: champ('Modèle'),
                validator: _requis),
            const SizedBox(height: 12),
            TextFormField(
              controller: _year,
              keyboardType: TextInputType.number,
              decoration: champ('Année'),
              validator: _annee,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _km,
              keyboardType: TextInputType.number,
              decoration: champ('Kilométrage actuel', suffix: 'km'),
              validator: _kilometrage,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _engine,
              decoration: champ('Motorisation (facultatif)'),
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 12),
              Text(_erreur!, style: const TextStyle(color: AppColors.red)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _envoi ? null : _enregistrer,
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
