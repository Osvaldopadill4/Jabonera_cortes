import 'package:flutter/foundation.dart';

import '../models/corte_caja_model.dart';
import '../models/dashboard_resumen_model.dart';
import '../services/database_service.dart';
import '../services/format_service.dart';

/// Controlador del dashboard semanal (Lunes a Domingo de la semana actual).
class DashboardController extends ChangeNotifier {
  final DatabaseService _db;

  DashboardResumenModel resumen = DashboardResumenModel.empty();
  bool cargando = false;

  DashboardController(this._db);

  static const _nombresDias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  Future<void> cargarSemanaActual() async {
    cargando = true;
    notifyListeners();

    final hoy = DateTime.now();
    final hoyLimpio = DateTime(hoy.year, hoy.month, hoy.day);
    final inicioSemana = hoyLimpio.subtract(Duration(days: hoyLimpio.weekday - 1));
    final finSemana = inicioSemana.add(const Duration(days: 6));

    final cortesSemana = await _db.obtenerCortesPorRango(
      fechaInicio: FormatService.fechaSql(inicioSemana),
      fechaFin: FormatService.fechaSql(finSemana),
    );
    final recientes = await _db.obtenerCortesRecientes(limit: 5);

    double ventasSemana = 0;
    double gastosSemana = 0;
    double balanceSemana = 0;

    final hoyStr = FormatService.fechaSql(hoyLimpio);
    bool hoyMatutino = false;
    bool hoyVespertino = false;

    final ventasPorDia = <String, double>{};
    final gastosPorDia = <String, double>{};

    for (final c in cortesSemana) {
      ventasSemana += c.totalVentas;
      gastosSemana += c.totalGastos;
      balanceSemana += c.balanceGeneral;

      ventasPorDia[c.fecha] = (ventasPorDia[c.fecha] ?? 0) + c.totalVentas;
      gastosPorDia[c.fecha] = (gastosPorDia[c.fecha] ?? 0) + c.totalGastos;

      if (c.fecha == hoyStr) {
        if (c.turno == TurnoCorte.matutino) hoyMatutino = true;
        if (c.turno == TurnoCorte.vespertino) hoyVespertino = true;
      }
    }

    final dias = List.generate(7, (i) {
      final d = inicioSemana.add(Duration(days: i));
      final fSql = FormatService.fechaSql(d);
      return DiaResumenModel(
        fecha: fSql,
        diaCorto: _nombresDias[i],
        ventas: ventasPorDia[fSql] ?? 0,
        gastos: gastosPorDia[fSql] ?? 0,
      );
    });

    resumen = DashboardResumenModel(
      inicioSemana: inicioSemana,
      finSemana: finSemana,
      ventasSemana: ventasSemana,
      gastosSemana: gastosSemana,
      balanceSemana: balanceSemana,
      cortesRegistrados: cortesSemana.length,
      hoyMatutinoHecho: hoyMatutino,
      hoyVespertinoHecho: hoyVespertino,
      dias: dias,
      recientes: recientes,
    );

    cargando = false;
    notifyListeners();
  }
}
