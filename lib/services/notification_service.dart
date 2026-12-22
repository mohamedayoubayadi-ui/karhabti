import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/echeance.dart';
import '../models/vehicle.dart';
import 'rules_engine.dart';

/// Identifiant stable d'une notification : même véhicule + même opération
/// = même id, ce qui permet d'annuler puis de reprogrammer sans doublon.
int stableId(String texte) {
  var h = 0x811C9DC5; // FNV-1a
  for (final c in texte.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h & 0x7FFFFFFF;
}

/// Notifications locales : aucun serveur, tout est programmé sur le téléphone.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _pret = false;

  Future<void> init() async {
    if (kIsWeb) return; // pas de notifications locales sur le web
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Tunis'));
    const reglages = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(reglages);
    _pret = true;
  }

  /// Demande l'autorisation d'afficher des notifications.
  Future<bool> demanderAutorisation() async {
    if (!_pret) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final accordeAndroid = await android?.requestNotificationsPermission();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final accordeIos =
        await ios?.requestPermissions(alert: true, badge: true, sound: true);
    return accordeAndroid ?? accordeIos ?? false;
  }

  /// Annule puis reprogramme les rappels de tout le plan d'un véhicule.
  Future<void> replanifier(
    Vehicle v,
    List<Echeance> plan,
    RulesEngine moteur, {
    DateTime? maintenant,
  }) async {
    if (!_pret) return;
    final now = maintenant ?? DateTime.now();
    for (final e in plan) {
      final id = stableId('${v.id}:${e.operation.id}');
      await _plugin.cancel(id);
      final quand = moteur.dateRappel(e, v, now);
      if (quand == null) continue;
      await _planifier(
        id: id,
        titre: '${v.brand} ${v.model} : ${e.operation.name}',
        corps: e.statut == Statut.enRetard
            ? 'Échéance dépassée (${e.resume}).'
            : 'À prévoir bientôt (${e.resume}).',
        quand: quand,
      );
    }
  }

  Future<void> _planifier({
    required int id,
    required String titre,
    required String corps,
    required DateTime quand,
  }) async {
    await _plugin.zonedSchedule(
      id,
      titre,
      corps,
      tz.TZDateTime.from(quand, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'entretien',
          'Rappels d’entretien',
          channelDescription: 'Prévient avant une échéance d’entretien',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      // Inexact : évite la permission « alarmes exactes », inutile ici.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
