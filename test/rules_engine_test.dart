import 'package:flutter_test/flutter_test.dart';
import 'package:karhabti/models/echeance.dart';
import 'package:karhabti/models/maintenance_record.dart';
import 'package:karhabti/models/operation.dart';
import 'package:karhabti/models/vehicle.dart';
import 'package:karhabti/services/rules_engine.dart';

void main() {
  const moteur = RulesEngine();
  final maintenant = DateTime(2026, 6, 1);

  Vehicle voiture({int km = 50000, double parJour = 40, DateTime? date}) =>
      Vehicle(
        id: 'v1',
        brand: 'Peugeot',
        model: '208',
        year: 2019,
        lastKm: km,
        lastKmDate: date ?? maintenant,
        kmPerDay: parJour,
      );

  const vidange = Operation(
      id: 'op1', name: 'Vidange', intervalKm: 10000, intervalMonths: 12);

  MaintenanceRecord fait(DateTime date, int km) => MaintenanceRecord(
      id: 'r1', vehicleId: 'v1', operationId: 'op1', doneOn: date, km: km);

  test('km estimé = dernier km + rythme × jours écoulés', () {
    final v = voiture(date: DateTime(2026, 5, 22)); // 10 jours avant
    expect(moteur.kmEstime(v, maintenant), 50400);
  });

  test('sans entretien connu : statut inconnu', () {
    final e = moteur.calculerEcheance(voiture(), vidange, null, maintenant);
    expect(e.statut, Statut.inconnu);
  });

  test('statut OK quand il reste beaucoup de km et de temps', () {
    final e = moteur.calculerEcheance(
        voiture(), vidange, fait(DateTime(2026, 5, 1), 48000), maintenant);
    expect(e.statut, Statut.ok);
    expect(e.echeanceKm, 58000);
    expect(e.kmRestants, 8000);
  });

  test('BIENTÔT sous 10 % de l’intervalle restant', () {
    final e = moteur.calculerEcheance(
        voiture(), vidange, fait(DateTime(2026, 5, 1), 40500), maintenant);
    expect(e.kmRestants, 500); // 5 % de 10 000
    expect(e.statut, Statut.bientot);
  });

  test('EN RETARD quand le km est dépassé', () {
    final e = moteur.calculerEcheance(
        voiture(), vidange, fait(DateTime(2026, 5, 1), 38000), maintenant);
    expect(e.kmRestants, -2000);
    expect(e.statut, Statut.enRetard);
    expect(e.resume, 'dépassé de 2 000 km');
  });

  test('le temps décide quand il est atteint avant le km', () {
    final e = moteur.calculerEcheance(
        voiture(), vidange, fait(DateTime(2025, 5, 1), 49000), maintenant);
    expect(e.kmRestants, 9000); // largement OK en km
    expect(e.statut, Statut.enRetard); // mais 12 mois dépassés
    expect(e.resume, 'dépassé de 31 jours');
  });

  test('fin de mois : 31 janvier + 1 mois = 28 février', () {
    expect(RulesEngine.ajouterMois(DateTime(2026, 1, 31), 1),
        DateTime(2026, 2, 28));
    expect(RulesEngine.ajouterMois(DateTime(2026, 11, 15), 3),
        DateTime(2027, 2, 15));
  });

  test('le plan est trié : en retard avant bientôt avant ok', () {
    const air = Operation(id: 'op2', name: 'Filtre à air', intervalKm: 20000);
    final entretiens = [
      fait(DateTime(2026, 5, 1), 48000),
      MaintenanceRecord(
          id: 'r2',
          vehicleId: 'v1',
          operationId: 'op2',
          doneOn: DateTime(2024, 1, 1),
          km: 29000),
    ];
    final plan =
        moteur.echeancesDuVehicule(voiture(), [vidange, air], entretiens, maintenant);
    expect(plan.first.operation.id, 'op2'); // 29 000 + 20 000 < 50 000
    expect(plan.first.statut, Statut.enRetard);
    expect(plan.last.statut, Statut.ok);
  });

  test('on retient le dernier entretien d’une opération', () {
    final entretiens = [
      fait(DateTime(2024, 1, 1), 20000),
      fait(DateTime(2026, 5, 1), 48000),
    ];
    final plan =
        moteur.echeancesDuVehicule(voiture(), [vidange], entretiens, maintenant);
    expect(plan.single.dernier!.km, 48000);
  });

  test('rythme : lissé, et ignoré si la mesure est peu fiable', () {
    final r = moteur.nouveauKmParJour(
        ancien: 40,
        ancienKm: 50000,
        ancienneDate: DateTime(2026, 5, 1),
        nouveauKm: 50600,
        nouvelleDate: DateTime(2026, 5, 21)); // 30 km/j mesurés
    expect(r, 35);
    final trop_court = moteur.nouveauKmParJour(
        ancien: 40,
        ancienKm: 50000,
        ancienneDate: DateTime(2026, 5, 1),
        nouveauKm: 50900,
        nouvelleDate: DateTime(2026, 5, 3));
    expect(trop_court, 40);
  });

  test('rappel programmé 7 jours avant, à 9 h', () {
    final e = moteur.calculerEcheance(
        voiture(), vidange, fait(DateTime(2025, 7, 1), 45000), maintenant);
    // échéance date : 1er juillet 2026 -> rappel le 24 juin à 9 h
    final quand = moteur.dateRappel(e, voiture(), maintenant);
    expect(quand, DateTime(2026, 6, 24, 9));
  });

  test('pas de rappel pour une échéance inconnue', () {
    final e = moteur.calculerEcheance(voiture(), vidange, null, maintenant);
    expect(moteur.dateRappel(e, voiture(), maintenant), isNull);
  });
}
