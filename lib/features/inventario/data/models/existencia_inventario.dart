class ExistenciaInventario {
  final String varianteId;
  final String sku;
  final String productoNombre;
  final String? categoriaId;
  final String? categoriaNombre;
  final String bodegaNombre;
  final double cantidad;
  final int movimientos;
  final DateTime? ultimaEntrada;

  const ExistenciaInventario({
    required this.varianteId,
    required this.sku,
    required this.productoNombre,
    required this.categoriaId,
    required this.categoriaNombre,
    required this.bodegaNombre,
    required this.cantidad,
    required this.movimientos,
    required this.ultimaEntrada,
  });

  factory ExistenciaInventario.fromMap(
    Map<String, dynamic> data, {
    int movimientos = 0,
    DateTime? ultimaEntrada,
  }) {
    final variante = data['variantes'];
    final producto = variante is Map ? variante['productos'] : null;
    final categoria = producto is Map ? producto['categorias'] : null;
    final bodega = data['bodegas'];
    return ExistenciaInventario(
      varianteId: data['variante_id'].toString(),
      sku: variante is Map ? variante['sku']?.toString() ?? '' : '',
      productoNombre: producto is Map
          ? producto['nombre']?.toString() ?? 'Producto'
          : 'Producto',
      categoriaId: producto is Map
          ? producto['categoria_id']?.toString()
          : null,
      categoriaNombre: categoria is Map
          ? categoria['nombre']?.toString()
          : null,
      bodegaNombre: bodega is Map
          ? bodega['nombre']?.toString() ?? 'Bodega'
          : 'Bodega',
      cantidad: _numero(data['cantidad']),
      movimientos: movimientos,
      ultimaEntrada: ultimaEntrada,
    );
  }

  bool get agotado => cantidad <= 0;
  bool get pocasDisponibles => cantidad > 0 && cantidad <= 5;

  String get estado {
    if (agotado) return 'Existencias agotadas';
    if (pocasDisponibles) return 'Quedan pocas disponibles';
    return 'Todo bien';
  }

  static double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.parse(valor.toString());
  }
}
