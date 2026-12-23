import 'package:cortes_lucy/controllers/corte_form_controller.dart';
import 'package:cortes_lucy/models/corte_caja_model.dart';
import 'package:cortes_lucy/services/backup_service.dart';
import 'package:cortes_lucy/services/database_service.dart';
import 'package:cortes_lucy/services/input_formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('es_MX');
  });

  group('Seguridad SQLite e integridad de datos', () {
    late DatabaseService db;
    late CorteFormController form;

    setUp(() {
      db = DatabaseService(customPath: inMemoryDatabasePath);
      form = CorteFormController(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('resiste intentos de inyección SQL en encargado, proveedor y búsquedas', () async {
      const payloadEncargado = "Lucy'; DROP TABLE cortes_caja; --";
      const payloadProveedor = "Bimbo' OR '1'='1";

      form.setFecha(DateTime(2026, 12, 20));
      form.setTurno(TurnoCorte.matutino);
      form.setEncargado(payloadEncargado);
      form.setCantidadBillete(100, 2);
      form.agregarGasto(payloadProveedor, 50.0);

      final err = await form.guardar();
      expect(err, isNull);

      // La tabla cortes_caja sigue intacta y conserva el registro literal
      final cortes = await db.obtenerCortesPorRango(
        fechaInicio: '2026-12-20',
        fechaFin: '2026-12-20',
      );
      expect(cortes.length, 1);
      expect(cortes.first.encargadoNombre, payloadEncargado);

      // Búsqueda con payload malicioso no devuelve todos los registros
      final encMalicioso = await db.buscarEncargados("' OR '1'='1");
      expect(encMalicioso, isEmpty);

      final provMalicioso = await db.buscarProveedores("'; DELETE FROM proveedores; --");
      expect(provMalicioso, isEmpty);
      expect((await db.listarProveedores()).length, 1);
    });

    test('escapa comodines LIKE (% y _) en búsqueda de encargados y proveedores', () async {
      form.setFecha(DateTime(2026, 12, 21));
      form.setTurno(TurnoCorte.matutino);
      form.setEncargado('Ana Perez');
      form.agregarGasto('Lala', 100);
      expect(await form.guardar(), isNull);

      // "%" y "_" NO deben coincidir con "Ana Perez" ni "Lala"
      expect(await db.buscarEncargados('%'), isEmpty);
      expect(await db.buscarEncargados('_'), isEmpty);
      expect(await db.buscarProveedores('%'), isEmpty);
      expect(await db.buscarProveedores('_'), isEmpty);

      // Si un nombre literalmente contiene "%" sí debe encontrarse
      form.setFecha(DateTime(2026, 12, 22));
      form.setTurno(TurnoCorte.matutino);
      form.setEncargado('Descuento 10%');
      expect(await form.guardar(), isNull);

      final encontrados = await db.buscarEncargados('%');
      expect(encontrados.length, 1);
      expect(encontrados.first.nombre, 'Descuento 10%');
    });

    test('protege integridad referencial (ON DELETE RESTRICT) en catálogos en uso', () async {
      form.setFecha(DateTime(2026, 12, 23));
      form.setTurno(TurnoCorte.matutino);
      form.setEncargado('Carlos');
      form.agregarGasto('Coca-Cola', 300);
      expect(await form.guardar(), isNull);

      final encargados = await db.listarEncargados();
      final proveedores = await db.listarProveedores();

      // No permite borrar encargado o proveedor con cortes asociados
      await expectLater(
        () => db.eliminarEncargado(encargados.first.id!),
        throwsA(isA<DatabaseException>()),
      );
      await expectLater(
        () => db.eliminarProveedor(proveedores.first.id!),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('soporta guardar y consultar cortes en fechas posteriores a 2035', () async {
      form.setFecha(DateTime(2045, 6, 15));
      form.setTurno(TurnoCorte.vespertino);
      form.setEncargado('Lucy');
      form.setCantidadBillete(500, 3);
      expect(await form.guardar(), isNull);

      final cortes = await db.obtenerCortesPorRango(
        fechaInicio: '2045-06-01',
        fechaFin: '2045-06-30',
      );
      expect(cortes.length, 1);
      expect(cortes.first.totalVentas, 1500.0);
    });
  });

  group('Restricciones de caracteres y límites numéricos', () {
    test('DecimalLimitTextInputFormatter respeta dígitos enteros y decimales', () {
      final formatterMoneda = DecimalLimitTextInputFormatter(
        maxIntegerDigits: CorteFormController.maxDigitosEnterosMoneda,
        maxDecimalDigits: 2,
      );

      TextEditingValue apply(String oldText, String newText) {
        return formatterMoneda.formatEditUpdate(
          TextEditingValue(text: oldText),
          TextEditingValue(text: newText),
        );
      }

      // Válidos
      expect(apply('', '123456').text, '123456');
      expect(apply('123456', '123456.78').text, '123456.78');
      expect(apply('10', '').text, '');

      // Inválidos: conserva oldValue sin borrarlo
      expect(apply('123456', '1234567').text, '123456');
      expect(apply('12.34', '12.345').text, '12.34');
      expect(apply('12.3', '12.3.4').text, '12.3');
      expect(apply('100', '-100').text, '100');
      expect(apply('100', '100abc').text, '100');
    });

    test('CorteFormController acota valores extremos, negativos, NaN y nombres largos', () {
      final db = DatabaseService(customPath: inMemoryDatabasePath);
      final form = CorteFormController(db);

      // Billetes: negativos -> 0, exceso -> maxCantidadBillete
      form.setCantidadBillete(1000, -5);
      expect(form.cantidadesBilletes[1000], 0);
      form.setCantidadBillete(1000, 999999999);
      expect(form.cantidadesBilletes[1000], CorteFormController.maxCantidadBillete);

      // Monedas: NaN / Infinity / negativos -> 0, exceso -> maxMontoMoneda
      form.setTotalMoneda(10, double.nan);
      expect(form.totalesMonedas[10], 0.0);
      form.setTotalMoneda(10, double.infinity);
      expect(form.totalesMonedas[10], 0.0);
      form.setTotalMoneda(10, -25.0);
      expect(form.totalesMonedas[10], 0.0);
      form.setTotalMoneda(10, 99999999.99);
      expect(form.totalesMonedas[10], CorteFormController.maxMontoMoneda);

      // Gastos: ignora <= 0 / NaN / Infinity, acota monto y nombre largo
      form.agregarGasto('Proveedor', 0);
      form.agregarGasto('Proveedor', -10);
      form.agregarGasto('Proveedor', double.nan);
      form.agregarGasto('Proveedor', double.infinity);
      expect(form.gastos, isEmpty);

      final nombreGigante = 'A' * 120;
      form.setEncargado(nombreGigante);
      expect(form.encargado.length, CorteFormController.maxLongitudNombre);

      form.agregarGasto(nombreGigante, 999999999.99);
      expect(form.gastos.length, 1);
      expect(form.gastos.first.proveedorNombre.length, CorteFormController.maxLongitudNombre);
      expect(form.gastos.first.monto, CorteFormController.maxMontoGasto);
    });

    test('valida múltiplos exactos en monedas y bloquea decimales en monedas cerradas', () async {
      // Formateador de monedas cerradas (sin decimales)
      final formatterCerrada = DecimalLimitTextInputFormatter(
        maxIntegerDigits: CorteFormController.maxDigitosEnterosMoneda,
        maxDecimalDigits: 0,
      );
      expect(
        formatterCerrada
            .formatEditUpdate(
              const TextEditingValue(text: '20'),
              const TextEditingValue(text: '20.5'),
            )
            .text,
        '20',
      );

      // Múltiplos válidos
      expect(CorteFormController.esMultiploExactoMoneda(0.5, 12.50), isTrue);
      expect(CorteFormController.esMultiploExactoMoneda(1, 17), isTrue);
      expect(CorteFormController.esMultiploExactoMoneda(2, 14), isTrue);
      expect(CorteFormController.esMultiploExactoMoneda(5, 35), isTrue);
      expect(CorteFormController.esMultiploExactoMoneda(10, 120), isTrue);

      // Múltiplos inválidos
      expect(CorteFormController.esMultiploExactoMoneda(0.5, 12.25), isFalse);
      expect(CorteFormController.esMultiploExactoMoneda(1, 5.5), isFalse);
      expect(CorteFormController.esMultiploExactoMoneda(2, 15), isFalse);
      expect(CorteFormController.esMultiploExactoMoneda(5, 23), isFalse);
      expect(CorteFormController.esMultiploExactoMoneda(10, 25), isFalse);

      // Bloquea guardado si alguna moneda no es múltiplo exacto
      final db = DatabaseService(customPath: inMemoryDatabasePath);
      final form = CorteFormController(db);
      form.setFecha(DateTime(2026, 12, 24));
      form.setTurno(TurnoCorte.matutino);
      form.setEncargado('Lucy');
      form.setTotalMoneda(10, 25);

      final err = await form.guardar();
      expect(err, isNotNull);
      expect(err, contains('múltiplo exacto'));

      // Al corregir a múltiplo válido (30), guarda sin error
      form.setTotalMoneda(10, 30);
      expect(await form.guardar(), isNull);
      await db.close();
    });
  });

  group('Respaldos de cortes (exportar e importar JSON)', () {
    test('exporta e importa cortes completos entre bases de datos sin duplicar', () async {
      final dbOrigen = DatabaseService(customPath: inMemoryDatabasePath);
      final form = CorteFormController(dbOrigen);
      form.setFecha(DateTime(2026, 12, 23));
      form.setTurno(TurnoCorte.matutino);
      form.setEncargado('Lucy');
      form.setCantidadBillete(100, 4); // 400
      form.setTotalMoneda(5, 35); // 35
      form.agregarGasto('Bimbo', 135);
      expect(await form.guardar(), isNull);

      final backupOrigen = BackupService(dbOrigen);
      final exported = await backupOrigen.construirJsonRespaldo();
      expect(exported.totalCortes, 1);
      await dbOrigen.close();

      // Importar en una BD nueva (simula otro celular)
      final dbDestino = DatabaseService(customPath: inMemoryDatabasePath);
      final backupDestino = BackupService(dbDestino);
      final res1 = await backupDestino.importarDesdeJson(exported.json);
      expect(res1.importados, 1);
      expect(res1.omitidos, 0);

      final cortesDestino = await dbDestino.obtenerTodosLosCortesCompletos();
      expect(cortesDestino.length, 1);
      expect(cortesDestino.first.corte.encargadoNombre, 'Lucy');
      expect(cortesDestino.first.corte.totalVentas, 435.0);
      expect(cortesDestino.first.corte.totalGastos, 135.0);
      expect(cortesDestino.first.corte.balanceGeneral, 300.0);
      expect(cortesDestino.first.gastos.first.proveedorNombre, 'Bimbo');

      // Re-importar el mismo respaldo omite duplicados sin fallar
      final res2 = await backupDestino.importarDesdeJson(exported.json);
      expect(res2.importados, 0);
      expect(res2.omitidos, 1);

      // Rechaza JSON inválido o de otra app
      expect(
        () => backupDestino.parsearJsonRespaldo('no-es-json'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => backupDestino.parsearJsonRespaldo('{"app":"otra_app","cortes":[]}'),
        throwsA(isA<FormatException>()),
      );

      await dbDestino.close();
    });
  });
}
