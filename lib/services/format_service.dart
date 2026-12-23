import 'package:intl/intl.dart';

/// Utilidades simples de formato para moneda y fechas.
class FormatService {
  FormatService._();

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'es_MX',
    symbol: '\$',
    decimalDigits: 2,
  );

  static String moneda(double value) => _currency.format(value);

  /// Convierte DateTime a formato SQLite YYYY-MM-DD.
  static String fechaSql(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Convierte YYYY-MM-DD a DateTime local.
  static DateTime parseFechaSql(String fecha) {
    final parts = fecha.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Formato legible en español: ej. "Sáb 19 Dic 2026".
  static String fechaLegible(String fechaSql) {
    final dt = parseFechaSql(fechaSql);
    final raw = DateFormat('EEE d MMM yyyy', 'es_MX').format(dt);
    return raw.isEmpty ? raw : '${raw[0].toUpperCase()}${raw.substring(1)}';
  }

  /// Formato corto para rangos: ej. "14 Dic - 20 Dic".
  static String rangoCorto(DateTime inicio, DateTime fin) {
    final f = DateFormat('d MMM', 'es_MX');
    return '${f.format(inicio)} - ${f.format(fin)}';
  }

  /// Etiqueta de denominación de moneda: "$0.50" o "$5".
  static String etiquetaMoneda(double denom) {
    if (denom < 1) {
      return '\$${denom.toStringAsFixed(2)}';
    }
    return '\$${denom.toInt()}';
  }
}
