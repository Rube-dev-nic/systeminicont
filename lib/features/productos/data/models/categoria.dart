class Categoria {
  final String id;
  final String nombre;
  final String? categoriaPadreId;

  const Categoria({
    required this.id,
    required this.nombre,
    this.categoriaPadreId,
  });

  factory Categoria.fromMap(Map<String, dynamic> data) {
    return Categoria(
      id: data['id']?.toString() ?? '',
      nombre: data['nombre']?.toString() ?? '',
      categoriaPadreId: data['categoria_padre_id']?.toString(),
    );
  }

  @override
  String toString() => nombre;
}
