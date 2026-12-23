import 'package:flutter/material.dart';

import '../../../controllers/corte_form_controller.dart';
import '../../../models/corte_moneda_model.dart';
import '../../../services/format_service.dart';
import '../../../services/input_formatters.dart';
import '../../../theme/app_colors.dart';

/// Sección de captura de monedas: se ingresa el monto total por cada denominación.
class MonedasSection extends StatelessWidget {
  final Map<double, TextEditingController> controllers;
  final Map<double, double> totales;
  final double totalMonedas;
  final void Function(double denominacion, double monto) onChanged;

  const MonedasSection({
    super.key,
    required this.controllers,
    required this.totales,
    required this.totalMonedas,
    required this.onChanged,
  });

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
                        ? AppColors.monedas.withValues(alpha: 0.2)
                        : AppColors.monedasSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.monetization_on_outlined, color: AppColors.monedas, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Monedas (total en pesos)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  FormatService.moneda(totalMonedas),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.monedas,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...CorteMonedaModel.denominaciones.map((denom) {
              final esMonedaCerrada = denom >= 1.0;
              final montoActual = totales[denom] ?? 0.0;
              final esMultiploValido = CorteFormController.esMultiploExactoMoneda(
                denom,
                montoActual,
              );
              final etiqueta = FormatService.etiquetaMoneda(denom);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 74,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceAlt
                            : AppColors.monedasSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        etiqueta,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.monedas,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: controllers[denom],
                        keyboardType: esMonedaCerrada
                            ? TextInputType.number
                            : const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          DecimalLimitTextInputFormatter(
                            maxIntegerDigits: CorteFormController.maxDigitosEnterosMoneda,
                            maxDecimalDigits: esMonedaCerrada ? 0 : 2,
                          ),
                        ],
                        decoration: InputDecoration(
                          prefixText: '\$ ',
                          hintText: esMonedaCerrada ? '0' : '0.00',
                          isDense: true,
                          errorText: esMultiploValido
                              ? null
                              : 'Debe ser múltiplo de $etiqueta',
                        ),
                        onChanged: (v) {
                          onChanged(denom, double.tryParse(v) ?? 0.0);
                        },
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
