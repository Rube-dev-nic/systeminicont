class ExistenciaInventario {
  final String varianteId;
  final String sku;
  final String productoNombre;
  final String bodegaNombre;
  final double cantidad;
  final double stockMinimo;

  const ExistenciaInventario({
    required this.varianteId,
    required this.sku,
    required this.productoNombre,
    required this.bodegaNombre,
    required this.cantidad,
    required this.stockMinimo,
  });

  factory ExistenciaInventario.fromMap(Map<String, dynamic> data) {
    final variante = data['variantes'];
    final producto = variante is Map ? variante['productos'] : null;
    final bodega = data['bodegas'];
    return ExistenciaInventario(
      varianteId: data['variante_id'].toString(),
      sku: variante is Map ? variante['sku']?.toString() ?? '' : '',
      productoNombre: producto is Map
          ? producto['nombre']?.toString() ?? 'Producto'
          : 'Producto',
      bodegaNombre: bodega is Map
          ? bodega['nombre']?.toString() ?? 'Bodega'
          : 'Bodega',
      cantidad: _numero(data['cantidad']),
      stockMinimo: variante is Map ? _numero(variante['stock_minimo']) : 0,
    );
  }

  bool get stockBajo => stockMinimo > 0 && cantidad <= stockMinimo;

  static double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.parse(valor.toString());
  }
}
