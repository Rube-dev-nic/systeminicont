class Variante {
  final String id;
  final String productoId;
  final String sku;
  final String? talla;
  final String? color;
  final double costo;
  final double precio;
  final double stockMinimo;
  final bool activo;

  Variante({
    required this.id,
    required this.productoId,
    required this.sku,
    this.talla,
    this.color,
    this.costo = 0,
    this.precio = 0,
    this.stockMinimo = 0,
    this.activo = true,
  });

  factory Variante.fromMap(Map<String, dynamic> data) {
    return Variante(
      id: data['id']?.toString() ?? '',
      productoId: data['producto_id']?.toString() ?? '',
      sku: data['sku']?.toString() ?? '',
      talla: data['talla']?.toString(),
      color: data['color']?.toString(),
      costo: (data['costo'] ?? 0) is num
          ? (data['costo'] as num).toDouble()
          : double.tryParse(data['costo']?.toString() ?? '0') ?? 0,
      precio: (data['precio'] ?? 0) is num
          ? (data['precio'] as num).toDouble()
          : double.tryParse(data['precio']?.toString() ?? '0') ?? 0,
      stockMinimo: (data['stock_minimo'] ?? 0) is num
          ? (data['stock_minimo'] as num).toDouble()
          : double.tryParse(data['stock_minimo']?.toString() ?? '0') ?? 0,
      activo: data['activo'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'producto_id': productoId,
      'sku': sku,
      'talla': talla,
      'color': color,
      'costo': costo,
      'precio': precio,
      'stock_minimo': stockMinimo,
      'activo': activo,
    };
  }

  String get nombreCompleto {
    final partes = <String>[];
    if (talla != null && talla!.isNotEmpty) partes.add(talla!);
    if (color != null && color!.isNotEmpty) partes.add(color!);
    return partes.isEmpty ? 'Variante' : partes.join(' - ');
  }

  @override
  String toString() => sku;
}
