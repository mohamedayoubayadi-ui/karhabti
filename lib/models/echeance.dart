import '../core/format.dart';
import 'maintenance_record.dart';
import 'operation.dart';

/// Statut d'une échéance. L'ordre des valeurs est l'ordre d'affichage
/// du plan : le plus urgent en premier.
enum Statut { enRetard, bientot, inconnu, ok }

/// Résultat du calcul pour une opération. Jamais stockée : on la recalcule.
class Echeance {
  const Echeance({
    required this.operation,
    required this.statut,
    this.dernier,
    this.echeanceKm,
    this.echeanceDate,
    this.kmRestants,
    this.joursRestants,
    this.fracKm,
    this.fracTemps,
  });

  final Operation operation;
  final Statut statut;

  /// Dernier entretien connu de cette opération (null = à saisir).
  final MaintenanceRecord? dernier;
  final int? echeanceKm;
  final DateTime? echeanceDate;
  final int? kmRestants;
  final int? joursRestants;

  /// Part d'intervalle restante (1 = tout, 0 = échéance, < 0 = dépassé).
  final double? fracKm;
  final double? fracTemps;

  /// La plus petite part restante : c'est elle qui décide du statut.
  double get urgence {
    final fractions = <double>[
      if (fracKm != null) fracKm!,
      if (fracTemps != null) fracTemps!,
    ];
    if (fractions.isEmpty) return double.infinity;
    return fractions.reduce((a, b) => a < b ? a : b);
  }

  /// Texte court affiché sous le nom de l'opération.
  String get resume {
    if (statut == Statut.inconnu) return 'Dernier entretien à saisir';
    final parKm =
        fracKm != null && (fracTemps == null || fracKm! <= fracTemps!);
    if (parKm) {
      final r = kmRestants!;
      if (r > 0) return 'dans ${formatKm(r)} km';
      if (r == 0) return 'à faire maintenant';
      return 'dépassé de ${formatKm(-r)} km';
    }
    final j = joursRestants;
    if (j == null) return '';
    if (j > 0) return 'dans $j jours';
    if (j == 0) return 'à faire aujourd’hui';
    return 'dépassé de ${-j} jours';
  }
}
