import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/format.dart';
import '../models/echeance.dart';
import '../models/operation.dart';
import '../models/vehicle.dart';
import 'notification_service.dart';
import 'rules_engine.dart';
import 'vehicle_repository.dart';

/// Erreur de saisie du kilométrage, affichable telle quelle à l'utilisateur.
class KilometrageInvalide implements Exception {
  KilometrageInvalide(this.message);
  final String message;
}

/// Orchestre base de données, moteur de règles et notifications.
class MaintenanceService {
  MaintenanceService({
    VehicleRepository? repo,
    RulesEngine? moteur,
    NotificationService? notifications,
  })  : repo = repo ?? VehicleRepository(Supabase.instance.client),
        moteur = moteur ?? const RulesEngine(),
        notifications = notifications ?? NotificationService.instance;

  final VehicleRepository repo;
  final RulesEngine moteur;
  final NotificationService notifications;

  Future<Vehicle> vehicule(String id) => repo.vehicule(id);

  /// Plan d'entretien d'un véhicule, trié par urgence.
  Future<List<Echeance>> plan(Vehicle v) async {
    final operations = await repo.operationsPour(v);
    final entretiens = await repo.entretiensDe(v.id);
    return moteur.echeancesDuVehicule(
      v,
      operations,
      entretiens,
      DateTime.now(),
    );
  }

  /// Nouveau kilométrage : enregistre, réestime le rythme, reprogramme.
  Future<Vehicle> mettreAJourKilometrage(Vehicle v, int km) async {
    final maj = await _enregistrerKm(v, km, DateTime.now());
    await replanifier(maj);
    return maj;
  }

  /// Entretien effectué : l'échéance repart de cette date et de ce km.
  Future<void> enregistrerEntretien(
    Vehicle v,
    Operation op,
    DateTime date,
    int km,
    String? notes,
  ) async {
    await repo.ajouterEntretien(
      vehicleId: v.id,
      operationId: op.id,
      date: date,
      km: km,
      notes: notes,
    );
    var vehicule = v;
    // Un entretien fait à un km plus élevé révèle un compteur plus avancé.
    if (km > v.lastKm && !date.isBefore(v.lastKmDate)) {
      vehicule = await _enregistrerKm(v, km, date);
    }
    await replanifier(vehicule);
  }

  Future<void> replanifier(Vehicle v) async {
    final echeances = await plan(v);
    // Les données sont déjà en base : un rappel qui échoue ne doit pas
    // faire croire que l'enregistrement a échoué.
    try {
      await notifications.replanifier(v, echeances, moteur);
    } catch (e, pile) {
      debugPrint('Replanification des rappels impossible : $e\n$pile');
    }
  }

  Future<Vehicle> _enregistrerKm(Vehicle v, int km, DateTime date) {
    if (km < v.lastKm) {
      throw KilometrageInvalide(
        'Le kilométrage ne peut pas être inférieur à ${formatKm(v.lastKm)} km.',
      );
    }
    final rythme = moteur.nouveauKmParJour(
      ancien: v.kmPerDay,
      ancienKm: v.lastKm,
      ancienneDate: v.lastKmDate,
      nouveauKm: km,
      nouvelleDate: date,
    );
    return repo.enregistrerKm(v.id, km: km, date: date, kmParJour: rythme);
  }
}
