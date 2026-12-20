class Compra {
  final String id;
  final String? proveedorId;
  final String proveedorNombre;
  final String bodegaId;
  final String bodegaNombre;
  final String? usuarioId;
  final String usuarioNombre;
  final String? metodoPago;
  final double total;
  final DateTime fecha;

  const Compra({
    required this.id,
    required this.proveedorId,
    required this.proveedorNombre,
    required this.bodegaId,
    required this.bodegaNombre,
    required this.usuarioId,
    required this.usuarioNombre,
    required this.metodoPago,
    required this.total,
    required this.fecha,
  });

  factory Compra.fromMap(Map<String, dynamic> data, {String? usuarioNombre}) {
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
      usuarioId: data['usuario_id']?.toString(),
      usuarioNombre: usuarioNombre ?? 'No registrado',
      metodoPago: data['metodo_pago']?.toString(),
      total: _numero(data['total']),
      fecha: DateTime.parse(data['fecha'].toString()),
    );
  }

  String get metodoPagoNombre => switch (metodoPago) {
    'efectivo' => 'Efectivo',
    'transferencia' => 'Transferencia',
    _ => 'No registrado',
  };

  String get folio => 'COMP-${id.substring(0, 8).toUpperCase()}';

  static double _numero(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.parse(valor.toString());
  }
}
