class Bodega {
  final String id;
  final String nombre;

  const Bodega({required this.id, required this.nombre});

  factory Bodega.fromMap(Map<String, dynamic> data) {
    return Bodega(
      id: data['id']?.toString() ?? '',
      nombre: data['nombre']?.toString() ?? '',
    );
  }
}
