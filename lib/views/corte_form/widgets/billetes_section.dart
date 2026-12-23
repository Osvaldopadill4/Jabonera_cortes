import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../controllers/corte_form_controller.dart';
import '../../../models/corte_billete_model.dart';
import '../../../services/format_service.dart';
import '../../../theme/app_colors.dart';

/// Sección de captura de billetes: cantidad × denominación = subtotal automático.
class BilletesSection extends StatelessWidget {
  final Map<int, TextEditingController> controllers;
  final Map<int, int> cantidades;
  final double totalBilletes;
  final void Function(int denominacion, int cantidad) onChanged;

  const BilletesSection({
    super.key,
    required this.controllers,
    required this.cantidades,
    required this.totalBilletes,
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
                        ? AppColors.ventas.withValues(alpha: 0.2)
                        : AppColors.ventasSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.payments_outlined, color: AppColors.ventas, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Billetes (por cantidad)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  FormatService.moneda(totalBilletes),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ventas,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...CorteBilleteModel.denominaciones.map((denom) {
              final qty = cantidades[denom] ?? 0;
              final subtotal = (denom * qty).toDouble();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 74,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceAlt
                            : AppColors.primaryMintLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '\$$denom',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: isDark ? const Color(0xFF6CD0B1) : AppColors.primaryMint,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: controllers[denom],
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(
                            CorteFormController.maxDigitosBillete,
                          ),
                        ],
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          hintText: '0',
                          isDense: true,
                        ),
                        onChanged: (v) {
                          onChanged(denom, int.tryParse(v) ?? 0);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 104,
                      child: Text(
                        FormatService.moneda(subtotal),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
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
