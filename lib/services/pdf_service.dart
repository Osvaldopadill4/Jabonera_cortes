import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/corte_caja_model.dart';
import 'format_service.dart';

/// Genera y guarda el reporte PDF del corte de caja (totales arriba, desglose abajo).
class PdfService {
  /// Construye los bytes del PDF para guardar o previsualizar.
  Future<Uint8List> construirPdf(CorteCompletoModel data) async {
    final pdf = pw.Document();
    final corte = data.corte;

    final mint = PdfColor.fromHex('#4FB394');
    final mintSoft = PdfColor.fromHex('#E6F5F0');
    final coralSoft = PdfColor.fromHex('#FCE9E7');
    final blueSoft = PdfColor.fromHex('#E5F0FC');
    final border = PdfColor.fromHex('#D9DDE3');
    final textMuted = PdfColor.fromHex('#5F6773');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // Encabezado
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: mintSoft,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: mint, width: 1),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Corte de Caja',
                      style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Encargado: ${corte.encargadoNombre}',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      FormatService.fechaLegible(corte.fecha),
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Turno: ${corte.turno.label}',
                      style: pw.TextStyle(fontSize: 11, color: textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 16),

          // Bloque superior: Totales y Balance General
          pw.Text(
            'Resumen y Balance General',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              _pdfSummaryBox('Total Billetes', FormatService.moneda(corte.totalBilletes), PdfColors.grey100, border),
              pw.SizedBox(width: 8),
              _pdfSummaryBox('Total Monedas', FormatService.moneda(corte.totalMonedas), PdfColors.grey100, border),
              pw.SizedBox(width: 8),
              _pdfSummaryBox('Total Ventas', FormatService.moneda(corte.totalVentas), mintSoft, mint),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              _pdfSummaryBox('Total Gastos (informativo)', FormatService.moneda(corte.totalGastos), coralSoft, border),
              pw.SizedBox(width: 8),
              _pdfSummaryBox('Balance General (Ventas - Gastos)', FormatService.moneda(corte.balanceGeneral), blueSoft, border),
            ],
          ),

          pw.SizedBox(height: 20),
          pw.Divider(color: border),
          pw.SizedBox(height: 10),

          // Bloque inferior: Desglose completo
          pw.Text(
            'Desglose Completo',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),

          // Tabla de billetes
          pw.Text('Billetes', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerDecoration: pw.BoxDecoration(color: mintSoft),
            border: pw.TableBorder.all(color: border, width: 0.6),
            headers: ['Denominación', 'Cantidad', 'Subtotal'],
            data: [
              ...data.billetes.map((b) => [
                    '\$${b.denominacion}',
                    '${b.cantidad}',
                    FormatService.moneda(b.subtotal),
                  ]),
              ['Total Billetes', '', FormatService.moneda(corte.totalBilletes)],
            ],
          ),

          pw.SizedBox(height: 14),

          // Tabla de monedas
          pw.Text('Monedas', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#FCF3E1')),
            border: pw.TableBorder.all(color: border, width: 0.6),
            headers: ['Denominación', 'Total'],
            data: [
              ...data.monedas.map((m) => [
                    FormatService.etiquetaMoneda(m.denominacion),
                    FormatService.moneda(m.total),
                  ]),
              ['Total Monedas', FormatService.moneda(corte.totalMonedas)],
            ],
          ),

          pw.SizedBox(height: 14),

          // Tabla de gastos
          pw.Text('Gastos (Proveedores)', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          if (data.gastos.isEmpty)
            pw.Text('Sin gastos registrados en este turno.', style: pw.TextStyle(fontSize: 10, color: textMuted))
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
              headerDecoration: pw.BoxDecoration(color: coralSoft),
              border: pw.TableBorder.all(color: border, width: 0.6),
              headers: ['Proveedor', 'Monto'],
              data: [
                ...data.gastos.map((g) => [
                      g.proveedorNombre,
                      FormatService.moneda(g.monto),
                    ]),
                ['Total Gastos', FormatService.moneda(corte.totalGastos)],
              ],
            ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Guarda el PDF en caché temporal y abre el diálogo nativo para guardar/compartir.
  Future<String> guardarPdf(CorteCompletoModel data) async {
    final bytes = await construirPdf(data);
    final fileName = 'corte_${data.corte.fecha}_${data.corte.turno.label.toLowerCase()}.pdf';

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);

    await Printing.sharePdf(bytes: bytes, filename: fileName);
    return file.path;
  }

  pw.Widget _pdfSummaryBox(String label, String value, PdfColor bg, PdfColor border) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: border, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 4),
            pw.Text(value, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
