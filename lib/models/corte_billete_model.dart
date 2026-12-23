/// Desglose de una denominación de billete dentro de un corte.
class CorteBilleteModel {
  final int? id;
  final int? corteId;
  final int denominacion;
  final int cantidad;
  final double subtotal;

  const CorteBilleteModel({
    this.id,
    this.corteId,
    required this.denominacion,
    required this.cantidad,
    required this.subtotal,
  });

  /// Denominaciones fijas de billetes soportadas.
  static const List<int> denominaciones = [20, 50, 100, 200, 500, 1000];

  factory CorteBilleteModel.calcular({
    int? id,
    int? corteId,
    required int denominacion,
    required int cantidad,
  }) {
    final safeCantidad = cantidad < 0 ? 0 : cantidad;
    return CorteBilleteModel(
      id: id,
      corteId: corteId,
      denominacion: denominacion,
      cantidad: safeCantidad,
      subtotal: (denominacion * safeCantidad).toDouble(),
    );
  }

  factory CorteBilleteModel.fromMap(Map<String, dynamic> map) {
    return CorteBilleteModel(
      id: map['id'] as int?,
      corteId: map['corte_id'] as int?,
      denominacion: map['denominacion'] as int,
      cantidad: map['cantidad'] as int,
      subtotal: (map['subtotal'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap(int parentCorteId) {
    return {
      if (id != null) 'id': id,
      'corte_id': parentCorteId,
      'denominacion': denominacion,
      'cantidad': cantidad,
      'subtotal': subtotal,
    };
  }
}
