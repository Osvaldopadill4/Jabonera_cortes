import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../models/corte_caja_model.dart';
import '../services/database_service.dart';
import '../services/format_service.dart';

/// Tipos de filtro soportados en el historial.
enum FiltroHistorial { dia, semana, mes }

/// Controlador del historial de cortes (filtros por día, semana y mes).
class HistorialController extends ChangeNotifier {
  final DatabaseService _db;

  FiltroHistorial filtro = FiltroHistorial.semana;
  DateTime fechaReferencia = DateTime.now();
  List<CorteCajaModel> cortes = [];
  bool cargando = false;

  HistorialController(this._db);

  DateTime get inicioRango {
    final base = DateTime(fechaReferencia.year, fechaReferencia.month, fechaReferencia.day);
    switch (filtro) {
      case FiltroHistorial.dia:
        return base;
      case FiltroHistorial.semana:
        return base.subtract(Duration(days: base.weekday - 1));
      case FiltroHistorial.mes:
        return DateTime(base.year, base.month, 1);
    }
  }

  DateTime get finRango {
    switch (filtro) {
      case FiltroHistorial.dia:
        return inicioRango;
      case FiltroHistorial.semana:
        return inicioRango.add(const Duration(days: 6));
      case FiltroHistorial.mes:
        return DateTime(fechaReferencia.year, fechaReferencia.month + 1, 0);
    }
  }

  String get etiquetaPeriodo {
    switch (filtro) {
      case FiltroHistorial.dia:
        return FormatService.fechaLegible(FormatService.fechaSql(inicioRango));
      case FiltroHistorial.semana:
        return FormatService.rangoCorto(inicioRango, finRango);
      case FiltroHistorial.mes:
        final raw = DateFormat('MMMM yyyy', 'es_MX').format(inicioRango);
        return raw.isEmpty ? raw : '${raw[0].toUpperCase()}${raw.substring(1)}';
    }
  }

  /// Agrupa los cortes por fecha para mostrar ambos turnos juntos.
  Map<String, List<CorteCajaModel>> get cortesAgrupadosPorFecha {
    final map = <String, List<CorteCajaModel>>{};
    for (final c in cortes) {
      map.putIfAbsent(c.fecha, () => []).add(c);
    }
    return map;
  }

  double get sumaVentasPeriodo => cortes.fold(0, (s, c) => s + c.totalVentas);
  double get sumaGastosPeriodo => cortes.fold(0, (s, c) => s + c.totalGastos);
  double get sumaBalancePeriodo => cortes.fold(0, (s, c) => s + c.balanceGeneral);

  Future<void> cargar() async {
    cargando = true;
    notifyListeners();

    cortes = await _db.obtenerCortesPorRango(
      fechaInicio: FormatService.fechaSql(inicioRango),
      fechaFin: FormatService.fechaSql(finRango),
    );

    cargando = false;
    notifyListeners();
  }

  Future<void> cambiarFiltro(FiltroHistorial nuevo) async {
    if (filtro == nuevo) return;
    filtro = nuevo;
    await cargar();
  }

  Future<void> seleccionarFecha(DateTime nuevaFecha) async {
    fechaReferencia = DateTime(nuevaFecha.year, nuevaFecha.month, nuevaFecha.day);
    await cargar();
  }

  Future<void> moverPeriodo(int direccion) async {
    switch (filtro) {
      case FiltroHistorial.dia:
        fechaReferencia = fechaReferencia.add(Duration(days: direccion));
        break;
      case FiltroHistorial.semana:
        fechaReferencia = fechaReferencia.add(Duration(days: 7 * direccion));
        break;
      case FiltroHistorial.mes:
        fechaReferencia = DateTime(fechaReferencia.year, fechaReferencia.month + direccion, 1);
        break;
    }
    await cargar();
  }

  Future<CorteCompletoModel?> obtenerDetalle(int corteId) {
    return _db.obtenerCorteCompleto(corteId);
  }

  Future<void> eliminarCorte(int corteId) async {
    await _db.eliminarCorte(corteId);
    await cargar();
  }
}
