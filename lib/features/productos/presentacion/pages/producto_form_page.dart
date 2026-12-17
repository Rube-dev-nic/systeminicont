import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/storage/storage_service.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/utils/validadores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/categoria.dart';
import 'package:system_inicont/features/productos/data/models/bodega.dart';
import 'package:system_inicont/features/productos/data/models/producto.dart';
import 'package:system_inicont/features/productos/data/models/proveedor.dart';
import 'package:system_inicont/features/productos/data/productos_repository.dart';
import 'package:system_inicont/features/productos/presentacion/providers/categorias_provider.dart';
import 'package:system_inicont/features/productos/presentacion/providers/productos_provider.dart';
import 'package:system_inicont/features/productos/presentacion/providers/proveedores_provider.dart';
import 'package:system_inicont/features/productos/presentacion/widgets/producto_imagen.dart';

class ProductoFormPage extends ConsumerStatefulWidget {
  final Producto? producto;
  final String? productoId;

  const ProductoFormPage({super.key, this.producto, this.productoId});

  @override
  ConsumerState<ProductoFormPage> createState() => _ProductoFormPageState();
}

class _ProductoFormPageState extends ConsumerState<ProductoFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _descripcion = TextEditingController();
  Uint8List? _imagenBytes;
  String? _imagenExtension;
  String? _imagenContentType;
  bool _quitarImagen = false;
  final _codigoBarras = TextEditingController();
  final _codigoBarrasFocus = FocusNode();
  final _sku = TextEditingController();
  final _talla = TextEditingController();
  final _color = TextEditingController();
  final _precioCompra = TextEditingController();
  final _precioVenta = TextEditingController();
  final _stock = TextEditingController();
  final _stockMinimo = TextEditingController();

  String? _categoriaId;
  String? _proveedorId;
  String? _bodegaId;
  bool _cargando = false;
  bool _preparando = true;
  String? _error;
  Producto? _productoActual;
  List<Categoria> _categorias = [];
  List<Proveedor> _proveedores = [];
  List<Bodega> _bodegas = [];

  @override
  void initState() {
    super.initState();
    _prepararFormulario();
  }

  Future<void> _prepararFormulario() async {
    try {
      final bodegasFuture = ref
          .read(productosRepositoryProvider)
          .listarBodegas();
      final categoriasFuture = ref.read(categoriasProvider.notifier).cargar();
      final proveedoresFuture = ref.read(proveedoresProvider.notifier).cargar();
      await Future.wait<void>([
        categoriasFuture,
        proveedoresFuture,
        bodegasFuture.then<void>((_) {}),
      ]);
      final bodegas = await bodegasFuture;

      var producto = widget.producto;
      final productoId = widget.productoId;
      if (producto == null && productoId != null) {
        producto = await ref
            .read(productosRepositoryProvider)
            .obtenerProducto(productoId);
        if (producto == null) {
          throw StateError('No se encontró el producto solicitado');
        }
      }

      if (!mounted) return;
      setState(() {
        _categorias = ref.read(categoriasProvider);
        _proveedores = ref.read(proveedoresProvider);
        _bodegas = bodegas;
        _productoActual = producto;
        if (producto != null) {
          _llenarFormulario(producto);
        } else if (_bodegas.isNotEmpty) {
          _bodegaId = _bodegas.first.id;
        }
        if (!_categorias.any((categoria) => categoria.id == _categoriaId)) {
          _categoriaId = null;
        }
        if (!_proveedores.any((proveedor) => proveedor.id == _proveedorId)) {
          _proveedorId = null;
        }
        if (!_bodegas.any((bodega) => bodega.id == _bodegaId)) {
          _bodegaId = _bodegas.isEmpty ? null : _bodegas.first.id;
        }
        _preparando = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = mensajeDeError(e);
          _preparando = false;
        });
      }
    }
  }

  void _llenarFormulario(Producto producto) {
    _nombre.text = producto.nombre;
    _descripcion.text = producto.descripcion ?? '';
    _quitarImagen = false;
    _codigoBarras.text = producto.codigoBarras ?? '';
    _sku.text = producto.sku ?? '';
    _talla.text = producto.talla ?? '';
    _color.text = producto.color ?? '';
    _precioCompra.text = producto.precioCompra.toString();
    _precioVenta.text = producto.precioVenta.toString();
    _stock.text = producto.stockEnBodega.toString();
    _stockMinimo.text = producto.stockMinimo.toString();
    _categoriaId = producto.categoriaId;
    _proveedorId = producto.proveedorId;
    _bodegaId = producto.bodegaId;
  }

  Future<void> _cambiarBodega(String? bodegaId) async {
    setState(() => _bodegaId = bodegaId);
    final varianteId = _productoActual?.varianteId;
    if (bodegaId == null || varianteId == null) return;
    try {
      final cantidad = await ref
          .read(productosRepositoryProvider)
          .obtenerStockEnBodega(varianteId: varianteId, bodegaId: bodegaId);
      if (mounted && _bodegaId == bodegaId) {
        _stock.text = cantidad.toString();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }

  Future<void> _escanearCodigoBarras() async {
    final codigo = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Escanear código de barras'),
        content: SizedBox(
          width: 420,
          height: 360,
          child: MobileScanner(
            onDetect: (capture) {
              for (final barcode in capture.barcodes) {
                final value = barcode.rawValue?.trim();
                if (value != null && value.isNotEmpty) {
                  Navigator.of(dialogContext).pop(value);
                  return;
                }
              }
            },
            errorBuilder: (context, error) => const Center(
              child: Text(
                'No se pudo acceder a la cámara. Revisa los permisos o '
                'escribe el código manualmente.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );

    if (codigo != null && mounted) {
      _codigoBarras.value = TextEditingValue(
        text: codigo,
        selection: TextSelection.collapsed(offset: codigo.length),
      );
      FocusScope.of(context).requestFocus(_codigoBarrasFocus);
    }
  }

  Future<void> _seleccionarImagen() async {
    try {
      final archivo = await FilePicker.pickFile(
        dialogTitle: 'Seleccionar imagen del producto',
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (archivo == null) return;

      final extension = archivo.extension?.toLowerCase();
      final contentType = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };
      if (extension == null || contentType == null) {
        throw StateError('Selecciona una imagen JPG, PNG o WEBP');
      }

      final bytes = await archivo.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw StateError('La imagen no puede superar los 5 MB');
      }

      if (mounted) {
        setState(() {
          _imagenBytes = bytes;
          _imagenExtension = extension == 'jpeg' ? 'jpg' : extension;
          _imagenContentType = contentType;
          _quitarImagen = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }

  void _quitarImagenSeleccionada() {
    setState(() {
      _imagenBytes = null;
      _imagenExtension = null;
      _imagenContentType = null;
      _quitarImagen = true;
    });
  }

  Future<void> _agregarCategoria() async {
    await context.push('/productos/categorias/nuevo');
    if (!mounted) return;
    setState(() {
      _categorias = ref.read(categoriasProvider);
    });
  }

  Future<void> _agregarProveedor() async {
    await context.push('/productos/proveedores/nuevo');
    if (!mounted) return;
    setState(() {
      _proveedores = ref.read(proveedoresProvider);
    });
  }

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    _codigoBarras.dispose();
    _codigoBarrasFocus.dispose();
    _sku.dispose();
    _talla.dispose();
    _color.dispose();
    _precioCompra.dispose();
    _precioVenta.dispose();
    _stock.dispose();
    _stockMinimo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    final storage = ref.read(storageServiceProvider);
    var imagenSubidaPath = '';
    try {
      var imagenUrl = _quitarImagen ? null : _productoActual?.imagenUrl;
      if (_imagenBytes != null &&
          _imagenExtension != null &&
          _imagenContentType != null) {
        imagenSubidaPath = await storage.uploadProductImage(
          bytes: _imagenBytes!,
          extension: _imagenExtension!,
          contentType: _imagenContentType!,
        );
        imagenUrl = storage.getPublicUrl(path: imagenSubidaPath);
      }

      final producto = Producto(
        id: _productoActual?.id ?? '',
        nombre: _nombre.text.trim(),
        descripcion: _descripcion.text.trim(),
        imagenUrl: imagenUrl,
        categoriaId: _categoriaId,
        proveedorId: _proveedorId,
        codigoBarras: _codigoBarras.text.trim(),
        codigoBarrasId: _productoActual?.codigoBarrasId,
        varianteId: _productoActual?.varianteId,
        sku: _sku.text.trim().isEmpty ? null : _sku.text.trim(),
        talla: _talla.text.trim().isEmpty ? null : _talla.text.trim(),
        color: _color.text.trim().isEmpty ? null : _color.text.trim(),
        bodegaId: _bodegaId,
        precioCompra: double.tryParse(_precioCompra.text) ?? 0,
        precioVenta: double.tryParse(_precioVenta.text) ?? 0,
        stockEnBodega: double.tryParse(_stock.text) ?? 0,
        stockMinimo: double.tryParse(_stockMinimo.text) ?? 0,
        activo: _productoActual?.activo ?? true,
        manejaLotes: _productoActual?.manejaLotes ?? false,
        manejaSeries: _productoActual?.manejaSeries ?? false,
      );

      final notifier = ref.read(productosProvider.notifier);
      if (_productoActual == null) {
        await notifier.crear(producto);
      } else {
        await notifier.actualizar(producto);
      }

      final imagenAnterior = _productoActual?.imagenUrl;
      if (imagenAnterior != null && imagenAnterior != imagenUrl) {
        final rutaAnterior = storage.pathFromPublicUrl(imagenAnterior);
        if (rutaAnterior != null) {
          try {
            await storage.deleteFile(path: rutaAnterior);
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'El producto se guardó, pero no se pudo eliminar la '
                    'imagen anterior: ${mensajeDeError(e)}',
                  ),
                ),
              );
            }
          }
        }
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
        });
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _productoActual == null ? 'Nuevo producto' : 'Editar producto',
          ),
          leading: const BackButton(),
        ),
        body: _preparando
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nombre,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del producto',
                        ),
                        validator: Validadores.requerido,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descripcion,
                        decoration: const InputDecoration(
                          labelText: 'Descripción (opcional)',
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      _campoImagen(),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _codigoBarras,
                        focusNode: _codigoBarrasFocus,
                        keyboardType: TextInputType.text,
                        decoration: InputDecoration(
                          labelText: 'Código de barras (opcional)',
                          helperText:
                              'Escribe el código, usa un lector conectado o '
                              'escanéalo con la cámara.',
                          suffixIcon: IconButton(
                            tooltip: 'Escanear con cámara',
                            icon: const Icon(Icons.qr_code_scanner),
                            onPressed: _escanearCodigoBarras,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _sku,
                        decoration: const InputDecoration(labelText: 'SKU'),
                        validator: Validadores.requerido,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _talla,
                              decoration: const InputDecoration(
                                labelText: 'Talla (opcional)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _color,
                              decoration: const InputDecoration(
                                labelText: 'Color (opcional)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Dropdown Categoría
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: 'Categoría (opcional)',
                              ),
                              initialValue: _categoriaId,
                              items: _categorias.map((c) {
                                return DropdownMenuItem(
                                  value: c.id,
                                  child: Text(c.nombre),
                                );
                              }).toList(),
                              onChanged: _categorias.isEmpty
                                  ? null
                                  : (v) => setState(() => _categoriaId = v),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Agregar categoría',
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: _agregarCategoria,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Dropdown Proveedor
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: 'Proveedor (opcional)',
                              ),
                              initialValue: _proveedorId ?? '',
                              items: [
                                const DropdownMenuItem<String>(
                                  value: '',
                                  child: Text('Sin proveedor'),
                                ),
                                ..._proveedores.map((p) {
                                  return DropdownMenuItem(
                                    value: p.id,
                                    child: Text(p.nombre),
                                  );
                                }),
                              ],
                              onChanged: (v) => setState(
                                () => _proveedorId = v == '' ? null : v,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Agregar proveedor',
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: _agregarProveedor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_bodegas.isNotEmpty)
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Bodega',
                          ),
                          initialValue: _bodegaId,
                          items: _bodegas
                              .map(
                                (bodega) => DropdownMenuItem<String>(
                                  value: bodega.id,
                                  child: Text(bodega.nombre),
                                ),
                              )
                              .toList(),
                          onChanged: _cambiarBodega,
                        )
                      else
                        const Text(
                          'No hay bodegas configuradas. El producto puede '
                          'guardarse, pero el stock inicial debe ser 0.',
                        ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _precioCompra,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Precio de compra',
                              ),
                              validator: (v) => double.tryParse(v ?? '') == null
                                  ? 'Ingresa un número'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _precioVenta,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Precio de venta',
                              ),
                              validator: (v) => double.tryParse(v ?? '') == null
                                  ? 'Ingresa un número'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _stock,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Stock inicial',
                              ),
                              validator: (v) => double.tryParse(v ?? '') == null
                                  ? 'Ingresa un número'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _stockMinimo,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Stock mínimo',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _cargando ? null : _guardar,
                        child: _cargando
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Guardar producto'),
                      ),
                      const SizedBox(height: 8),
                      if (_productoActual != null)
                        TextButton(
                          onPressed: _cargando ? null : () => context.pop(),
                          child: const Text('Cancelar'),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _campoImagen() {
    final imagenUrl = _quitarImagen ? null : _productoActual?.imagenUrl;
    final tieneImagen = _imagenBytes != null || imagenUrl != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Imagen del producto',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 190,
            color: AppColors.textoSecundario.withValues(alpha: 0.08),
            alignment: Alignment.center,
            child: _imagenBytes != null
                ? Image.memory(
                    _imagenBytes!,
                    width: double.infinity,
                    height: 190,
                    fit: BoxFit.contain,
                  )
                : imagenUrl != null
                ? ProductoImagen(
                    url: imagenUrl,
                    width: double.infinity,
                    height: 190,
                    fit: BoxFit.contain,
                  )
                : const Icon(Icons.image_outlined, size: 48),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _cargando ? null : _seleccionarImagen,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(tieneImagen ? 'Cambiar imagen' : 'Elegir imagen'),
            ),
            if (tieneImagen)
              TextButton.icon(
                onPressed: _cargando ? null : _quitarImagenSeleccionada,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Quitar imagen'),
              ),
          ],
        ),
        const Text('JPG, PNG o WEBP; máximo 5 MB.'),
      ],
    );
  }
}
