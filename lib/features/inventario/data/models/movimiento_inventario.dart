class MovimientoInventario {
  final String id;
  final String varianteId;
  final String sku;
  final String productoNombre;
  final String bodegaNombre;
  final String tipo;
  final double cantidad;
  final double? saldoResultante;
  final double? costoUnitario;
  final String? referenciaTipo;
  final DateTime fecha;

  const MovimientoInventario({
    required this.id,
    required this.varianteId,
    required this.sku,
    required this.productoNombre,
    required this.bodegaNombre,
    required this.tipo,
    required this.cantidad,
    required this.saldoResultante,
    required this.costoUnitario,
    required this.referenciaTipo,
    required this.fecha,
  });

  factory MovimientoInventario.fromMap(Map<String, dynamic> data) {
    final variante = data['variantes'];
    final producto = variante is Map ? variante['productos'] : null;
    final bodega = data['bodegas'];
    return MovimientoInventario(
      id: data['id'].toString(),
      varianteId: data['variante_id'].toString(),
      sku: variante is Map ? variante['sku']?.toString() ?? '' : '',
      productoNombre: producto is Map
          ? producto['nombre']?.toString() ?? 'Producto'
          : 'Producto',
      bodegaNombre: bodega is Map
          ? bodega['nombre']?.toString() ?? 'Bodega'
          : 'Bodega',
      tipo: data['tipo']?.toString() ?? '',
      cantidad: _numero(data['cantidad']),
      saldoResultante: _numeroOpcional(data['saldo_resultante']),
      costoUnitario: _numeroOpcional(data['costo_unitario']),
      referenciaTipo: data['referencia_tipo']?.toString(),
      fecha: DateTime.parse(data['fecha'].toString()),
    );
  }

  static double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.parse(valor.toString());
  }

  static double? _numeroOpcional(dynamic valor) {
    if (valor == null) return null;
    if (valor is num) return valor.toDouble();
    return double.tryParse(valor.toString());
  }
}
