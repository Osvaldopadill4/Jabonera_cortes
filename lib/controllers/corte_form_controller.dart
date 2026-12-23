import 'package:flutter/foundation.dart';

import '../models/corte_billete_model.dart';
import '../models/corte_caja_model.dart';
import '../models/corte_gasto_model.dart';
import '../models/corte_moneda_model.dart';
import '../services/database_service.dart';
import '../services/format_service.dart';

/// Controlador para capturar o editar un corte de caja con cálculos en vivo.
class CorteFormController extends ChangeNotifier {
  /// Límites de seguridad para evitar desbordamientos numéricos y de interfaz.
  static const int maxDigitosBillete = 5;
  static const int maxCantidadBillete = 99999;
  static const int maxDigitosEnterosMoneda = 6;
  static const double maxMontoMoneda = 999999.99;
  static const int maxDigitosEnterosGasto = 7;
  static const double maxMontoGasto = 9999999.99;
  static const int maxLongitudNombre = 60;

  final DatabaseService _db;

  int? editingId;
  String? editingCreatedAt;
  DateTime fecha = DateTime.now();
  TurnoCorte turno = TurnoCorte.matutino;
  String encargado = '';

  // Cantidad de billetes por denominación (20..1000).
  final Map<int, int> cantidadesBilletes = {
    for (final d in CorteBilleteModel.denominaciones) d: 0,
  };

  // Monto total directo por moneda (0.5..10).
  final Map<double, double> totalesMonedas = {
    for (final d in CorteMonedaModel.denominaciones) d: 0.0,
  };

  // Lista dinámica de gastos del turno.
  final List<CorteGastoModel> gastos = [];

  bool guardando = false;

  CorteFormController(this._db);

  bool get esEdicion => editingId != null;

  double get totalBilletes {
    double sum = 0;
    cantidadesBilletes.forEach((denom, qty) => sum += denom * qty);
    return sum;
  }

  double get totalMonedas {
    double sum = 0;
    for (final val in totalesMonedas.values) {
      sum += val;
    }
    return sum;
  }

  /// Ventas = Billetes + Monedas.
  double get totalVentas => totalBilletes + totalMonedas;

  /// Gastos (dato informativo).
  double get totalGastos {
    double sum = 0;
    for (final g in gastos) {
      sum += g.monto;
    }
    return sum;
  }

  /// Balance general (Opción B) = Total Ventas - Total Gastos.
  double get balanceGeneral => totalVentas - totalGastos;

  void setFecha(DateTime nuevaFecha) {
    fecha = DateTime(nuevaFecha.year, nuevaFecha.month, nuevaFecha.day);
    notifyListeners();
  }

  void setTurno(TurnoCorte nuevoTurno) {
    turno = nuevoTurno;
    notifyListeners();
  }

  void setEncargado(String nombre) {
    encargado = nombre.length > maxLongitudNombre
        ? nombre.substring(0, maxLongitudNombre)
        : nombre;
    notifyListeners();
  }

  void setCantidadBillete(int denominacion, int cantidad) {
    final safe = cantidad < 0
        ? 0
        : (cantidad > maxCantidadBillete ? maxCantidadBillete : cantidad);
    cantidadesBilletes[denominacion] = safe;
    notifyListeners();
  }

  void setTotalMoneda(double denominacion, double monto) {
    if (!monto.isFinite || monto < 0) {
      totalesMonedas[denominacion] = 0.0;
    } else {
      final acotado = monto > maxMontoMoneda ? maxMontoMoneda : monto;
      totalesMonedas[denominacion] = (acotado * 100).roundToDouble() / 100;
    }
    notifyListeners();
  }

  void agregarGasto(String proveedor, double monto) {
    final limpio = proveedor.trim();
    if (limpio.isEmpty || !monto.isFinite || monto <= 0) return;
    final nombreSeguro = limpio.length > maxLongitudNombre
        ? limpio.substring(0, maxLongitudNombre)
        : limpio;
    final montoAcotado = monto > maxMontoGasto ? maxMontoGasto : monto;
    final montoRedondeado = (montoAcotado * 100).roundToDouble() / 100;
    gastos.add(CorteGastoModel(proveedorNombre: nombreSeguro, monto: montoRedondeado));
    notifyListeners();
  }

  void eliminarGasto(int index) {
    if (index < 0 || index >= gastos.length) return;
    gastos.removeAt(index);
    notifyListeners();
  }

  /// Carga un corte existente para editarlo.
  void cargarParaEdicion(CorteCompletoModel data) {
    editingId = data.corte.id;
    editingCreatedAt = data.corte.createdAt;
    fecha = FormatService.parseFechaSql(data.corte.fecha);
    turno = data.corte.turno;
    encargado = data.corte.encargadoNombre;

    for (final d in CorteBilleteModel.denominaciones) {
      cantidadesBilletes[d] = 0;
    }
    for (final b in data.billetes) {
      if (cantidadesBilletes.containsKey(b.denominacion)) {
        cantidadesBilletes[b.denominacion] = b.cantidad;
      }
    }

    for (final d in CorteMonedaModel.denominaciones) {
      totalesMonedas[d] = 0.0;
    }
    for (final m in data.monedas) {
      if (totalesMonedas.containsKey(m.denominacion)) {
        totalesMonedas[m.denominacion] = m.total;
      }
    }

    gastos
      ..clear()
      ..addAll(data.gastos);

    notifyListeners();
  }

  /// Reinicia el formulario para capturar un corte nuevo.
  void limpiar() {
    editingId = null;
    editingCreatedAt = null;
    fecha = DateTime.now();
    turno = TurnoCorte.matutino;
    encargado = '';
    for (final d in CorteBilleteModel.denominaciones) {
      cantidadesBilletes[d] = 0;
    }
    for (final d in CorteMonedaModel.denominaciones) {
      totalesMonedas[d] = 0.0;
    }
    gastos.clear();
    notifyListeners();
  }

  /// Verifica si [monto] es múltiplo exacto de la denominación de moneda (en centavos).
  static bool esMultiploExactoMoneda(double denominacion, double monto) {
    if (!monto.isFinite || monto < 0) return false;
    if (monto == 0) return true;
    final denomCents = (denominacion * 100).round();
    final montoCents = (monto * 100).round();
    if (denomCents <= 0) return false;
    return (monto * 100 - montoCents).abs() < 1e-6 && montoCents % denomCents == 0;
  }

  /// Valida y guarda el corte en SQLite. Devuelve mensaje de error o null si tuvo éxito.
  Future<String?> guardar() async {
    final nombreEncargado = encargado.trim();
    if (nombreEncargado.isEmpty) {
      return 'Ingresa el nombre del encargado de la caja.';
    }

    for (final denom in CorteMonedaModel.denominaciones) {
      final monto = totalesMonedas[denom] ?? 0.0;
      if (!esMultiploExactoMoneda(denom, monto)) {
        final etiqueta = FormatService.etiquetaMoneda(denom);
        return 'El total en monedas de $etiqueta debe ser múltiplo exacto de $etiqueta.';
      }
    }

    final fechaSql = FormatService.fechaSql(fecha);
    final yaExiste = await _db.existeCorteEnTurno(
      fecha: fechaSql,
      turno: turno,
      excluirId: editingId,
    );
    if (yaExiste) {
      return 'Ya existe un corte ${turno.label} registrado para el ${FormatService.fechaLegible(fechaSql)}.';
    }

    guardando = true;
    notifyListeners();

    try {
      final nowIso = DateTime.now().toIso8601String();
      final corte = CorteCajaModel(
        id: editingId,
        fecha: fechaSql,
        turno: turno,
        encargadoNombre: nombreEncargado,
        totalBilletes: totalBilletes,
        totalMonedas: totalMonedas,
        totalVentas: totalVentas,
        totalGastos: totalGastos,
        balanceGeneral: balanceGeneral,
        createdAt: editingCreatedAt ?? nowIso,
        updatedAt: nowIso,
      );

      final billetesList = CorteBilleteModel.denominaciones
          .map((d) => CorteBilleteModel.calcular(
                denominacion: d,
                cantidad: cantidadesBilletes[d] ?? 0,
              ))
          .toList();

      final monedasList = CorteMonedaModel.denominaciones
          .map((d) => CorteMonedaModel(
                denominacion: d,
                total: totalesMonedas[d] ?? 0.0,
              ))
          .toList();

      final completo = CorteCompletoModel(
        corte: corte,
        billetes: billetesList,
        monedas: monedasList,
        gastos: List<CorteGastoModel>.from(gastos),
      );

      if (esEdicion) {
        await _db.actualizarCorteCompleto(completo);
      } else {
        await _db.insertarCorteCompleto(completo);
      }

      limpiar();
      return null;
    } catch (e, st) {
      debugPrint('Error al guardar el corte: $e\n$st');
      return 'No se pudo guardar el corte. Verifica los datos e intenta nuevamente.';
    } finally {
      guardando = false;
      notifyListeners();
    }
  }
}
