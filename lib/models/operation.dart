/// Une opération du catalogue d'entretien (table `operations`).
/// Les intervalles sont en km et/ou en mois : le premier atteint décide.
class Operation {
  const Operation({
    required this.id,
    required this.name,
    this.intervalKm,
    this.intervalMonths,
    this.instructions,
  });

  final String id;
  final String name;
  final int? intervalKm;
  final int? intervalMonths;

  /// Fiche d'instructions (outils, étapes). Optionnelle.
  final String? instructions;

  factory Operation.fromMap(Map<String, dynamic> m) => Operation(
        id: m['id'] as String,
        name: m['name'] as String,
        intervalKm: (m['interval_km'] as num?)?.toInt(),
        intervalMonths: (m['interval_months'] as num?)?.toInt(),
        instructions: m['instructions'] as String?,
      );

  /// Applique l'exception propre à un modèle de voiture.
  Operation avecAjustement(ModelAdjustment a) => Operation(
        id: id,
        name: name,
        intervalKm: a.intervalKm ?? intervalKm,
        intervalMonths: a.intervalMonths ?? intervalMonths,
        instructions: instructions,
      );
}

/// Exception d'intervalle pour une marque et un modèle
/// (table `model_adjustments`).
class ModelAdjustment {
  const ModelAdjustment({
    required this.operationId,
    this.intervalKm,
    this.intervalMonths,
  });

  final String operationId;
  final int? intervalKm;
  final int? intervalMonths;

  factory ModelAdjustment.fromMap(Map<String, dynamic> m) => ModelAdjustment(
        operationId: m['operation_id'] as String,
        intervalKm: (m['interval_km'] as num?)?.toInt(),
        intervalMonths: (m['interval_months'] as num?)?.toInt(),
      );
}
