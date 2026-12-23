import 'corte_caja_model.dart';

/// Resumen diario para la gráfica semanal del dashboard.
class DiaResumenModel {
  final String fecha; // YYYY-MM-DD
  final String diaCorto; // Lun, Mar, ...
  final double ventas;
  final double gastos;

  const DiaResumenModel({
    required this.fecha,
    required this.diaCorto,
    required this.ventas,
    required this.gastos,
  });
}

/// Datos agregados de la semana actual para el dashboard.
class DashboardResumenModel {
  final DateTime inicioSemana;
  final DateTime finSemana;
  final double ventasSemana;
  final double gastosSemana;
  final double balanceSemana;
  final int cortesRegistrados;
  final bool hoyMatutinoHecho;
  final bool hoyVespertinoHecho;
  final List<DiaResumenModel> dias;
  final List<CorteCajaModel> recientes;

  const DashboardResumenModel({
    required this.inicioSemana,
    required this.finSemana,
    required this.ventasSemana,
    required this.gastosSemana,
    required this.balanceSemana,
    required this.cortesRegistrados,
    required this.hoyMatutinoHecho,
    required this.hoyVespertinoHecho,
    required this.dias,
    required this.recientes,
  });

  factory DashboardResumenModel.empty() {
    final now = DateTime.now();
    return DashboardResumenModel(
      inicioSemana: now,
      finSemana: now,
      ventasSemana: 0,
      gastosSemana: 0,
      balanceSemana: 0,
      cortesRegistrados: 0,
      hoyMatutinoHecho: false,
      hoyVespertinoHecho: false,
      dias: const [],
      recientes: const [],
    );
  }
}
