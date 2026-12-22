import '../models/echeance.dart';
import '../models/maintenance_record.dart';
import '../models/operation.dart';
import '../models/vehicle.dart';

/// Moteur de règles de Karhabti : calcule les échéances d'entretien.
/// Dart pur, sans dépendance Flutter : il se teste sans émulateur.
class RulesEngine {
  const RulesEngine({this.leadDays = 7});

  /// Un entretien est « bientôt » sous 10 % de son intervalle restant.
  static const double seuilBientot = 0.10;
  static const double joursParMois = 30.4375;

  /// Combien de jours avant l'échéance on prévient l'utilisateur.
  final int leadDays;

  /// Kilométrage estimé aujourd'hui, d'après le rythme habituel.
  int kmEstime(Vehicle v, DateTime now) {
    final jours = joursEntre(v.lastKmDate, now);
    if (jours <= 0) return v.lastKm;
    return v.lastKm + (v.kmPerDay * jours).round();
  }

  /// Échéance d'une opération : le premier seuil atteint (km ou mois) gagne.
  Echeance calculerEcheance(
    Vehicle v,
    Operation op,
    MaintenanceRecord? dernier,
    DateTime now,
  ) {
    if (dernier == null) {
      return Echeance(operation: op, statut: Statut.inconnu);
    }

    int? echeanceKm;
    int? kmRestants;
    double? fracKm;
    final intervalKm = op.intervalKm;
    if (intervalKm != null) {
      echeanceKm = dernier.km + intervalKm;
      kmRestants = echeanceKm - kmEstime(v, now);
      fracKm = kmRestants / intervalKm;
    }

    DateTime? echeanceDate;
    int? joursRestants;
    double? fracTemps;
    final intervalMois = op.intervalMonths;
    if (intervalMois != null) {
      echeanceDate = ajouterMois(dernier.doneOn, intervalMois);
      joursRestants = joursEntre(now, echeanceDate);
      fracTemps = joursRestants / (intervalMois * joursParMois);
    }

    final urgence = [
      if (fracKm != null) fracKm,
      if (fracTemps != null) fracTemps,
    ].fold<double>(double.infinity, (a, b) => a < b ? a : b);

    final Statut statut;
    if (urgence <= 0) {
      statut = Statut.enRetard;
    } else if (urgence < seuilBientot) {
      statut = Statut.bientot;
    } else {
      statut = Statut.ok;
    }

    return Echeance(
      operation: op,
      statut: statut,
      dernier: dernier,
      echeanceKm: echeanceKm,
      echeanceDate: echeanceDate,
      kmRestants: kmRestants,
      joursRestants: joursRestants,
      fracKm: fracKm,
      fracTemps: fracTemps,
    );
  }

  /// Plan complet d'un véhicule, trié du plus urgent au moins urgent.
  List<Echeance> echeancesDuVehicule(
    Vehicle v,
    List<Operation> operations,
    List<MaintenanceRecord> entretiens,
    DateTime now,
  ) {
    final dernierParOperation = <String, MaintenanceRecord>{};
    for (final r in entretiens) {
      final actuel = dernierParOperation[r.operationId];
      if (actuel == null || r.doneOn.isAfter(actuel.doneOn)) {
        dernierParOperation[r.operationId] = r;
      }
    }

    final plan = [
      for (final op in operations)
        if (op.intervalKm != null || op.intervalMonths != null)
          calculerEcheance(v, op, dernierParOperation[op.id], now),
    ];
    plan.sort((a, b) {
      final parStatut = a.statut.index.compareTo(b.statut.index);
      return parStatut != 0 ? parStatut : a.urgence.compareTo(b.urgence);
    });
    return plan;
  }

  /// Quand envoyer la notification ? `null` = pas de rappel à programmer.
  DateTime? dateRappel(Echeance e, Vehicle v, DateTime now) {
    if (e.statut == Statut.inconnu) return null;

    final aujourdhui = DateTime(now.year, now.month, now.day);
    final candidats = <DateTime>[];
    if (e.echeanceDate != null) candidats.add(e.echeanceDate!);
    if (e.kmRestants != null && v.kmPerDay > 0) {
      final jours = (e.kmRestants! / v.kmPerDay).floor();
      candidats.add(aujourdhui.add(Duration(days: jours)));
    }
    if (candidats.isEmpty) return null;

    candidats.sort();
    final due = candidats.first; // la première échéance atteinte
    var rappel = DateTime(due.year, due.month, due.day - leadDays, 9);
    if (!rappel.isAfter(now)) {
      // Déjà trop tard pour prévenir à l'avance.
      if (e.statut == Statut.ok) return null;
      rappel = DateTime(now.year, now.month, now.day + 1, 9);
    }
    return rappel;
  }

  /// Réestime le rythme (km/jour) à chaque nouvelle saisie du kilométrage.
  /// Lissage : moitié ancienne valeur, moitié nouvelle mesure.
  double nouveauKmParJour({
    required double ancien,
    required int ancienKm,
    required DateTime ancienneDate,
    required int nouveauKm,
    required DateTime nouvelleDate,
  }) {
    final jours = joursEntre(ancienneDate, nouvelleDate);
    if (jours < 7 || nouveauKm <= ancienKm) return ancien; // mesure peu fiable
    final mesure = (nouveauKm - ancienKm) / jours;
    return 0.5 * ancien + 0.5 * mesure;
  }

  /// Nombre de jours calendaires entre deux dates (sans effet d'heure d'été).
  static int joursEntre(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day)
          .difference(DateTime.utc(a.year, a.month, a.day))
          .inDays;

  /// 31 janvier + 1 mois = 28 février : on borne au dernier jour du mois.
  static DateTime ajouterMois(DateTime d, int mois) {
    final total = d.month - 1 + mois;
    final annee = d.year + total ~/ 12;
    final m = total % 12 + 1;
    final dernierJour = DateTime(annee, m + 1, 0).day;
    return DateTime(annee, m, d.day > dernierJour ? dernierJour : d.day);
  }
}
