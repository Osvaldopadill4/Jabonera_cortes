import 'corte_billete_model.dart';
import 'corte_gasto_model.dart';
import 'corte_moneda_model.dart';

/// Turnos permitidos por día.
enum TurnoCorte {
  matutino('Matutino'),
  vespertino('Vespertino');

  final String label;
  const TurnoCorte(this.label);

  static TurnoCorte fromString(String value) {
    return value == 'Vespertino' ? TurnoCorte.vespertino : TurnoCorte.matutino;
  }
}

/// Modelo principal del corte de caja (guarda los totales una sola vez).
class CorteCajaModel {
  final int? id;
  final String fecha; // Formato YYYY-MM-DD
  final TurnoCorte turno;
  final int? encargadoId;
  final String encargadoNombre;
  final double totalBilletes;
  final double totalMonedas;
  final double totalVentas; // totalBilletes + totalMonedas
  final double totalGastos; // Informativo
  final double balanceGeneral; // totalVentas - totalGastos
  final String createdAt;
  final String updatedAt;

  const CorteCajaModel({
    this.id,
    required this.fecha,
    required this.turno,
    this.encargadoId,
    required this.encargadoNombre,
    required this.totalBilletes,
    required this.totalMonedas,
    required this.totalVentas,
    required this.totalGastos,
    required this.balanceGeneral,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CorteCajaModel.fromMap(Map<String, dynamic> map) {
    return CorteCajaModel(
      id: map['id'] as int?,
      fecha: map['fecha'] as String,
      turno: TurnoCorte.fromString(map['turno'] as String),
      encargadoId: map['encargado_id'] as int?,
      encargadoNombre: (map['encargado_nombre'] as String?) ?? '',
      totalBilletes: (map['total_billetes'] as num).toDouble(),
      totalMonedas: (map['total_monedas'] as num).toDouble(),
      totalVentas: (map['total_ventas'] as num).toDouble(),
      totalGastos: (map['total_gastos'] as num).toDouble(),
      balanceGeneral: (map['balance_general'] as num).toDouble(),
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toMap(int resolvedEncargadoId) {
    return {
      if (id != null) 'id': id,
      'fecha': fecha,
      'turno': turno.label,
      'encargado_id': resolvedEncargadoId,
      'total_billetes': totalBilletes,
      'total_monedas': totalMonedas,
      'total_ventas': totalVentas,
      'total_gastos': totalGastos,
      'balance_general': balanceGeneral,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

/// Agrupa el corte principal junto con sus tablas de desglose.
class CorteCompletoModel {
  final CorteCajaModel corte;
  final List<CorteBilleteModel> billetes;
  final List<CorteMonedaModel> monedas;
  final List<CorteGastoModel> gastos;

  const CorteCompletoModel({
    required this.corte,
    required this.billetes,
    required this.monedas,
    required this.gastos,
  });
}
