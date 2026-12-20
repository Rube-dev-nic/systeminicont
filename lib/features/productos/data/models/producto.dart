class Producto {
  final String id;
  final String? varianteId;
  final String nombre;
  final String? descripcion;
  final String? imagenUrl;
  final String? categoriaId;
  final String? proveedorId;
  final String? codigoBarras;
  final String? codigoBarrasId;
  final String? sku;
  final String? talla;
  final String? color;
  final String? bodegaId;
  final double precioCompra;
  final double precioVenta;
  final double stock;
  final double stockEnBodega;
  final double stockMinimo;
  final bool activo;
  final bool manejaLotes;
  final bool manejaSeries;
  final DateTime? creadoEn;

  const Producto({
    required this.id,
    required this.nombre,
    this.varianteId,
    this.descripcion,
    this.imagenUrl,
    this.categoriaId,
    this.proveedorId,
    this.codigoBarras,
    this.codigoBarrasId,
    this.sku,
    this.talla,
    this.color,
    this.bodegaId,
    this.precioCompra = 0,
    this.precioVenta = 0,
    this.stock = 0,
    this.stockEnBodega = 0,
    this.stockMinimo = 0,
    this.activo = true,
    this.manejaLotes = false,
    this.manejaSeries = false,
    this.creadoEn,
  });

  factory Producto.fromMap(Map<String, dynamic> data) {
    return Producto(
      id: data['id']?.toString() ?? '',
      varianteId: data['variante_id']?.toString(),
      nombre: data['nombre']?.toString() ?? '',
      descripcion: data['descripcion']?.toString(),
      imagenUrl: data['imagen_url']?.toString(),
      categoriaId: data['categoria_id']?.toString(),
      proveedorId: data['proveedor_id']?.toString(),
      codigoBarras: data['codigo']?.toString(),
      codigoBarrasId: data['codigo_id']?.toString(),
      sku: data['sku']?.toString(),
      talla: data['talla']?.toString(),
      color: data['color']?.toString(),
      bodegaId: data['bodega_id']?.toString(),
      precioCompra: _double(data['costo']),
      precioVenta: _double(data['precio']),
      stock: _double(data['stock_total']),
      stockEnBodega: _double(data['stock_bodega']),
      stockMinimo: _double(data['stock_minimo']),
      activo: data['activo'] as bool? ?? true,
      manejaLotes: data['maneja_lotes'] as bool? ?? false,
      manejaSeries: data['maneja_series'] as bool? ?? false,
      creadoEn: data['creado_en'] is String
          ? DateTime.tryParse(data['creado_en'] as String)
          : null,
    );
  }

  static double _double(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  Map<String, dynamic> toProductoMap() => {
    'nombre': nombre,
    'descripcion': descripcion,
    'imagen_url': imagenUrl,
    'categoria_id': categoriaId,
    'maneja_lotes': manejaLotes,
    'maneja_series': manejaSeries,
    'activo': activo,
  };

  Map<String, dynamic> toVarianteMap() => {
    'sku': sku,
    'talla': talla,
    'color': color,
    'costo': precioCompra,
    'precio': precioVenta,
    'stock_minimo': stockMinimo,
    'activo': activo,
  };

  bool get estaAgotado => stock <= 0;
  bool get pocasDisponibles => stock > 0 && stock <= 5;
  String get estadoExistencias {
    if (estaAgotado) return 'Existencias agotadas';
    if (pocasDisponibles) return 'Quedan pocas disponibles';
    return 'Todo bien';
  }

  bool get stockBajo => stock <= stockMinimo && stockMinimo > 0;

  Producto copyWith({
    String? id,
    String? varianteId,
    String? nombre,
    String? descripcion,
    String? imagenUrl,
    String? categoriaId,
    String? proveedorId,
    String? codigoBarras,
    String? codigoBarrasId,
    String? sku,
    String? talla,
    String? color,
    String? bodegaId,
    double? precioCompra,
    double? precioVenta,
    double? stock,
    double? stockEnBodega,
    double? stockMinimo,
    bool? activo,
    bool? manejaLotes,
    bool? manejaSeries,
    DateTime? creadoEn,
  }) {
    return Producto(
      id: id ?? this.id,
      varianteId: varianteId ?? this.varianteId,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      imagenUrl: imagenUrl ?? this.imagenUrl,
      categoriaId: categoriaId ?? this.categoriaId,
      proveedorId: proveedorId ?? this.proveedorId,
      codigoBarras: codigoBarras ?? this.codigoBarras,
      codigoBarrasId: codigoBarrasId ?? this.codigoBarrasId,
      sku: sku ?? this.sku,
      talla: talla ?? this.talla,
      color: color ?? this.color,
      bodegaId: bodegaId ?? this.bodegaId,
      precioCompra: precioCompra ?? this.precioCompra,
      precioVenta: precioVenta ?? this.precioVenta,
      stock: stock ?? this.stock,
      stockEnBodega: stockEnBodega ?? this.stockEnBodega,
      stockMinimo: stockMinimo ?? this.stockMinimo,
      activo: activo ?? this.activo,
      manejaLotes: manejaLotes ?? this.manejaLotes,
      manejaSeries: manejaSeries ?? this.manejaSeries,
      creadoEn: creadoEn ?? this.creadoEn,
    );
  }

  @override
  String toString() => nombre;
}
