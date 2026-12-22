import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/format.dart';
import '../models/maintenance_record.dart';
import '../models/operation.dart';
import '../models/vehicle.dart';

/// Accès à la base Supabase. Les règles de sécurité (RLS) garantissent
/// que chaque utilisateur ne voit que ses propres véhicules.
class VehicleRepository {
  VehicleRepository(this._db);

  final SupabaseClient _db;

  Future<List<Vehicle>> mesVehicules() async {
    final rows = await _db.from('vehicles').select().order('created_at');
    return [for (final m in rows) Vehicle.fromMap(m)];
  }

  Future<Vehicle> vehicule(String id) async {
    final row = await _db.from('vehicles').select().eq('id', id).single();
    return Vehicle.fromMap(row);
  }

  Future<Vehicle> ajouterVehicule({
    required String brand,
    required String model,
    required int year,
    required int km,
    String? engine,
  }) async {
    // `user_id` est rempli par la base (auth.uid()), pas par l'application.
    final row = await _db
        .from('vehicles')
        .insert({
          'brand': brand,
          'model': model,
          'year': year,
          'engine': engine,
          'last_km': km,
          'last_km_date': isoDate(DateTime.now()),
        })
        .select()
        .single();
    return Vehicle.fromMap(row);
  }

  Future<Vehicle> enregistrerKm(
    String vehicleId, {
    required int km,
    required DateTime date,
    required double kmParJour,
  }) async {
    final row = await _db
        .from('vehicles')
        .update({
          'last_km': km,
          'last_km_date': isoDate(date),
          'km_per_day': kmParJour,
        })
        .eq('id', vehicleId)
        .select()
        .single();
    return Vehicle.fromMap(row);
  }

  /// Catalogue des opérations, avec les exceptions du modèle de la voiture.
  Future<List<Operation>> operationsPour(Vehicle v) async {
    final ops = await _db.from('operations').select().order('name');
    final ajustements = await _db
        .from('model_adjustments')
        .select()
        .ilike('brand', v.brand)
        .ilike('model', v.model);
    final parOperation = {
      for (final a in ajustements)
        a['operation_id'] as String: ModelAdjustment.fromMap(a),
    };
    return [
      for (final m in ops) _avecAjustement(Operation.fromMap(m), parOperation),
    ];
  }

  Operation _avecAjustement(
    Operation op,
    Map<String, ModelAdjustment> parOperation,
  ) {
    final ajustement = parOperation[op.id];
    return ajustement == null ? op : op.avecAjustement(ajustement);
  }

  Future<List<MaintenanceRecord>> entretiensDe(String vehicleId) async {
    final rows = await _db
        .from('maintenance_records')
        .select()
        .eq('vehicle_id', vehicleId)
        .order('done_on');
    return [for (final m in rows) MaintenanceRecord.fromMap(m)];
  }

  Future<void> ajouterEntretien({
    required String vehicleId,
    required String operationId,
    required DateTime date,
    required int km,
    String? notes,
  }) async {
    await _db.from('maintenance_records').insert({
      'vehicle_id': vehicleId,
      'operation_id': operationId,
      'done_on': isoDate(date),
      'km': km,
      'notes': notes,
    });
  }
}
