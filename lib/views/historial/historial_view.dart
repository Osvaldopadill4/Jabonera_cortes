import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/dashboard_controller.dart';
import '../../controllers/historial_controller.dart';
import '../../models/corte_caja_model.dart';
import '../../services/format_service.dart';
import '../../theme/app_colors.dart';
import 'corte_detalle_view.dart';

/// Historial de cortes con filtros por Día, Semana y Mes agrupados por fecha.
class HistorialView extends StatelessWidget {
  final void Function(CorteCompletoModel data) onEditarCorte;

  const HistorialView({super.key, required this.onEditarCorte});

  Future<void> _elegirFecha(BuildContext context, HistorialController ctrl) async {
    final firstDate = DateTime(2020);
    final lastDate = DateTime(DateTime.now().year + 50, 12, 31);
    final initialDate = ctrl.fechaReferencia.isBefore(firstDate)
        ? firstDate
        : (ctrl.fechaReferencia.isAfter(lastDate) ? lastDate : ctrl.fechaReferencia);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('es', 'MX'),
    );
    if (picked != null) {
      await ctrl.seleccionarFecha(picked);
    }
  }

  Future<void> _confirmarEliminar(BuildContext context, CorteCajaModel corte) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar corte'),
        content: Text(
          '¿Eliminar el corte ${corte.turno.label} del ${FormatService.fechaLegible(corte.fecha)}?',
        ),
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
    if (ok != true || !context.mounted || corte.id == null) return;

    await context.read<HistorialController>().eliminarCorte(corte.id!);
    if (!context.mounted) return;
    await context.read<DashboardController>().cargarSemanaActual();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Corte eliminado.')),
    );
  }

  Future<void> _confirmarEditar(BuildContext context, CorteCajaModel corte) async {
    if (corte.id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar corte'),
        content: const Text('¿Deseas modificar los datos de este corte de caja?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Editar')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final detalle = await context.read<HistorialController>().obtenerDetalle(corte.id!);
    if (detalle != null && context.mounted) {
      onEditarCorte(detalle);
    }
  }

  void _abrirDetalle(BuildContext context, CorteCajaModel corte) {
    if (corte.id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CorteDetalleView(
          corteId: corte.id!,
          onEditar: onEditarCorte,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<HistorialController>();
    final agrupados = ctrl.cortesAgrupadosPorFecha;
    final fechas = agrupados.keys.toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Barra de filtros Día / Semana / Mes
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            children: [
              SegmentedButton<FiltroHistorial>(
                segments: const [
                  ButtonSegment(value: FiltroHistorial.dia, label: Text('Día')),
                  ButtonSegment(value: FiltroHistorial.semana, label: Text('Semana')),
                  ButtonSegment(value: FiltroHistorial.mes, label: Text('Mes')),
                ],
                selected: {ctrl.filtro},
                onSelectionChanged: (s) => ctrl.cambiarFiltro(s.first),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => ctrl.moverPeriodo(-1),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () => _elegirFecha(context, ctrl),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.calendar_month_outlined, size: 18),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    ctrl.etiquetaPeriodo,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () => ctrl.moverPeriodo(1),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _miniStat('Ventas', FormatService.moneda(ctrl.sumaVentasPeriodo), AppColors.ventas, isDark),
                  const SizedBox(width: 8),
                  _miniStat('Gastos', FormatService.moneda(ctrl.sumaGastosPeriodo), AppColors.gastos, isDark),
                  const SizedBox(width: 8),
                  _miniStat('Balance', FormatService.moneda(ctrl.sumaBalancePeriodo), AppColors.balance, isDark),
                ],
              ),
            ],
          ),
        ),

        // Lista agrupada por fecha (muestra Matutino y Vespertino)
        Expanded(
          child: ctrl.cargando
              ? const Center(child: CircularProgressIndicator())
              : fechas.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No hay cortes registrados en este periodo.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: fechas.length,
                      itemBuilder: (context, index) {
                        final fecha = fechas[index];
                        final turnos = agrupados[fecha]!;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 4, bottom: 6),
                                child: Text(
                                  FormatService.fechaLegible(fecha),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                              ),
                              ...turnos.map((c) => _corteCard(context, c, isDark)),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.16 : 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _corteCard(BuildContext context, CorteCajaModel c, bool isDark) {
    final esMatutino = c.turno == TurnoCorte.matutino;
    final turnoColor = esMatutino ? AppColors.matutino : AppColors.vespertino;
    final turnoBg = isDark
        ? turnoColor.withValues(alpha: 0.2)
        : (esMatutino ? AppColors.matutinoSoft : AppColors.vespertinoSoft);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _abrirDetalle(context, c),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: turnoBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          esMatutino ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
                          size: 14,
                          color: turnoColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          c.turno.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: turnoColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.encargadoNombre,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'ver') _abrirDetalle(context, c);
                      if (action == 'editar') _confirmarEditar(context, c);
                      if (action == 'eliminar') _confirmarEliminar(context, c);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'ver', child: Text('Ver detalle / PDF')),
                      PopupMenuItem(value: 'editar', child: Text('Editar')),
                      PopupMenuItem(
                        value: 'eliminar',
                        child: Text('Eliminar', style: TextStyle(color: AppColors.gastos)),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _colDato('Ventas', FormatService.moneda(c.totalVentas), AppColors.ventas),
                  _colDato('Gastos', FormatService.moneda(c.totalGastos), AppColors.gastos),
                  _colDato('Balance', FormatService.moneda(c.balanceGeneral), AppColors.balance),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colDato(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}
