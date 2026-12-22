class ArticuloVenta {
  final String productoId;
  final String varianteId;
  final String nombre;
  final String sku;
  final String? talla;
  final String? color;
  final List<String> codigosBarras;
  final double precioBase;
  final double existencias;

  const ArticuloVenta({
    required this.productoId,
    required this.varianteId,
    required this.nombre,
    required this.sku,
    required this.codigosBarras,
    required this.precioBase,
    required this.existencias,
    this.talla,
    this.color,
  });

  String get descripcion {
    final detalle = [
      nombre,
      sku,
      if (talla?.isNotEmpty == true) 'Talla $talla',
      if (color?.isNotEmpty == true) 'Color $color',
    ];
    return detalle.join(' • ');
  }
}
