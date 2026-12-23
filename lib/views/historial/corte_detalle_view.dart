import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/dashboard_controller.dart';
import '../../controllers/historial_controller.dart';
import '../../models/corte_caja_model.dart';
import '../../services/format_service.dart';
import '../../services/pdf_service.dart';
import '../../theme/app_colors.dart';
import '../corte_form/widgets/balanceo_card.dart';

/// Vista de detalle de un corte: arriba totales + PDF, abajo desglose completo.
class CorteDetalleView extends StatefulWidget {
  final int corteId;
  final void Function(CorteCompletoModel data)? onEditar;

  const CorteDetalleView({
    super.key,
    required this.corteId,
    this.onEditar,
  });

  @override
  State<CorteDetalleView> createState() => _CorteDetalleViewState();
}

class _CorteDetalleViewState extends State<CorteDetalleView> {
  final _pdfService = PdfService();
  CorteCompletoModel? _detalle;
  bool _cargando = true;
  bool _exportandoPdf = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final data = await context.read<HistorialController>().obtenerDetalle(widget.corteId);
    if (!mounted) return;
    setState(() {
      _detalle = data;
      _cargando = false;
    });
  }

  Future<void> _exportarPdf() async {
    final data = _detalle;
    if (data == null) return;
    setState(() => _exportandoPdf = true);
    try {
      await _pdfService.guardarPdf(data);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo generar el PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _exportandoPdf = false);
    }
  }

  Future<void> _confirmarEditar() async {
    final data = _detalle;
    if (data == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar corte'),
        content: const Text('¿Deseas abrir este corte para editar sus datos?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Editar')),
        ],
      ),
    );
    if (ok == true && mounted) {
      Navigator.pop(context);
      widget.onEditar?.call(data);
    }
  }

  Future<void> _confirmarEliminar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar corte'),
        content: const Text('Esta acción eliminará el corte y todo su desglose. ¿Continuar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.gastos),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    await context.read<HistorialController>().eliminarCorte(widget.corteId);
    if (!mounted) return;
    await context.read<DashboardController>().cargarSemanaActual();
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Corte eliminado.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del Corte'),
        actions: [
          if (_detalle != null) ...[
            IconButton(
              tooltip: 'Editar corte',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _confirmarEditar,
            ),
            IconButton(
              tooltip: 'Eliminar corte',
              icon: const Icon(Icons.delete_outline, color: AppColors.gastos),
              onPressed: _confirmarEliminar,
            ),
          ],
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _detalle == null
              ? const Center(child: Text('No se encontró el corte.'))
              : _buildContenido(_detalle!, isDark),
    );
  }

  Widget _buildContenido(CorteCompletoModel data, bool isDark) {
    final c = data.corte;
    final esMatutino = c.turno == TurnoCorte.matutino;
    final turnoColor = esMatutino ? AppColors.matutino : AppColors.vespertino;
    final turnoBg = isDark
        ? turnoColor.withValues(alpha: 0.2)
        : (esMatutino ? AppColors.matutinoSoft : AppColors.vespertinoSoft);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Encabezado del corte
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        FormatService.fechaLegible(c.fecha),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text('Encargado: ${c.encargadoNombre}'),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: turnoBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    c.turno.label,
                    style: TextStyle(fontWeight: FontWeight.w700, color: turnoColor),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Parte superior: Totales y balance general
        BalanceoCard(
          totalBilletes: c.totalBilletes,
          totalMonedas: c.totalMonedas,
          totalVentas: c.totalVentas,
          totalGastos: c.totalGastos,
          balanceGeneral: c.balanceGeneral,
        ),

        const SizedBox(height: 12),

        // Botón guardar PDF
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: _exportandoPdf ? null : _exportarPdf,
            icon: _exportandoPdf
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Guardar PDF'),
          ),
        ),

        const SizedBox(height: 22),

        // Parte inferior: Desglose completo
        const Text(
          'Desglose Completo',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        // Desglose de Billetes
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Billetes',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ventas),
                ),
                const SizedBox(height: 10),
                ...data.billetes.map((b) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 72,
                            child: Text('\$${b.denominacion}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Expanded(child: Text('× ${b.cantidad}')),
                          Text(FormatService.moneda(b.subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
                const Divider(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Total Billetes', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    Text(
                      FormatService.moneda(c.totalBilletes),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ventas),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Desglose de Monedas
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Monedas',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.monedas),
                ),
                const SizedBox(height: 10),
                ...data.monedas.map((m) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Monedas de ${FormatService.etiquetaMoneda(m.denominacion)}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(FormatService.moneda(m.total), style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
                const Divider(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Total Monedas', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    Text(
                      FormatService.moneda(c.totalMonedas),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.monedas),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Desglose de Gastos
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gastos (Proveedores)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.gastos),
                ),
                const SizedBox(height: 10),
                if (data.gastos.isEmpty)
                  const Text('Sin gastos registrados en este turno.')
                else
                  ...data.gastos.map((g) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(g.proveedorNombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ),
                            Text(
                              FormatService.moneda(g.monto),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )),
                const Divider(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Total Gastos', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    Text(
                      FormatService.moneda(c.totalGastos),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gastos),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
