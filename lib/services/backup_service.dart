import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../controllers/corte_form_controller.dart';
import '../models/corte_billete_model.dart';
import '../models/corte_caja_model.dart';
import '../models/corte_gasto_model.dart';
import '../models/corte_moneda_model.dart';
import 'database_service.dart';
import 'format_service.dart';

/// Resultado de una operación de importación de respaldo.
class ResultadoImportacion {
  final int importados;
  final int omitidos;

  const ResultadoImportacion({
    required this.importados,
    required this.omitidos,
  });
}

/// Servicio para exportar e importar respaldos de cortes en formato JSON.
class BackupService {
  static const _appId = 'cortes_lucy';
  static const _schemaVersion = 1;
  static final _fechaRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  final DatabaseService _db;

  BackupService(this._db);

  /// Serializa todos los cortes actuales en un JSON estructurado.
  Future<({String json, int totalCortes})> construirJsonRespaldo() async {
    final cortes = await _db.obtenerTodosLosCortesCompletos();
    final payload = {
      'app': _appId,
      'version': _schemaVersion,
      'exportado_en': DateTime.now().toIso8601String(),
      'cortes': cortes.map((item) {
        final c = item.corte;
        return {
          'fecha': c.fecha,
          'turno': c.turno.label,
          'encargado': c.encargadoNombre,
          'created_at': c.createdAt,
          'updated_at': c.updatedAt,
          'billetes': item.billetes
              .map((b) => {
                    'denominacion': b.denominacion,
                    'cantidad': b.cantidad,
                  })
              .toList(),
          'monedas': item.monedas
              .map((m) => {
                    'denominacion': m.denominacion,
                    'total': m.total,
                  })
              .toList(),
          'gastos': item.gastos
              .map((g) => {
                    'proveedor': g.proveedorNombre,
                    'monto': g.monto,
                  })
              .toList(),
        };
      }).toList(),
    };

    final encoded = const JsonEncoder.withIndent('  ').convert(payload);
    return (json: encoded, totalCortes: cortes.length);
  }

  /// Valida y convierte un JSON de respaldo en una lista de [CorteCompletoModel].
  List<CorteCompletoModel> parsearJsonRespaldo(String contenido) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(contenido);
    } catch (_) {
      throw const FormatException('El archivo no contiene un JSON válido.');
    }

    if (decoded is! Map<String, dynamic> || decoded['app'] != _appId) {
      throw const FormatException('El archivo no corresponde a un respaldo de Cortes Lucy.');
    }

    final rawCortes = decoded['cortes'];
    if (rawCortes is! List) {
      throw const FormatException('Formato de respaldo inválido: falta la lista de cortes.');
    }

    final nowIso = DateTime.now().toIso8601String();
    final resultado = <CorteCompletoModel>[];

    for (final raw in rawCortes) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Uno de los registros de corte tiene formato inválido.');
      }

      final fecha = (raw['fecha'] ?? '').toString().trim();
      if (!_fechaRegex.hasMatch(fecha)) {
        throw const FormatException('Fecha inválida en el archivo de respaldo.');
      }

      final turnoStr = (raw['turno'] ?? '').toString().trim();
      if (turnoStr != 'Matutino' && turnoStr != 'Vespertino') {
        throw const FormatException('Turno inválido en el archivo de respaldo.');
      }
      final turno = turnoStr == 'Matutino'
          ? TurnoCorte.matutino
          : TurnoCorte.vespertino;

      final encargadoRaw = (raw['encargado'] ?? '').toString().trim();
      if (encargadoRaw.isEmpty) {
        throw const FormatException('Falta el nombre del encargado en un corte del respaldo.');
      }
      final encargado = encargadoRaw.length > CorteFormController.maxLongitudNombre
          ? encargadoRaw.substring(0, CorteFormController.maxLongitudNombre)
          : encargadoRaw;

      // Billetes
      final billetesMap = <int, int>{
        for (final d in CorteBilleteModel.denominaciones) d: 0,
      };
      final rawBilletes = raw['billetes'];
      if (rawBilletes is List) {
        for (final b in rawBilletes) {
          if (b is Map<String, dynamic>) {
            final denom = (b['denominacion'] as num?)?.toInt();
            final qty = (b['cantidad'] as num?)?.toInt() ?? 0;
            if (denom != null && billetesMap.containsKey(denom)) {
              billetesMap[denom] = qty.clamp(0, CorteFormController.maxCantidadBillete);
            }
          }
        }
      }
      final billetes = CorteBilleteModel.denominaciones
          .map((d) => CorteBilleteModel.calcular(
                denominacion: d,
                cantidad: billetesMap[d] ?? 0,
              ))
          .toList();

      // Monedas
      final monedasMap = <double, double>{
        for (final d in CorteMonedaModel.denominaciones) d: 0.0,
      };
      final rawMonedas = raw['monedas'];
      if (rawMonedas is List) {
        for (final m in rawMonedas) {
          if (m is Map<String, dynamic>) {
            final denom = (m['denominacion'] as num?)?.toDouble();
            final total = (m['total'] as num?)?.toDouble() ?? 0.0;
            if (denom != null && monedasMap.containsKey(denom) && total.isFinite && total >= 0) {
              final acotado = total > CorteFormController.maxMontoMoneda
                  ? CorteFormController.maxMontoMoneda
                  : total;
              monedasMap[denom] = (acotado * 100).roundToDouble() / 100;
            }
          }
        }
      }
      final monedas = CorteMonedaModel.denominaciones
          .map((d) => CorteMonedaModel(
                denominacion: d,
                total: monedasMap[d] ?? 0.0,
              ))
          .toList();

      // Gastos
      final gastos = <CorteGastoModel>[];
      final rawGastos = raw['gastos'];
      if (rawGastos is List) {
        for (final g in rawGastos) {
          if (g is Map<String, dynamic>) {
            final provRaw = (g['proveedor'] ?? '').toString().trim();
            final monto = (g['monto'] as num?)?.toDouble() ?? 0.0;
            if (provRaw.isNotEmpty && monto.isFinite && monto > 0) {
              final prov = provRaw.length > CorteFormController.maxLongitudNombre
                  ? provRaw.substring(0, CorteFormController.maxLongitudNombre)
                  : provRaw;
              final acotado = monto > CorteFormController.maxMontoGasto
                  ? CorteFormController.maxMontoGasto
                  : monto;
              gastos.add(
                CorteGastoModel(
                  proveedorNombre: prov,
                  monto: (acotado * 100).roundToDouble() / 100,
                ),
              );
            }
          }
        }
      }

      // Recalcula totales de forma segura a partir del desglose
      final totalBilletes = billetes.fold<double>(0, (s, b) => s + b.subtotal);
      final totalMonedas = monedas.fold<double>(0, (s, m) => s + m.total);
      final totalVentas = totalBilletes + totalMonedas;
      final totalGastos = gastos.fold<double>(0, (s, g) => s + g.monto);
      final balanceGeneral = totalVentas - totalGastos;

      final createdAt = (raw['created_at'] ?? '').toString().trim();
      final updatedAt = (raw['updated_at'] ?? '').toString().trim();

      resultado.add(
        CorteCompletoModel(
          corte: CorteCajaModel(
            fecha: fecha,
            turno: turno,
            encargadoNombre: encargado,
            totalBilletes: totalBilletes,
            totalMonedas: totalMonedas,
            totalVentas: totalVentas,
            totalGastos: totalGastos,
            balanceGeneral: balanceGeneral,
            createdAt: createdAt.isEmpty ? nowIso : createdAt,
            updatedAt: updatedAt.isEmpty ? nowIso : updatedAt,
          ),
          billetes: billetes,
          monedas: monedas,
          gastos: gastos,
        ),
      );
    }

    return resultado;
  }

  /// Importa cortes a partir de una cadena JSON ya leída.
  Future<ResultadoImportacion> importarDesdeJson(String contenido) async {
    final cortes = parsearJsonRespaldo(contenido);
    final res = await _db.importarCortesCompletos(cortes);
    return ResultadoImportacion(
      importados: res.importados,
      omitidos: res.omitidos,
    );
  }

  /// Crea el archivo de respaldo JSON y abre el menú nativo para compartir/guardar.
  Future<int> exportarRespaldo() async {
    final data = await construirJsonRespaldo();
    final fechaHoy = FormatService.fechaSql(DateTime.now());
    final fileName = 'respaldo_cortes_$fechaHoy.json';

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(data.json, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'Respaldos de cortes',
        text: 'Respaldos de cortes ($fechaHoy)',
      ),
    );
    return data.totalCortes;
  }

  /// Abre el selector de archivos del dispositivo para importar un respaldo.
  /// Usa [FileType.any] para evitar bloqueos de Android/WhatsApp por tipo MIME
  /// y valida la estructura internamente. Devuelve `null` si el usuario canceló.
  Future<ResultadoImportacion?> importarRespaldoDesdeArchivo() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Seleccionar respaldo de cortes',
      type: FileType.any,
    );
    if (picked == null) return null;

    final filePath = picked.path;
    if (filePath == null || filePath.isEmpty) {
      throw const FormatException('No se pudo leer el archivo seleccionado.');
    }

    final String contenido;
    try {
      contenido = await File(filePath).readAsString();
    } catch (_) {
      throw const FormatException(
        'El archivo seleccionado no es un respaldo válido de Cortes Lucy.',
      );
    }

    return importarDesdeJson(contenido);
  }
}
