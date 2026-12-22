/// Un véhicule de l'utilisateur (table `vehicles`).
class Vehicle {
  const Vehicle({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    required this.lastKm,
    required this.lastKmDate,
    required this.kmPerDay,
    this.engine,
    this.vin,
  });

  final String id;
  final String brand;
  final String model;
  final int year;
  final String? engine;
  final String? vin;

  /// Dernier kilométrage saisi, et la date de cette saisie.
  final int lastKm;
  final DateTime lastKmDate;

  /// Rythme moyen d'utilisation, réestimé à chaque mise à jour du km.
  final double kmPerDay;

  String get title => '$brand $model · $year';

  factory Vehicle.fromMap(Map<String, dynamic> m) => Vehicle(
        id: m['id'] as String,
        brand: m['brand'] as String,
        model: m['model'] as String,
        year: (m['year'] as num).toInt(),
        engine: m['engine'] as String?,
        vin: m['vin'] as String?,
        lastKm: (m['last_km'] as num).toInt(),
        lastKmDate: DateTime.parse(m['last_km_date'] as String),
        kmPerDay: (m['km_per_day'] as num).toDouble(),
      );
}
