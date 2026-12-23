import 'package:cortes_lucy/controllers/corte_form_controller.dart';
import 'package:cortes_lucy/models/corte_caja_model.dart';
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
  });
}
