import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_inicont/core/supabase/supabase_client.dart';
import 'package:system_inicont/features/productos/data/models/bodega.dart';
import 'package:system_inicont/features/productos/data/models/producto.dart';

class ProductosRepository {
  final SupabaseClient _db;
  ProductosRepository(this._db);

  Future<String> _organizacionId() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw StateError('Usuario no autenticado');

    final perfil = await _db
        .from('perfiles')
        .select('organizacion_id')
        .eq('id', userId)
        .maybeSingle();
    final organizacionId = perfil?['organizacion_id']?.toString();
    if (organizacionId == null || organizacionId.isEmpty) {
      throw StateError('No se encontró la organización del usuario');
    }
    return organizacionId;
  }

  Future<List<Bodega>> listarBodegas() async {
    final organizacionId = await _organizacionId();
    final response = await _db
        .from('bodegas')
        .select('id, nombre')
        .eq('organizacion_id', organizacionId)
        .order('nombre');
    final List<dynamic> data = response;
    return data.map((e) => Bodega.fromMap(e)).toList();
  }

  Future<double> obtenerStockEnBodega({
    required String varianteId,
    required String bodegaId,
  }) async {
    final organizacionId = await _organizacionId();
    final response = await _db
        .from('stock')
        .select('cantidad')
        .eq('organizacion_id', organizacionId)
        .eq('variante_id', varianteId)
        .eq('bodega_id', bodegaId)
        .maybeSingle();
    return _number(response?['cantidad']);
  }

  Future<List<Producto>> listarProductos({
    String? categoriaId,
    bool soloActivos = true,
  }) async {
    final organizacionId = await _organizacionId();
    var query = _db
        .from('productos')
        .select(
          'id, categoria_id, nombre, descripcion, imagen_url, maneja_lotes, maneja_series, activo, creado_en',
        )
        .eq('organizacion_id', organizacionId);
    if (categoriaId != null && categoriaId.isNotEmpty) {
      query = query.eq('categoria_id', categoriaId);
    }
    if (soloActivos) query = query.eq('activo', true);

    final List<dynamic> productRows = await query.order('nombre');
    if (productRows.isEmpty) return [];

    final products = productRows
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    final productIds = products.map((row) => row['id'].toString()).toList();
    var variantQuery = _db
        .from('variantes')
        .select(
          'id, producto_id, sku, talla, color, costo, precio, stock_minimo, activo',
        )
        .eq('organizacion_id', organizacionId)
        .inFilter('producto_id', productIds);
    if (soloActivos) variantQuery = variantQuery.eq('activo', true);
    final List<dynamic> variantRows = await variantQuery.order('sku');

    final variantsByProduct = <String, Map<String, dynamic>>{};
    final productByVariant = <String, String>{};
    final variantIds = <String>[];
    for (final rawVariant in variantRows) {
      final variant = Map<String, dynamic>.from(rawVariant as Map);
      final productId = variant['producto_id'].toString();
      variantsByProduct.putIfAbsent(productId, () => variant);
      final variantId = variant['id'].toString();
      productByVariant[variantId] = productId;
      variantIds.add(variantId);
    }

    final barcodesByVariant = <String, Map<String, dynamic>>{};
    final suppliersByVariant = <String, String>{};
    final stockTotals = <String, double>{};
    final stockByVariant = <String, Map<String, dynamic>>{};

    if (variantIds.isNotEmpty) {
      final barcodeRows = await _db
          .from('codigos_barras')
          .select('id, variante_id, codigo')
          .eq('organizacion_id', organizacionId)
          .inFilter('variante_id', variantIds);
      for (final raw in barcodeRows as List<dynamic>) {
        final row = Map<String, dynamic>.from(raw as Map);
        barcodesByVariant.putIfAbsent(row['variante_id'].toString(), () => row);
      }

      final supplierRows = await _db
          .from('producto_proveedor')
          .select('variante_id, proveedor_id')
          .eq('organizacion_id', organizacionId)
          .inFilter('variante_id', variantIds);
      for (final raw in supplierRows as List<dynamic>) {
        final row = Map<String, dynamic>.from(raw as Map);
        suppliersByVariant.putIfAbsent(
          row['variante_id'].toString(),
          () => row['proveedor_id'].toString(),
        );
      }

      final stockRows = await _db
          .from('stock')
          .select('variante_id, bodega_id, cantidad')
          .eq('organizacion_id', organizacionId)
          .inFilter('variante_id', variantIds)
          .order('bodega_id');
      for (final raw in stockRows as List<dynamic>) {
        final row = Map<String, dynamic>.from(raw as Map);
        final variantId = row['variante_id'].toString();
        final cantidad = _number(row['cantidad']);
        stockTotals.update(
          variantId,
          (total) => total + cantidad,
          ifAbsent: () => cantidad,
        );
        stockByVariant.putIfAbsent(variantId, () => row);
      }
    }

    final stockTotalsByProduct = <String, double>{};
    for (final entry in stockTotals.entries) {
      final productId = productByVariant[entry.key];
      if (productId == null) continue;
      stockTotalsByProduct.update(
        productId,
        (total) => total + entry.value,
        ifAbsent: () => entry.value,
      );
    }

    return products.map((product) {
      final productId = product['id'].toString();
      final variant = variantsByProduct[productId];
      final variantId = variant?['id']?.toString();
      final barcode = variantId == null ? null : barcodesByVariant[variantId];
      final stockRow = variantId == null ? null : stockByVariant[variantId];
      return Producto.fromMap({
        ...product,
        'variante_id': variantId,
        'sku': variant?['sku'],
        'talla': variant?['talla'],
        'color': variant?['color'],
        'costo': variant?['costo'],
        'precio': variant?['precio'],
        'stock_minimo': variant?['stock_minimo'],
        'proveedor_id': variantId == null
            ? null
            : suppliersByVariant[variantId],
        'codigo': barcode?['codigo'],
        'codigo_id': barcode?['id'],
        'stock_total': stockTotalsByProduct[productId] ?? 0,
        'stock_bodega': stockRow?['cantidad'],
        'bodega_id': stockRow?['bodega_id'],
      });
    }).toList();
  }

  Future<List<Producto>> listarStockBajo() async {
    final productos = await listarProductos();
    return productos.where((producto) => producto.stockBajo).toList();
  }

  Future<Producto?> obtenerProducto(String id) async {
    final productos = await listarProductos(soloActivos: false);
    for (final producto in productos) {
      if (producto.id == id) return producto;
    }
    return null;
  }

  Future<void> crearProducto(Producto producto) async {
    final organizacionId = await _organizacionId();
    _validarSku(producto);
    _validarStock(producto);
    if (producto.stockEnBodega > 0 &&
        (producto.manejaLotes || producto.manejaSeries)) {
      throw StateError(
        'Registra el stock inicial de productos con lotes o series '
        'desde su flujo de inventario correspondiente.',
      );
    }
    final productRow = await _db
        .from('productos')
        .insert({
          ...producto.toProductoMap(),
          'organizacion_id': organizacionId,
        })
        .select('id')
        .single();
    final productoId = productRow['id'].toString();

    final variantRow = await _db
        .from('variantes')
        .insert({
          ...producto.toVarianteMap(),
          'organizacion_id': organizacionId,
          'producto_id': productoId,
        })
        .select('id')
        .single();
    final varianteId = variantRow['id'].toString();

    await _guardarCodigoBarras(
      organizacionId: organizacionId,
      varianteId: varianteId,
      codigo: producto.codigoBarras,
    );
    await _guardarProveedor(
      organizacionId: organizacionId,
      varianteId: varianteId,
      proveedorId: producto.proveedorId,
      costo: producto.precioCompra,
    );
    await _registrarAjusteStock(
      organizacionId: organizacionId,
      varianteId: varianteId,
      producto: producto,
    );
  }

  Future<void> actualizarProducto(Producto producto) async {
    final organizacionId = await _organizacionId();
    _validarSku(producto);
    _validarStock(producto);
    final actual = await obtenerProducto(producto.id);
    if (actual == null) throw StateError('No se encontró el producto');
    await _db
        .from('productos')
        .update(producto.toProductoMap())
        .eq('id', producto.id)
        .eq('organizacion_id', organizacionId);

    var varianteId = producto.varianteId;
    if (varianteId == null) {
      final variantRow = await _db
          .from('variantes')
          .insert({
            ...producto.toVarianteMap(),
            'organizacion_id': organizacionId,
            'producto_id': producto.id,
          })
          .select('id')
          .single();
      varianteId = variantRow['id'].toString();
    } else {
      await _db
          .from('variantes')
          .update(producto.toVarianteMap())
          .eq('id', varianteId)
          .eq('organizacion_id', organizacionId);
    }

    await _actualizarCodigoBarras(
      organizacionId: organizacionId,
      varianteId: varianteId,
      codigoId: actual.codigoBarrasId,
      codigoAnterior: actual.codigoBarras,
      codigoNuevo: producto.codigoBarras,
    );
    await _actualizarProveedor(
      organizacionId: organizacionId,
      varianteId: varianteId,
      proveedorAnteriorId: actual.proveedorId,
      proveedorNuevoId: producto.proveedorId,
      costo: producto.precioCompra,
    );
    await _registrarAjusteStock(
      organizacionId: organizacionId,
      varianteId: varianteId,
      producto: producto,
    );
  }

  Future<void> _guardarCodigoBarras({
    required String organizacionId,
    required String varianteId,
    required String? codigo,
  }) async {
    final valor = codigo?.trim();
    if (valor == null || valor.isEmpty) return;
    await _db.from('codigos_barras').insert({
      'organizacion_id': organizacionId,
      'variante_id': varianteId,
      'codigo': valor,
    });
  }

  Future<void> _actualizarCodigoBarras({
    required String organizacionId,
    required String varianteId,
    required String? codigoId,
    required String? codigoAnterior,
    required String? codigoNuevo,
  }) async {
    final anterior = codigoAnterior?.trim() ?? '';
    final nuevo = codigoNuevo?.trim() ?? '';
    if (anterior == nuevo) return;
    if (codigoId != null) {
      await _db
          .from('codigos_barras')
          .delete()
          .eq('id', codigoId)
          .eq('organizacion_id', organizacionId);
    }
    await _guardarCodigoBarras(
      organizacionId: organizacionId,
      varianteId: varianteId,
      codigo: nuevo,
    );
  }

  Future<void> _guardarProveedor({
    required String organizacionId,
    required String varianteId,
    required String? proveedorId,
    required double costo,
  }) async {
    if (proveedorId == null || proveedorId.isEmpty) return;
    await _db.from('producto_proveedor').insert({
      'organizacion_id': organizacionId,
      'variante_id': varianteId,
      'proveedor_id': proveedorId,
      'costo_ultimo': costo,
    });
  }

  Future<void> _actualizarProveedor({
    required String organizacionId,
    required String varianteId,
    required String? proveedorAnteriorId,
    required String? proveedorNuevoId,
    required double costo,
  }) async {
    if (proveedorAnteriorId == proveedorNuevoId) {
      if (proveedorNuevoId != null) {
        final relacion = await _db
            .from('producto_proveedor')
            .select('proveedor_id')
            .eq('organizacion_id', organizacionId)
            .eq('variante_id', varianteId)
            .eq('proveedor_id', proveedorNuevoId)
            .maybeSingle();
        if (relacion == null) {
          await _guardarProveedor(
            organizacionId: organizacionId,
            varianteId: varianteId,
            proveedorId: proveedorNuevoId,
            costo: costo,
          );
        } else {
          await _db
              .from('producto_proveedor')
              .update({'costo_ultimo': costo})
              .eq('organizacion_id', organizacionId)
              .eq('variante_id', varianteId)
              .eq('proveedor_id', proveedorNuevoId);
        }
      }
      return;
    }
    if (proveedorAnteriorId != null) {
      await _db
          .from('producto_proveedor')
          .delete()
          .eq('organizacion_id', organizacionId)
          .eq('variante_id', varianteId)
          .eq('proveedor_id', proveedorAnteriorId);
    }
    await _guardarProveedor(
      organizacionId: organizacionId,
      varianteId: varianteId,
      proveedorId: proveedorNuevoId,
      costo: costo,
    );
  }

  Future<void> _registrarAjusteStock({
    required String organizacionId,
    required String varianteId,
    required Producto producto,
  }) async {
    final bodegaId = producto.bodegaId;
    final cantidadObjetivo = producto.stockEnBodega;
    if (bodegaId == null || bodegaId.isEmpty) {
      if (cantidadObjetivo > 0) {
        throw StateError('Selecciona una bodega para registrar el stock');
      }
      return;
    }

    final existente = await _db
        .from('stock')
        .select('cantidad')
        .eq('organizacion_id', organizacionId)
        .eq('variante_id', varianteId)
        .eq('bodega_id', bodegaId)
        .maybeSingle();
    final saldoActual = _number(existente?['cantidad']);
    final diferencia = cantidadObjetivo - saldoActual;
    if (diferencia == 0) return;
    if (producto.manejaLotes || producto.manejaSeries) {
      throw StateError(
        'Registra los cambios de stock de productos con lotes o series '
        'desde su flujo de inventario correspondiente.',
      );
    }

    final movimiento = <String, dynamic>{
      'organizacion_id': organizacionId,
      'variante_id': varianteId,
      'bodega_id': bodegaId,
      'tipo': 'ajuste',
      'cantidad': diferencia,
      'costo_unitario': producto.precioCompra,
      'fecha': DateTime.now().toUtc().toIso8601String(),
    };
    final usuarioId = _db.auth.currentUser?.id;
    if (usuarioId != null) movimiento['usuario_id'] = usuarioId;

    await _db.from('movimientos_inventario').insert(movimiento);
  }

  void _validarStock(Producto producto) {
    if (producto.stockEnBodega < 0) {
      throw StateError('El stock no puede ser negativo');
    }

    if (producto.stockEnBodega > 0 &&
        (producto.bodegaId == null || producto.bodegaId!.isEmpty)) {
      throw StateError('Selecciona una bodega para registrar el stock');
    }
  }

  void _validarSku(Producto producto) {
    if (producto.sku == null || producto.sku!.trim().isEmpty) {
      throw StateError('El SKU es obligatorio para la variante');
    }
  }

  Future<void> eliminarProducto(String id) async {
    final organizacionId = await _organizacionId();
    await _db
        .from('productos')
        .update({'activo': false})
        .eq('id', id)
        .eq('organizacion_id', organizacionId);
    await _db
        .from('variantes')
        .update({'activo': false})
        .eq('producto_id', id)
        .eq('organizacion_id', organizacionId);
  }

  Future<void> ajustarStock(String productoId, double nuevoStock) async {
    if (nuevoStock < 0) {
      throw StateError('El stock no puede ser negativo');
    }
    final producto = await obtenerProducto(productoId);
    if (producto == null || producto.varianteId == null) {
      throw StateError('No se encontró una variante del producto');
    }
    final productoActualizado = producto.copyWith(stockEnBodega: nuevoStock);
    await _registrarAjusteStock(
      organizacionId: await _organizacionId(),
      varianteId: producto.varianteId!,
      producto: productoActualizado,
    );
  }

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

final productosRepositoryProvider = Provider<ProductosRepository>((ref) {
  return ProductosRepository(ref.watch(supabaseProvider));
});
