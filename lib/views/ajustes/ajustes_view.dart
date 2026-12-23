import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/catalogo_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../theme/app_colors.dart';

/// Vista de ajustes: cambio entre modo claro/oscuro y gestión de catálogos.
class AjustesView extends StatefulWidget {
  const AjustesView({super.key});

  @override
  State<AjustesView> createState() => _AjustesViewState();
}

class _AjustesViewState extends State<AjustesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CatalogoController>().cargarTodos();
    });
  }

  Future<void> _eliminarItem({
    required String tipo,
    required String nombre,
    required Future<String?> Function() accion,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Eliminar $tipo'),
        content: Text('¿Deseas eliminar "$nombre" del catálogo?'),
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

    final error = await accion();
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.gastos),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeCtrl = context.watch<ThemeController>();
    final catCtrl = context.watch<CatalogoController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Apariencia
        Card(
          child: SwitchListTile(
            secondary: Icon(
              themeCtrl.isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
              color: themeCtrl.isDark ? AppColors.secondaryLavender : AppColors.matutino,
            ),
            title: const Text('Modo oscuro', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Alterna entre apariencia clara y oscura'),
            value: themeCtrl.isDark,
            onChanged: (_) => themeCtrl.alternar(),
          ),
        ),

        const SizedBox(height: 16),

        // Catálogo de encargados
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Catálogo de Encargados',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (catCtrl.encargados.isEmpty)
                  const Text('Se guardan automáticamente al registrar cortes.')
                else
                  ...catCtrl.encargados.map((e) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.person_outline, size: 20),
                        title: Text(e.nombre),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.gastos),
                          onPressed: e.id == null
                              ? null
                              : () => _eliminarItem(
                                    tipo: 'encargado',
                                    nombre: e.nombre,
                                    accion: () => catCtrl.eliminarEncargado(e.id!),
                                  ),
                        ),
                      )),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Catálogo de proveedores
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Catálogo de Proveedores',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (catCtrl.proveedores.isEmpty)
                  const Text('Se guardan automáticamente al registrar gastos.')
                else
                  ...catCtrl.proveedores.map((p) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.storefront_outlined, size: 20),
                        title: Text(p.nombre),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.gastos),
                          onPressed: p.id == null
                              ? null
                              : () => _eliminarItem(
                                    tipo: 'proveedor',
                                    nombre: p.nombre,
                                    accion: () => catCtrl.eliminarProveedor(p.id!),
                                  ),
                        ),
                      )),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
