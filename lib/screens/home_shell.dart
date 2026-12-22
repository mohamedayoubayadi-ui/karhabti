import 'package:flutter/material.dart';

import '../models/vehicle.dart';
import '../services/maintenance_service.dart';
import 'dashboard_screen.dart';
import 'journal_screen.dart';
import 'plan_screen.dart';

/// Coquille de navigation : barre du bas à 3 onglets (Accueil, Plan, Journal).
/// Le véhicule courant est conservé ici et mis à jour après chaque saisie.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.vehicle});

  final Vehicle vehicle;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _service = MaintenanceService();
  late Vehicle _vehicle = widget.vehicle;
  int _onglet = 0;

  /// Compteur incrémenté pour forcer les onglets à recalculer leurs données.
  int _version = 0;

  void _changed([Vehicle? v]) => setState(() {
        if (v != null) _vehicle = v;
        _version++;
      });

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
          key: ValueKey('d$_version'),
          vehicle: _vehicle,
          service: _service,
          onChanged: _changed),
      PlanScreen(
          key: ValueKey('p$_version'),
          vehicle: _vehicle,
          service: _service,
          onChanged: _changed),
      JournalScreen(
          key: ValueKey('j$_version'), vehicle: _vehicle, service: _service),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_vehicle.title)),
      body: pages[_onglet],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        onDestinationSelected: (i) => setState(() => _onglet = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Accueil'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Plan'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Journal'),
        ],
      ),
    );
  }
}
