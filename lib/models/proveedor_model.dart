/// Modelo del catálogo de proveedores.
class ProveedorModel {
  final int? id;
  final String nombre;

  const ProveedorModel({
    this.id,
    required this.nombre,
  });

  factory ProveedorModel.fromMap(Map<String, dynamic> map) {
    return ProveedorModel(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nombre': nombre.trim(),
    };
  }
}
