import 'package:flutter/material.dart';

import '../../../services/format_service.dart';
import '../../../theme/app_colors.dart';

/// Tarjeta de balanceo final: muestra totales, gastos informativos y balance general.
class BalanceoCard extends StatelessWidget {
  final double totalBilletes;
  final double totalMonedas;
  final double totalVentas;
  final double totalGastos;
  final double balanceGeneral;

  const BalanceoCard({
    super.key,
    required this.totalBilletes,
    required this.totalMonedas,
    required this.totalVentas,
    required this.totalGastos,
    required this.balanceGeneral,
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
            const Text(
              'Balanceo del Corte',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            _fila('Total Billetes', FormatService.moneda(totalBilletes)),
            const SizedBox(height: 6),
            _fila('Total Monedas', FormatService.moneda(totalMonedas)),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1),
            ),
            _fila(
              'Total Ventas (Billetes + Monedas)',
              FormatService.moneda(totalVentas),
              destacado: true,
              color: AppColors.ventas,
            ),
            const SizedBox(height: 8),
            _fila(
              'Total Gastos (informativo)',
              FormatService.moneda(totalGastos),
              color: AppColors.gastos,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.balance.withValues(alpha: 0.18)
                    : AppColors.balanceSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Balance General',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        Text(
                          'Ventas - Gastos',
                          style: TextStyle(fontSize: 12, color: AppColors.lightTextMuted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    FormatService.moneda(balanceGeneral),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.balance,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fila(String label, String value, {bool destacado = false, Color? color}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: destacado ? 15 : 14,
              fontWeight: destacado ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: destacado ? 16 : 14,
            fontWeight: destacado ? FontWeight.w800 : FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
