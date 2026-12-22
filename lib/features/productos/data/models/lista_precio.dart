class ListaPrecio {
  final String id;
  final String nombre;

  const ListaPrecio({required this.id, required this.nombre});

  ListaPrecio copyWith({String? nombre}) =>
      ListaPrecio(id: id, nombre: nombre ?? this.nombre);

  factory ListaPrecio.fromMap(Map<String, dynamic> data) {
    return ListaPrecio(
      id: data['id']?.toString() ?? '',
      nombre: data['nombre']?.toString() ?? '',
    );
  }

  @override
  String toString() => nombre;
}

class ItemListaPrecio {
  final String listaId;
  final String varianteId;
  final double precio;
  final double? precioBase;
  final String? sku;
  final String? productoNombre;
  final String? talla;
  final String? color;
  final bool? varianteActiva;

  ItemListaPrecio({
    required this.listaId,
    required this.varianteId,
    required this.precio,
    this.precioBase,
    this.sku,
    this.productoNombre,
    this.talla,
    this.color,
    this.varianteActiva,
  });

  factory ItemListaPrecio.fromMap(Map<String, dynamic> data) {
    final variante = data['variantes'] as Map<String, dynamic>?;
    final producto = variante?['productos'] as Map<String, dynamic>?;
    return ItemListaPrecio(
      listaId: data['lista_id']?.toString() ?? '',
      varianteId: data['variante_id']?.toString() ?? '',
      precio: (data['precio'] ?? 0) is num
          ? (data['precio'] as num).toDouble()
          : double.tryParse(data['precio']?.toString() ?? '0') ?? 0,
      precioBase: _doubleOrNull(variante?['precio']),
      sku: variante?['sku']?.toString(),
      productoNombre: producto?['nombre']?.toString(),
      talla: variante?['talla']?.toString(),
      color: variante?['color']?.toString(),
      varianteActiva: variante?['activo'] as bool?,
    );
  }

  Map<String, dynamic> toMap() {
    return {'lista_id': listaId, 'variante_id': varianteId, 'precio': precio};
  }

  static double? _doubleOrNull(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}
