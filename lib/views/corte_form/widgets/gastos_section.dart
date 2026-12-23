import 'package:flutter/material.dart';

import '../../../controllers/corte_form_controller.dart';
import '../../../models/corte_gasto_model.dart';
import '../../../services/format_service.dart';
import '../../../services/input_formatters.dart';
import '../../../theme/app_colors.dart';
import 'autocomplete_lazy_field.dart';

/// Sección de gastos: proveedor (autocompletado lazy) + monto y lista acumulada.
class GastosSection extends StatefulWidget {
  final List<CorteGastoModel> gastos;
  final double totalGastos;
  final Future<List<String>> Function(String query) onBuscarProveedor;
  final void Function(String proveedor, double monto) onAgregar;
  final void Function(int index) onEliminar;

  const GastosSection({
    super.key,
    required this.gastos,
    required this.totalGastos,
    required this.onBuscarProveedor,
    required this.onAgregar,
    required this.onEliminar,
  });

  @override
  State<GastosSection> createState() => _GastosSectionState();
}

class _GastosSectionState extends State<GastosSection> {
  final _proveedorCtrl = TextEditingController();
  final _montoCtrl = TextEditingController();

  @override
  void dispose() {
    _proveedorCtrl.dispose();
    _montoCtrl.dispose();
    super.dispose();
  }

  void _agregar() {
    final proveedor = _proveedorCtrl.text.trim();
    final monto = double.tryParse(_montoCtrl.text.trim()) ?? 0;
    if (proveedor.isEmpty || monto <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un proveedor y un monto mayor a 0.')),
      );
      return;
    }
    widget.onAgregar(proveedor, monto);
    _proveedorCtrl.clear();
    _montoCtrl.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.gastos.withValues(alpha: 0.2)
                        : AppColors.gastosSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.receipt_long_outlined, color: AppColors.gastos, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Gastos de caja',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  FormatService.moneda(widget.totalGastos),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.gastos,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AutocompleteLazyField(
              controller: _proveedorCtrl,
              label: 'Proveedor',
              hint: 'Escribe para buscar o agregar proveedor',
              icon: Icons.storefront_outlined,
              onSearch: widget.onBuscarProveedor,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _montoCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      DecimalLimitTextInputFormatter(
                        maxIntegerDigits: CorteFormController.maxDigitosEnterosGasto,
                        maxDecimalDigits: 2,
                      ),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Monto pagado',
                      prefixText: '\$ ',
                      hintText: '0.00',
                    ),
                    onSubmitted: (_) => _agregar(),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _agregar,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gastos,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  ),
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Agregar'),
                ),
              ],
            ),
            if (widget.gastos.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 8),
              ...List.generate(widget.gastos.length, (i) {
                final g = widget.gastos[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          g.proveedorNombre,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        FormatService.moneda(g.monto),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.gastos,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.gastos),
                        onPressed: () => widget.onEliminar(i),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
