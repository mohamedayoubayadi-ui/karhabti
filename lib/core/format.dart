/// Formats d'affichage partagés par les écrans et les modèles.

/// 48200 -> "48 200"
String formatKm(int km) {
  final groupes = km.abs().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (m) => ' ',
      );
  return km < 0 ? '-$groupes' : groupes;
}

String _deux(int n) => n.toString().padLeft(2, '0');

/// 2026-11-28 -> "28/11/2026"
String formatDate(DateTime d) => '${_deux(d.day)}/${_deux(d.month)}/${d.year}';

/// 2026-11-28 -> "2026-11-28" (format attendu par les colonnes `date`)
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_deux(d.month)}-${_deux(d.day)}';
