import 'package:flutter/foundation.dart';

import '../models/encargado_model.dart';
import '../models/proveedor_model.dart';
import '../services/database_service.dart';

/// Controlador para catálogos de encargados y proveedores.
class CatalogoController extends ChangeNotifier {
  final DatabaseService _db;

  List<EncargadoModel> encargados = [];
  List<ProveedorModel> proveedores = [];
  bool cargando = false;

  CatalogoController(this._db);

  /// Búsqueda lazy: solo consulta cuando el usuario escribe.
  Future<List<String>> buscarEncargados(String texto) async {
    if (texto.trim().isEmpty) return [];
    final rows = await _db.buscarEncargados(texto);
    return rows.map((e) => e.nombre).toList();
  }

  /// Búsqueda lazy: solo consulta cuando el usuario escribe.
  Future<List<String>> buscarProveedores(String texto) async {
    if (texto.trim().isEmpty) return [];
    final rows = await _db.buscarProveedores(texto);
    return rows.map((p) => p.nombre).toList();
  }

  /// Carga ambos catálogos (usado solo en la pantalla de Ajustes).
  Future<void> cargarTodos() async {
    cargando = true;
    notifyListeners();
    encargados = await _db.listarEncargados();
    proveedores = await _db.listarProveedores();
    cargando = false;
    notifyListeners();
  }

  Future<String?> eliminarEncargado(int id) async {
    try {
      await _db.eliminarEncargado(id);
      await cargarTodos();
      return null;
    } catch (_) {
      return 'No se puede eliminar porque está asignado a un corte existente.';
    }
  }

  Future<String?> eliminarProveedor(int id) async {
    try {
      await _db.eliminarProveedor(id);
      await cargarTodos();
      return null;
    } catch (_) {
      return 'No se puede eliminar porque tiene gastos registrados.';
    }
  }
}
