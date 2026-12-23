import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/corte_billete_model.dart';
import '../models/corte_caja_model.dart';
import '../models/corte_gasto_model.dart';
import '../models/corte_moneda_model.dart';
import '../models/encargado_model.dart';
import '../models/proveedor_model.dart';

/// Servicio SQLite offline con 6 tablas normalizadas e índices de rendimiento.
class DatabaseService {
  static const _dbName = 'cortes_lucy.db';
  static const _dbVersion = 1;

  Database? _db;
  final String? customPath;

  DatabaseService({this.customPath});

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = customPath ?? p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        // Activa borrado en cascada y llaves foráneas.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE encargados (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT NOT NULL UNIQUE COLLATE NOCASE
          )
        ''');

        await db.execute('''
          CREATE TABLE proveedores (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT NOT NULL UNIQUE COLLATE NOCASE
          )
        ''');

        await db.execute('''
          CREATE TABLE cortes_caja (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fecha TEXT NOT NULL,
            turno TEXT NOT NULL CHECK(turno IN ('Matutino', 'Vespertino')),
            encargado_id INTEGER NOT NULL,
            total_billetes REAL NOT NULL DEFAULT 0,
            total_monedas REAL NOT NULL DEFAULT 0,
            total_ventas REAL NOT NULL DEFAULT 0,
            total_gastos REAL NOT NULL DEFAULT 0,
            balance_general REAL NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            UNIQUE(fecha, turno),
            FOREIGN KEY (encargado_id) REFERENCES encargados(id) ON DELETE RESTRICT
          )
        ''');

        await db.execute('''
          CREATE TABLE corte_billetes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            corte_id INTEGER NOT NULL,
            denominacion INTEGER NOT NULL,
            cantidad INTEGER NOT NULL DEFAULT 0,
            subtotal REAL NOT NULL DEFAULT 0,
            FOREIGN KEY (corte_id) REFERENCES cortes_caja(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE corte_monedas (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            corte_id INTEGER NOT NULL,
            denominacion REAL NOT NULL,
            total REAL NOT NULL DEFAULT 0,
            FOREIGN KEY (corte_id) REFERENCES cortes_caja(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE corte_gastos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            corte_id INTEGER NOT NULL,
            proveedor_id INTEGER NOT NULL,
            monto REAL NOT NULL DEFAULT 0,
            FOREIGN KEY (corte_id) REFERENCES cortes_caja(id) ON DELETE CASCADE,
            FOREIGN KEY (proveedor_id) REFERENCES proveedores(id) ON DELETE RESTRICT
          )
        ''');

        // Índices para consultas rápidas por fecha y autocompletado.
        await db.execute('CREATE INDEX idx_cortes_fecha ON cortes_caja(fecha DESC)');
        await db.execute('CREATE INDEX idx_billetes_corte ON corte_billetes(corte_id)');
        await db.execute('CREATE INDEX idx_monedas_corte ON corte_monedas(corte_id)');
        await db.execute('CREATE INDEX idx_gastos_corte ON corte_gastos(corte_id)');
        await db.execute('CREATE INDEX idx_encargados_nombre ON encargados(nombre)');
        await db.execute('CREATE INDEX idx_proveedores_nombre ON proveedores(nombre)');
      },
    );
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  // ---------------------------------------------------------------------------
  // Catálogos (encargados y proveedores) con búsqueda lazy al escribir
  // ---------------------------------------------------------------------------

  /// Escapa comodines de SQLite LIKE (`\`, `%`, `_`) para evitar coincidencias no deseadas.
  String _escaparLike(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }

  Future<List<EncargadoModel>> buscarEncargados(String query, {int limit = 8}) async {
    final limpio = query.trim();
    if (limpio.isEmpty) return [];
    final db = await database;
    final patron = '%${_escaparLike(limpio)}%';
    final rows = await db.query(
      'encargados',
      where: r"nombre LIKE ? ESCAPE '\'",
      whereArgs: [patron],
      orderBy: 'nombre ASC',
      limit: limit,
    );
    return rows.map(EncargadoModel.fromMap).toList();
  }

  Future<List<ProveedorModel>> buscarProveedores(String query, {int limit = 8}) async {
    final limpio = query.trim();
    if (limpio.isEmpty) return [];
    final db = await database;
    final patron = '%${_escaparLike(limpio)}%';
    final rows = await db.query(
      'proveedores',
      where: r"nombre LIKE ? ESCAPE '\'",
      whereArgs: [patron],
      orderBy: 'nombre ASC',
      limit: limit,
    );
    return rows.map(ProveedorModel.fromMap).toList();
  }

  Future<List<EncargadoModel>> listarEncargados() async {
    final db = await database;
    final rows = await db.query('encargados', orderBy: 'nombre ASC');
    return rows.map(EncargadoModel.fromMap).toList();
  }

  Future<List<ProveedorModel>> listarProveedores() async {
    final db = await database;
    final rows = await db.query('proveedores', orderBy: 'nombre ASC');
    return rows.map(ProveedorModel.fromMap).toList();
  }

  Future<void> eliminarEncargado(int id) async {
    final db = await database;
    await db.delete('encargados', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> eliminarProveedor(int id) async {
    final db = await database;
    await db.delete('proveedores', where: 'id = ?', whereArgs: [id]);
  }

  /// Obtiene o inserta un encargado dentro de una transacción.
  Future<int> _resolverEncargadoTx(Transaction txn, String nombre) async {
    final limpio = nombre.trim();
    final existing = await txn.query(
      'encargados',
      where: 'nombre = ? COLLATE NOCASE',
      whereArgs: [limpio],
      limit: 1,
    );
    if (existing.isNotEmpty) return existing.first['id'] as int;
    return txn.insert('encargados', {'nombre': limpio});
  }

  /// Obtiene o inserta un proveedor dentro de una transacción.
  Future<int> _resolverProveedorTx(Transaction txn, String nombre) async {
    final limpio = nombre.trim();
    final existing = await txn.query(
      'proveedores',
      where: 'nombre = ? COLLATE NOCASE',
      whereArgs: [limpio],
      limit: 1,
    );
    if (existing.isNotEmpty) return existing.first['id'] as int;
    return txn.insert('proveedores', {'nombre': limpio});
  }

  // ---------------------------------------------------------------------------
  // Cortes de caja (CRUD completo en transacciones atómicas)
  // ---------------------------------------------------------------------------

  /// Verifica si ya existe un corte en esa fecha y turno (excluyendo un ID al editar).
  Future<bool> existeCorteEnTurno({
    required String fecha,
    required TurnoCorte turno,
    int? excluirId,
  }) async {
    final db = await database;
    final where = excluirId == null
        ? 'fecha = ? AND turno = ?'
        : 'fecha = ? AND turno = ? AND id != ?';
    final args = excluirId == null
        ? [fecha, turno.label]
        : [fecha, turno.label, excluirId];
    final rows = await db.query('cortes_caja', columns: ['id'], where: where, whereArgs: args, limit: 1);
    return rows.isNotEmpty;
  }

  /// Guarda un corte nuevo junto con sus billetes, monedas y gastos.
  Future<int> insertarCorteCompleto(CorteCompletoModel data) async {
    final db = await database;
    return db.transaction<int>((txn) async {
      final encargadoId = await _resolverEncargadoTx(txn, data.corte.encargadoNombre);
      final corteId = await txn.insert('cortes_caja', data.corte.toMap(encargadoId));

      for (final b in data.billetes) {
        await txn.insert('corte_billetes', b.toMap(corteId));
      }
      for (final m in data.monedas) {
        await txn.insert('corte_monedas', m.toMap(corteId));
      }
      for (final g in data.gastos) {
        final proveedorId = await _resolverProveedorTx(txn, g.proveedorNombre);
        await txn.insert('corte_gastos', g.toMap(corteId, proveedorId));
      }
      return corteId;
    });
  }

  /// Actualiza un corte existente reemplazando su desglose en una sola transacción.
  Future<void> actualizarCorteCompleto(CorteCompletoModel data) async {
    final corteId = data.corte.id;
    if (corteId == null) {
      throw ArgumentError('El corte a actualizar requiere un ID válido.');
    }
    final db = await database;
    await db.transaction((txn) async {
      final encargadoId = await _resolverEncargadoTx(txn, data.corte.encargadoNombre);
      await txn.update(
        'cortes_caja',
        data.corte.toMap(encargadoId),
        where: 'id = ?',
        whereArgs: [corteId],
      );

      await txn.delete('corte_billetes', where: 'corte_id = ?', whereArgs: [corteId]);
      await txn.delete('corte_monedas', where: 'corte_id = ?', whereArgs: [corteId]);
      await txn.delete('corte_gastos', where: 'corte_id = ?', whereArgs: [corteId]);

      for (final b in data.billetes) {
        await txn.insert('corte_billetes', b.toMap(corteId));
      }
      for (final m in data.monedas) {
        await txn.insert('corte_monedas', m.toMap(corteId));
      }
      for (final g in data.gastos) {
        final proveedorId = await _resolverProveedorTx(txn, g.proveedorNombre);
        await txn.insert('corte_gastos', g.toMap(corteId, proveedorId));
      }
    });
  }

  /// Elimina un corte (SQLite elimina billetes, monedas y gastos en cascada).
  Future<void> eliminarCorte(int corteId) async {
    final db = await database;
    await db.delete('cortes_caja', where: 'id = ?', whereArgs: [corteId]);
  }

  /// Consulta cortes por rango de fechas (usa los totales ya guardados en cortes_caja).
  Future<List<CorteCajaModel>> obtenerCortesPorRango({
    required String fechaInicio,
    required String fechaFin,
  }) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT c.*, e.nombre AS encargado_nombre
      FROM cortes_caja c
      INNER JOIN encargados e ON e.id = c.encargado_id
      WHERE c.fecha >= ? AND c.fecha <= ?
      ORDER BY c.fecha DESC,
        CASE c.turno WHEN 'Matutino' THEN 1 ELSE 2 END ASC
    ''', [fechaInicio, fechaFin]);
    return rows.map(CorteCajaModel.fromMap).toList();
  }

  /// Consulta los cortes más recientes para el dashboard.
  Future<List<CorteCajaModel>> obtenerCortesRecientes({int limit = 5}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT c.*, e.nombre AS encargado_nombre
      FROM cortes_caja c
      INNER JOIN encargados e ON e.id = c.encargado_id
      ORDER BY c.fecha DESC, c.updated_at DESC
      LIMIT ?
    ''', [limit]);
    return rows.map(CorteCajaModel.fromMap).toList();
  }

  /// Obtiene el detalle completo de un corte (cabecera + billetes + monedas + gastos).
  Future<CorteCompletoModel?> obtenerCorteCompleto(int corteId) async {
    final db = await database;
    final headerRows = await db.rawQuery('''
      SELECT c.*, e.nombre AS encargado_nombre
      FROM cortes_caja c
      INNER JOIN encargados e ON e.id = c.encargado_id
      WHERE c.id = ?
      LIMIT 1
    ''', [corteId]);

    if (headerRows.isEmpty) return null;
    final corte = CorteCajaModel.fromMap(headerRows.first);

    final billetesRows = await db.query(
      'corte_billetes',
      where: 'corte_id = ?',
      whereArgs: [corteId],
      orderBy: 'denominacion ASC',
    );
    final monedasRows = await db.query(
      'corte_monedas',
      where: 'corte_id = ?',
      whereArgs: [corteId],
      orderBy: 'denominacion ASC',
    );
    final gastosRows = await db.rawQuery('''
      SELECT g.*, p.nombre AS proveedor_nombre
      FROM corte_gastos g
      INNER JOIN proveedores p ON p.id = g.proveedor_id
      WHERE g.corte_id = ?
      ORDER BY g.id ASC
    ''', [corteId]);

    return CorteCompletoModel(
      corte: corte,
      billetes: billetesRows.map(CorteBilleteModel.fromMap).toList(),
      monedas: monedasRows.map(CorteMonedaModel.fromMap).toList(),
      gastos: gastosRows.map(CorteGastoModel.fromMap).toList(),
    );
  }

  /// Obtiene todos los cortes completos para exportación de respaldo.
  Future<List<CorteCompletoModel>> obtenerTodosLosCortesCompletos() async {
    final db = await database;
    final headerRows = await db.rawQuery('''
      SELECT c.*, e.nombre AS encargado_nombre
      FROM cortes_caja c
      INNER JOIN encargados e ON e.id = c.encargado_id
      ORDER BY c.fecha ASC,
        CASE c.turno WHEN 'Matutino' THEN 1 ELSE 2 END ASC
    ''');

    final resultado = <CorteCompletoModel>[];
    for (final row in headerRows) {
      final corte = CorteCajaModel.fromMap(row);
      final corteId = corte.id!;

      final billetesRows = await db.query(
        'corte_billetes',
        where: 'corte_id = ?',
        whereArgs: [corteId],
        orderBy: 'denominacion ASC',
      );
      final monedasRows = await db.query(
        'corte_monedas',
        where: 'corte_id = ?',
        whereArgs: [corteId],
        orderBy: 'denominacion ASC',
      );
      final gastosRows = await db.rawQuery('''
        SELECT g.*, p.nombre AS proveedor_nombre
        FROM corte_gastos g
        INNER JOIN proveedores p ON p.id = g.proveedor_id
        WHERE g.corte_id = ?
        ORDER BY g.id ASC
      ''', [corteId]);

      resultado.add(
        CorteCompletoModel(
          corte: corte,
          billetes: billetesRows.map(CorteBilleteModel.fromMap).toList(),
          monedas: monedasRows.map(CorteMonedaModel.fromMap).toList(),
          gastos: gastosRows.map(CorteGastoModel.fromMap).toList(),
        ),
      );
    }
    return resultado;
  }

  /// Importa cortes desde un respaldo dentro de una transacción atómica.
  /// Conserva los cortes ya existentes con la misma (fecha, turno) sin sobrescribirlos.
  Future<({int importados, int omitidos})> importarCortesCompletos(
    List<CorteCompletoModel> cortes,
  ) async {
    final db = await database;
    var importados = 0;
    var omitidos = 0;

    await db.transaction((txn) async {
      for (final item in cortes) {
        final existing = await txn.query(
          'cortes_caja',
          columns: ['id'],
          where: 'fecha = ? AND turno = ?',
          whereArgs: [item.corte.fecha, item.corte.turno.label],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          omitidos++;
          continue;
        }

        final encargadoId = await _resolverEncargadoTx(txn, item.corte.encargadoNombre);
        final corteSinId = CorteCajaModel(
          fecha: item.corte.fecha,
          turno: item.corte.turno,
          encargadoNombre: item.corte.encargadoNombre,
          totalBilletes: item.corte.totalBilletes,
          totalMonedas: item.corte.totalMonedas,
          totalVentas: item.corte.totalVentas,
          totalGastos: item.corte.totalGastos,
          balanceGeneral: item.corte.balanceGeneral,
          createdAt: item.corte.createdAt,
          updatedAt: item.corte.updatedAt,
        );
        final corteId = await txn.insert('cortes_caja', corteSinId.toMap(encargadoId));

        for (final b in item.billetes) {
          await txn.insert(
            'corte_billetes',
            CorteBilleteModel.calcular(
              denominacion: b.denominacion,
              cantidad: b.cantidad,
            ).toMap(corteId),
          );
        }
        for (final m in item.monedas) {
          await txn.insert(
            'corte_monedas',
            CorteMonedaModel(
              denominacion: m.denominacion,
              total: m.total,
            ).toMap(corteId),
          );
        }
        for (final g in item.gastos) {
          final proveedorId = await _resolverProveedorTx(txn, g.proveedorNombre);
          await txn.insert(
            'corte_gastos',
            CorteGastoModel(
              proveedorNombre: g.proveedorNombre,
              monto: g.monto,
            ).toMap(corteId, proveedorId),
          );
        }
        importados++;
      }
    });

    return (importados: importados, omitidos: omitidos);
  }
}
