import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/dashboard_controller.dart';
import '../../models/corte_caja_model.dart';
import '../../models/dashboard_resumen_model.dart';
import '../../services/format_service.dart';
import '../../theme/app_colors.dart';
import '../historial/corte_detalle_view.dart';

/// Dashboard semanal con indicadores clave, estado de hoy y gráfica de barras.
class DashboardView extends StatelessWidget {
  final VoidCallback onNuevoCorte;
  final void Function(CorteCompletoModel data) onEditarCorte;

  const DashboardView({
    super.key,
    required this.onNuevoCorte,
    required this.onEditarCorte,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DashboardController>();
    final data = ctrl.resumen;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (ctrl.cargando && data.dias.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: ctrl.cargarSemanaActual,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Encabezado de la semana actual
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumen de la Semana',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      FormatService.rangoCorto(data.inicioSemana, data.finSemana),
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primaryMint.withValues(alpha: 0.2)
                      : AppColors.primaryMintLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${data.cortesRegistrados} / 14 turnos',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: AppColors.primaryMint,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Tarjeta destacada: Balance General Semanal
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF233834), const Color(0xFF232D42)]
                    : [AppColors.primaryMintLight, AppColors.balanceSoft],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Balance General de la Semana',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  FormatService.moneda(data.balanceSemana),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppColors.balance,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _metricPill(
                        'Ventas',
                        FormatService.moneda(data.ventasSemana),
                        AppColors.ventas,
                        isDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _metricPill(
                        'Gastos',
                        FormatService.moneda(data.gastosSemana),
                        AppColors.gastos,
                        isDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Estado de los turnos de hoy
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Turnos de hoy',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: onNuevoCorte,
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Nuevo corte'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _estadoTurno(
                        'Matutino',
                        data.hoyMatutinoHecho,
                        AppColors.matutino,
                        isDark,
                      ),
                      const SizedBox(width: 10),
                      _estadoTurno(
                        'Vespertino',
                        data.hoyVespertinoHecho,
                        AppColors.vespertino,
                        isDark,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Gráfica semanal Ventas vs Gastos
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Ventas vs Gastos (Semana)',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      _LegendDot(color: AppColors.ventas, label: 'Ventas'),
                      SizedBox(width: 10),
                      _LegendDot(color: AppColors.gastos, label: 'Gastos'),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 180,
                    child: _buildGraficaSemanal(data.dias, isDark),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Últimos cortes registrados
          const Text(
            'Últimos cortes',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (data.recientes.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Aún no hay cortes registrados. Toca "Nuevo corte" para iniciar.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ...data.recientes.map((c) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    onTap: () {
                      if (c.id == null) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CorteDetalleView(
                            corteId: c.id!,
                            onEditar: onEditarCorte,
                          ),
                        ),
                      );
                    },
                    leading: CircleAvatar(
                      backgroundColor: c.turno == TurnoCorte.matutino
                          ? AppColors.matutino.withValues(alpha: 0.2)
                          : AppColors.vespertino.withValues(alpha: 0.2),
                      child: Icon(
                        c.turno == TurnoCorte.matutino
                            ? Icons.wb_sunny_outlined
                            : Icons.nights_stay_outlined,
                        color: c.turno == TurnoCorte.matutino
                            ? AppColors.matutino
                            : AppColors.vespertino,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      '${FormatService.fechaLegible(c.fecha)} · ${c.turno.label}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: Text('Encargado: ${c.encargadoNombre}'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          FormatService.moneda(c.balanceGeneral),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.balance,
                          ),
                        ),
                        Text(
                          'Ventas: ${FormatService.moneda(c.totalVentas)}',
                          style: const TextStyle(fontSize: 11, color: AppColors.ventas),
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  Widget _metricPill(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface.withValues(alpha: 0.8) : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _estadoTurno(String nombre, bool hecho, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: hecho
              ? AppColors.ventas.withValues(alpha: isDark ? 0.2 : 0.14)
              : color.withValues(alpha: isDark ? 0.12 : 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              hecho ? Icons.check_circle : Icons.schedule,
              size: 18,
              color: hecho ? AppColors.ventas : color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$nombre\n${hecho ? "Registrado" : "Pendiente"}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGraficaSemanal(List<DiaResumenModel> dias, bool isDark) {
    double maxY = 100;
    for (final d in dias) {
      if (d.ventas > maxY) maxY = d.ventas;
      if (d.gastos > maxY) maxY = d.gastos;
    }
    maxY = maxY * 1.15;

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) => FlLine(
            color: (isDark ? AppColors.darkBorder : AppColors.lightBorder).withValues(alpha: 0.7),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                final i = value.toInt();
                if (i < 0 || i >= dias.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    dias[i].diaCorto,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(dias.length, (i) {
          final d = dias[i];
          return BarChartGroupData(
            x: i,
            barsSpace: 4,
            barRods: [
              BarChartRodData(
                toY: d.ventas,
                width: 9,
                color: AppColors.ventas,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
              BarChartRodData(
                toY: d.gastos,
                width: 9,
                color: AppColors.gastos,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
