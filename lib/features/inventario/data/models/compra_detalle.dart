class VarianteCompra {
  final String id;
  final String sku;
  final String productoNombre;
  final double costo;

  const VarianteCompra({
    required this.id,
    required this.sku,
    required this.productoNombre,
    required this.costo,
  });

  factory VarianteCompra.fromMap(Map<String, dynamic> data) {
    final producto = data['productos'];
    return VarianteCompra(
      id: data['id'].toString(),
      sku: data['sku']?.toString() ?? '',
      productoNombre: producto is Map
          ? producto['nombre']?.toString() ?? 'Producto'
          : 'Producto',
      costo: _numero(data['costo']),
    );
  }

  static double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.parse(valor.toString());
  }
}

class CompraDetalle {
  final String varianteId;
  final String sku;
  final String productoNombre;
  final double cantidad;
  final double costoUnitario;

  const CompraDetalle({
    required this.varianteId,
    required this.sku,
    required this.productoNombre,
    required this.cantidad,
    required this.costoUnitario,
  });

  factory CompraDetalle.fromMap(Map<String, dynamic> data) {
    final variante = data['variantes'];
    final producto = variante is Map ? variante['productos'] : null;
    return CompraDetalle(
      varianteId: data['variante_id'].toString(),
      sku: variante is Map ? variante['sku']?.toString() ?? '' : '',
      productoNombre: producto is Map
          ? producto['nombre']?.toString() ?? 'Producto'
          : 'Producto',
      cantidad: _numero(data['cantidad']),
      costoUnitario: _numero(data['costo_unitario']),
    );
  }

  double get subtotal => cantidad * costoUnitario;

  Map<String, dynamic> toRpcMap() => {
    'variante_id': varianteId,
    'cantidad': cantidad,
    'costo_unitario': costoUnitario,
  };

  static double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.parse(valor.toString());
  }
}
