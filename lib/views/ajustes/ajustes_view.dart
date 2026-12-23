import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/catalogo_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/historial_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../services/backup_service.dart';
import '../../theme/app_colors.dart';

/// Vista de ajustes: cambio entre modo claro/oscuro, respaldos y gestión de catálogos.
class AjustesView extends StatefulWidget {
  const AjustesView({super.key});

  @override
  State<AjustesView> createState() => _AjustesViewState();
}

class _AjustesViewState extends State<AjustesView> {
  bool _procesandoRespaldo = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CatalogoController>().cargarTodos();
    });
  }

  Future<void> _exportarRespaldo() async {
    if (_procesandoRespaldo) return;
    setState(() => _procesandoRespaldo = true);
    try {
      final total = await context.read<BackupService>().exportarRespaldo();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            total == 0
                ? 'Respaldo generado (sin cortes registrados aún).'
                : 'Respaldo listo con $total corte(s).',
          ),
          backgroundColor: AppColors.ventas,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo exportar el respaldo de cortes.'),
          backgroundColor: AppColors.gastos,
        ),
      );
    } finally {
      if (mounted) setState(() => _procesandoRespaldo = false);
    }
  }

  Future<void> _importarRespaldo() async {
    if (_procesandoRespaldo) return;
    setState(() => _procesandoRespaldo = true);
    try {
      final res = await context.read<BackupService>().importarRespaldoDesdeArchivo();
      if (res == null || !mounted) return;

      await Future.wait([
        context.read<DashboardController>().cargarSemanaActual(),
        context.read<HistorialController>().cargar(),
        context.read<CatalogoController>().cargarTodos(),
      ]);
      if (!mounted) return;

      final mensaje = res.omitidos > 0
          ? 'Se restauraron ${res.importados} corte(s) (${res.omitidos} ya existían).'
          : 'Se restauraron ${res.importados} corte(s) correctamente.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje), backgroundColor: AppColors.ventas),
      );
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.gastos),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo importar el archivo de respaldo.'),
          backgroundColor: AppColors.gastos,
        ),
      );
    } finally {
      if (mounted) setState(() => _procesandoRespaldo = false);
    }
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

        // Respaldos de cortes
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Respaldos de cortes',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Comparte tu respaldo por WhatsApp o Drive para llevar tus cortes a otro celular.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _procesandoRespaldo ? null : _exportarRespaldo,
                        icon: const Icon(Icons.upload_file_outlined, size: 18),
                        label: const Text('Exportar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _procesandoRespaldo ? null : _importarRespaldo,
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: const Text('Importar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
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
