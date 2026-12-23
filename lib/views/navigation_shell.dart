import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/catalogo_controller.dart';
import '../controllers/corte_form_controller.dart';
import '../controllers/dashboard_controller.dart';
import '../controllers/historial_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/corte_caja_model.dart';
import 'ajustes/ajustes_view.dart';
import 'corte_form/corte_form_view.dart';
import 'dashboard/dashboard_view.dart';
import 'historial/historial_view.dart';

/// Contenedor principal con barra de navegación inferior para las 4 pestañas.
class NavigationShell extends StatefulWidget {
  const NavigationShell({super.key});

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  int _tabIndex = 0;

  static const _titulos = [
    'Cortes de Caja',
    'Nuevo Corte',
    'Historial',
    'Ajustes',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DashboardController>().cargarSemanaActual();
      context.read<HistorialController>().cargar();
    });
  }

  void _irA(int index) {
    setState(() => _tabIndex = index);
    if (index == 0) {
      context.read<DashboardController>().cargarSemanaActual();
    } else if (index == 2) {
      context.read<HistorialController>().cargar();
    } else if (index == 3) {
      context.read<CatalogoController>().cargarTodos();
    }
  }

  void _abrirEdicion(CorteCompletoModel data) {
    context.read<CorteFormController>().cargarParaEdicion(data);
    setState(() => _tabIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final themeCtrl = context.watch<ThemeController>();
    final formCtrl = context.watch<CorteFormController>();

    final tituloActual = _tabIndex == 1 && formCtrl.esEdicion
        ? 'Editar Corte'
        : _titulos[_tabIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text(tituloActual),
        actions: [
          IconButton(
            tooltip: themeCtrl.isDark ? 'Cambiar a modo claro' : 'Cambiar a modo oscuro',
            icon: Icon(
              themeCtrl.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: themeCtrl.alternar,
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          DashboardView(
            onNuevoCorte: () {
              context.read<CorteFormController>().limpiar();
              _irA(1);
            },
            onEditarCorte: _abrirEdicion,
          ),
          CorteFormView(
            onGuardado: () => _irA(2),
          ),
          HistorialView(
            onEditarCorte: _abrirEdicion,
          ),
          const AjustesView(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _irA,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_box_outlined),
            selectedIcon: Icon(Icons.add_box),
            label: 'Corte',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Historial',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}
