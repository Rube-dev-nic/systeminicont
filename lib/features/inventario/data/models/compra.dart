class Compra {
  final String id;
  final String? proveedorId;
  final String proveedorNombre;
  final String bodegaId;
  final String bodegaNombre;
  final double total;
  final DateTime fecha;

  const Compra({
    required this.id,
    required this.proveedorId,
    required this.proveedorNombre,
    required this.bodegaId,
    required this.bodegaNombre,
    required this.total,
    required this.fecha,
  });

  factory Compra.fromMap(Map<String, dynamic> data) {
    final proveedor = data['proveedores'];
    final bodega = data['bodegas'];
    return Compra(
      id: data['id'].toString(),
      proveedorId: data['proveedor_id']?.toString(),
      proveedorNombre: proveedor is Map
          ? proveedor['nombre']?.toString() ?? 'Sin proveedor'
          : 'Sin proveedor',
      bodegaId: data['bodega_id'].toString(),
      bodegaNombre: bodega is Map
          ? bodega['nombre']?.toString() ?? 'Bodega'
          : 'Bodega',
      total: _numero(data['total']),
      fecha: DateTime.parse(data['fecha'].toString()),
    );
  }

  static double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.parse(valor.toString());
  }
}
