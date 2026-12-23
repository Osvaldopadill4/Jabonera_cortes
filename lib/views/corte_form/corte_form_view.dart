import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/catalogo_controller.dart';
import '../../controllers/corte_form_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/historial_controller.dart';
import '../../models/corte_billete_model.dart';
import '../../models/corte_caja_model.dart';
import '../../models/corte_moneda_model.dart';
import '../../services/format_service.dart';
import '../../theme/app_colors.dart';
import 'widgets/autocomplete_lazy_field.dart';
import 'widgets/balanceo_card.dart';
import 'widgets/billetes_section.dart';
import 'widgets/gastos_section.dart';
import 'widgets/monedas_section.dart';

/// Vista de captura y edición de un corte de caja.
class CorteFormView extends StatefulWidget {
  final VoidCallback? onGuardado;

  const CorteFormView({super.key, this.onGuardado});

  @override
  State<CorteFormView> createState() => _CorteFormViewState();
}

class _CorteFormViewState extends State<CorteFormView> {
  final _encargadoCtrl = TextEditingController();
  final Map<int, TextEditingController> _billeteCtrls = {
    for (final d in CorteBilleteModel.denominaciones) d: TextEditingController(),
  };
  final Map<double, TextEditingController> _monedaCtrls = {
    for (final d in CorteMonedaModel.denominaciones) d: TextEditingController(),
  };

  int? _lastSyncedEditingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sincronizarInputsDesdeController(context.read<CorteFormController>());
    });
  }

  @override
  void dispose() {
    _encargadoCtrl.dispose();
    for (final c in _billeteCtrls.values) {
      c.dispose();
    }
    for (final c in _monedaCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _sincronizarInputsDesdeController(CorteFormController ctrl) {
    _lastSyncedEditingId = ctrl.editingId;
    _encargadoCtrl.text = ctrl.encargado;

    for (final d in CorteBilleteModel.denominaciones) {
      final qty = ctrl.cantidadesBilletes[d] ?? 0;
      _billeteCtrls[d]!.text = qty > 0 ? '$qty' : '';
    }
    for (final d in CorteMonedaModel.denominaciones) {
      final val = ctrl.totalesMonedas[d] ?? 0.0;
      _monedaCtrls[d]!.text = val > 0 ? val.toStringAsFixed(val.truncateToDouble() == val ? 0 : 2) : '';
    }
  }

  void _limpiarInputs() {
    _encargadoCtrl.clear();
    for (final c in _billeteCtrls.values) {
      c.clear();
    }
    for (final c in _monedaCtrls.values) {
      c.clear();
    }
  }

  Future<void> _elegirFecha(CorteFormController ctrl) async {
    final firstDate = DateTime(2020);
    final lastDate = DateTime(DateTime.now().year + 50, 12, 31);
    final initialDate = ctrl.fecha.isBefore(firstDate)
        ? firstDate
        : (ctrl.fecha.isAfter(lastDate) ? lastDate : ctrl.fecha);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('es', 'MX'),
    );
    if (picked != null) {
      ctrl.setFecha(picked);
    }
  }

  Future<void> _guardar(CorteFormController ctrl) async {
    // Al editar un corte existente, solicita confirmación previa.
    if (ctrl.esEdicion) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirmar cambios'),
          content: const Text('¿Deseas guardar las modificaciones de este corte de caja?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Guardar cambios'),
            ),
          ],
        ),
      );
      if (confirmar != true) return;
    }

    final eraEdicion = ctrl.esEdicion;
    final error = await ctrl.guardar();
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.gastos),
      );
      return;
    }

    _limpiarInputs();
    _lastSyncedEditingId = null;

    await Future.wait([
      context.read<DashboardController>().cargarSemanaActual(),
      context.read<HistorialController>().cargar(),
    ]);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(eraEdicion ? 'Corte actualizado correctamente.' : 'Corte guardado correctamente.'),
        backgroundColor: AppColors.ventas,
      ),
    );
    widget.onGuardado?.call();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<CorteFormController>();
    final catalogo = context.read<CatalogoController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_lastSyncedEditingId != ctrl.editingId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sincronizarInputsDesdeController(ctrl);
      });
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        if (ctrl.esEdicion)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.secondaryLavender.withValues(alpha: 0.2)
                  : AppColors.secondaryLavenderLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.edit_note, color: AppColors.secondaryLavender),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Editando un corte existente',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    ctrl.limpiar();
                    _limpiarInputs();
                    _lastSyncedEditingId = null;
                  },
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ),

        // 1. Datos generales: Fecha, Encargado y Turno
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Datos del Corte',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () => _elegirFecha(ctrl),
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fecha del corte',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(
                      FormatService.fechaLegible(FormatService.fechaSql(ctrl.fecha)),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AutocompleteLazyField(
                  controller: _encargadoCtrl,
                  label: 'Encargado de caja',
                  hint: 'Escribe para buscar o registrar encargado',
                  icon: Icons.person_outline,
                  onSearch: catalogo.buscarEncargados,
                  onChanged: ctrl.setEncargado,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Turno',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _turnoChip(
                      context,
                      label: 'Matutino',
                      icon: Icons.wb_sunny_outlined,
                      selected: ctrl.turno == TurnoCorte.matutino,
                      color: AppColors.matutino,
                      softColor: AppColors.matutinoSoft,
                      onTap: () => ctrl.setTurno(TurnoCorte.matutino),
                    ),
                    const SizedBox(width: 10),
                    _turnoChip(
                      context,
                      label: 'Vespertino',
                      icon: Icons.nights_stay_outlined,
                      selected: ctrl.turno == TurnoCorte.vespertino,
                      color: AppColors.vespertino,
                      softColor: AppColors.vespertinoSoft,
                      onTap: () => ctrl.setTurno(TurnoCorte.vespertino),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // 2. Billetes
        BilletesSection(
          controllers: _billeteCtrls,
          cantidades: ctrl.cantidadesBilletes,
          totalBilletes: ctrl.totalBilletes,
          onChanged: ctrl.setCantidadBillete,
        ),

        const SizedBox(height: 14),

        // 3. Monedas
        MonedasSection(
          controllers: _monedaCtrls,
          totales: ctrl.totalesMonedas,
          totalMonedas: ctrl.totalMonedas,
          onChanged: ctrl.setTotalMoneda,
        ),

        const SizedBox(height: 14),

        // 4. Gastos
        GastosSection(
          gastos: ctrl.gastos,
          totalGastos: ctrl.totalGastos,
          onBuscarProveedor: catalogo.buscarProveedores,
          onAgregar: ctrl.agregarGasto,
          onEliminar: ctrl.eliminarGasto,
        ),

        const SizedBox(height: 14),

        // 5. Balanceo final
        BalanceoCard(
          totalBilletes: ctrl.totalBilletes,
          totalMonedas: ctrl.totalMonedas,
          totalVentas: ctrl.totalVentas,
          totalGastos: ctrl.totalGastos,
          balanceGeneral: ctrl.balanceGeneral,
        ),

        const SizedBox(height: 18),

        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: ctrl.guardando ? null : () => _guardar(ctrl),
            icon: ctrl.guardando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(ctrl.esEdicion ? 'Actualizar Corte' : 'Guardar Corte de Caja'),
          ),
        ),
      ],
    );
  }

  Widget _turnoChip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool selected,
    required Color color,
    required Color softColor,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? color.withValues(alpha: 0.25) : softColor)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? color
                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? color : null),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? color : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
