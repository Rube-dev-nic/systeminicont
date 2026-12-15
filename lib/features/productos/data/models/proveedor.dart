class Proveedor {
  final String id;
  final String nombre;
  final String? telefono;
  final String? correo;

  Proveedor({
    required this.id,
    required this.nombre,
    this.telefono,
    this.correo,
  });

  factory Proveedor.fromMap(Map<String, dynamic> data) {
    return Proveedor(
      id: data['id']?.toString() ?? '',
      nombre: data['nombre']?.toString() ?? '',
      telefono: data['telefono']?.toString(),
      correo: data['correo']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombre': nombre,
      'telefono': telefono,
      'correo': correo,
    };
  }

  @override
  String toString() => nombre;
}
