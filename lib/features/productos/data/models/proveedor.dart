class Proveedor {
  final String id;
  final String nombre;
  final String? telefono;
  final String? correo;

  const Proveedor({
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

  @override
  String toString() => nombre;
}
