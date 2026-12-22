/// Un entretien réalisé (table `maintenance_records`).
class MaintenanceRecord {
  const MaintenanceRecord({
    required this.id,
    required this.vehicleId,
    required this.operationId,
    required this.doneOn,
    required this.km,
    this.notes,
  });

  final String id;
  final String vehicleId;
  final String operationId;
  final DateTime doneOn;
  final int km;
  final String? notes;

  factory MaintenanceRecord.fromMap(Map<String, dynamic> m) =>
      MaintenanceRecord(
        id: m['id'] as String,
        vehicleId: m['vehicle_id'] as String,
        operationId: m['operation_id'] as String,
        doneOn: DateTime.parse(m['done_on'] as String),
        km: (m['km'] as num).toInt(),
        notes: m['notes'] as String?,
      );
}
