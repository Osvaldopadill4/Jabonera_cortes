/// Modelo del catálogo de encargados.
class EncargadoModel {
  final int? id;
  final String nombre;

  const EncargadoModel({
    this.id,
    required this.nombre,
  });

  factory EncargadoModel.fromMap(Map<String, dynamic> map) {
    return EncargadoModel(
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
