/// Desglose de una denominación de moneda dentro de un corte.
class CorteMonedaModel {
  final int? id;
  final int? corteId;
  final double denominacion;
  final double total;

  const CorteMonedaModel({
    this.id,
    this.corteId,
    required this.denominacion,
    required this.total,
  });

  /// Denominaciones fijas de monedas ($0.50 a $10, sin $20).
  static const List<double> denominaciones = [0.5, 1, 2, 5, 10];

  factory CorteMonedaModel.fromMap(Map<String, dynamic> map) {
    return CorteMonedaModel(
      id: map['id'] as int?,
      corteId: map['corte_id'] as int?,
      denominacion: (map['denominacion'] as num).toDouble(),
      total: (map['total'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap(int parentCorteId) {
    return {
      if (id != null) 'id': id,
      'corte_id': parentCorteId,
      'denominacion': denominacion,
      'total': total < 0 ? 0.0 : total,
    };
  }
}
