import 'package:cortes_lucy/controllers/corte_form_controller.dart';
import 'package:cortes_lucy/models/corte_caja_model.dart';
import 'package:cortes_lucy/services/database_service.dart';
import 'package:cortes_lucy/services/pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('es_MX');
  });

  group('Cálculos de CorteFormController y SQLite (6 tablas)', () {
    late DatabaseService db;
    late CorteFormController form;

    setUp(() {
      db = DatabaseService(customPath: inMemoryDatabasePath);
      form = CorteFormController(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('calcula billetes, monedas, ventas, gastos y balance general (Opción B)', () {
      form.setCantidadBillete(20, 5); // 100
      form.setCantidadBillete(100, 3); // 300
      form.setCantidadBillete(500, 2); // 1000
      expect(form.totalBilletes, 1400.0);

      form.setTotalMoneda(0.5, 12.5);
      form.setTotalMoneda(5, 45.0);
      form.setTotalMoneda(10, 100.0);
      expect(form.totalMonedas, 157.5);

      form.agregarGasto('Bimbo', 250.0);
      form.agregarGasto('Coca-Cola', 107.5);
      expect(form.totalGastos, 357.5);

      expect(form.totalVentas, 1557.5);
      expect(form.balanceGeneral, 1200.0);
    });

    test('guarda en 6 tablas, respeta 2 turnos por fecha, búsqueda lazy y PDF', () async {
      form.setFecha(DateTime(2026, 12, 19));
      form.setTurno(TurnoCorte.matutino);
      form.setEncargado('Lucy');
      form.setCantidadBillete(100, 10); // 1000
      form.setTotalMoneda(10, 80); // 80
      form.agregarGasto('Sabritas', 200);

      final err1 = await form.guardar();
      expect(err1, isNull);

      // No permite duplicar el mismo turno en la misma fecha
      form.setFecha(DateTime(2026, 12, 19));
      form.setTurno(TurnoCorte.matutino);
      form.setEncargado('Lucy');
      final errDup = await form.guardar();
      expect(errDup, isNotNull);

      // Sí permite Vespertino en la misma fecha
      form.setTurno(TurnoCorte.vespertino);
      form.setCantidadBillete(50, 4); // 200
      final err2 = await form.guardar();
      expect(err2, isNull);

      // Búsqueda lazy: vacío regresa [], texto regresa coincidencias
      expect(await db.buscarEncargados(''), isEmpty);
      expect((await db.buscarEncargados('Luc')).length, 1);
      expect(await db.buscarProveedores(''), isEmpty);
      expect((await db.buscarProveedores('Sab')).length, 1);

      // Consulta por rango y detalle completo
      final lista = await db.obtenerCortesPorRango(
        fechaInicio: '2026-12-19',
        fechaFin: '2026-12-19',
      );
      expect(lista.length, 2);

      final detalle = await db.obtenerCorteCompleto(lista.first.id!);
      expect(detalle, isNotNull);
      expect(detalle!.billetes.length, 6);
      expect(detalle.monedas.length, 5);
      expect(detalle.gastos.length, 1);
      expect(detalle.corte.balanceGeneral, 880.0);

      // Generación de PDF
      final pdfBytes = await PdfService().construirPdf(detalle);
      expect(pdfBytes.isNotEmpty, isTrue);

      // Eliminación en cascada
      await db.eliminarCorte(lista.first.id!);
      expect(await db.obtenerCorteCompleto(lista.first.id!), isNull);
    });
  });
}
