/// Registro de un gasto pagado a un proveedor en un corte.
class CorteGastoModel {
  final int? id;
  final int? corteId;
  final int? proveedorId;
  final String proveedorNombre;
  final double monto;

  const CorteGastoModel({
    this.id,
    this.corteId,
    this.proveedorId,
    required this.proveedorNombre,
    required this.monto,
  });

  factory CorteGastoModel.fromMap(Map<String, dynamic> map) {
    return CorteGastoModel(
      id: map['id'] as int?,
      corteId: map['corte_id'] as int?,
      proveedorId: map['proveedor_id'] as int?,
      proveedorNombre: (map['proveedor_nombre'] as String?) ?? '',
      monto: (map['monto'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap(int parentCorteId, int resolvedProveedorId) {
    return {
      if (id != null) 'id': id,
      'corte_id': parentCorteId,
      'proveedor_id': resolvedProveedorId,
      'monto': monto < 0 ? 0.0 : monto,
    };
  }
}
