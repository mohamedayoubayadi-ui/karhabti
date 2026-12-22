import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/vehicle.dart';
import '../services/notification_service.dart';
import '../services/vehicle_repository.dart';
import '../widgets/app_card.dart';
import 'add_vehicle_screen.dart';
import 'home_shell.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  final _repo = VehicleRepository(Supabase.instance.client);
  late Future<List<Vehicle>> _vehicules = _repo.mesVehicules();

  @override
  void initState() {
    super.initState();
    // Demande l'autorisation des notifications dès l'arrivée dans l'app.
    NotificationService.instance.demanderAutorisation();
  }

  void _recharger() => setState(() => _vehicules = _repo.mesVehicules());

  Future<void> _ajouter() async {
    final ajoute = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
    );
    if (ajoute == true && mounted) _recharger();
  }

  Future<void> _ouvrir(Vehicle v) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => HomeShell(vehicle: v)),
    );
    if (mounted) _recharger(); // le km a pu changer
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes véhicules'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () => Supabase.instance.client.auth.signOut(),
          ),
        ],
      ),
      body: FutureBuilder<List<Vehicle>>(
        future: _vehicules,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Chargement impossible.'),
                  TextButton(
                    onPressed: _recharger,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          final vehicules = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (vehicules.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'Aucun véhicule pour le moment.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.slate),
                  ),
                ),
              for (final v in vehicules) ...[
                AppCard(
                  onTap: () => _ouvrir(v),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.teal,
                        child: Icon(Icons.directions_car, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(v.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text('${formatKm(v.lastKm)} km',
                                style:
                                    const TextStyle(color: AppColors.slate)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.slate),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                onPressed: _ajouter,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un véhicule'),
              ),
            ],
          );
        },
      ),
    );
  }
}
