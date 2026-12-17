import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/storage/storage_service.dart';

class ProductoImagen extends ConsumerStatefulWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;

  const ProductoImagen({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  ConsumerState<ProductoImagen> createState() => _ProductoImagenState();
}

class _ProductoImagenState extends ConsumerState<ProductoImagen> {
  String? _urlFirmada;
  String? _error;
  bool _intentandoUrlFirmada = false;

  @override
  void didUpdateWidget(covariant ProductoImagen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _urlFirmada = null;
      _error = null;
      _intentandoUrlFirmada = false;
    }
  }

  Future<void> _cargarUrlFirmada() async {
    final path = ref.read(storageServiceProvider).pathFromPublicUrl(widget.url);
    if (path == null) {
      if (mounted) {
        setState(() => _error = 'No se pudo obtener la ruta de la imagen');
      }
      return;
    }

    try {
      final url = await ref
          .read(storageServiceProvider)
          .getDownloadUrl(path: path);
      if (mounted) setState(() => _urlFirmada = url);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  void _intentarUrlFirmada() {
    if (_intentandoUrlFirmada || widget.url == null) return;
    _intentandoUrlFirmada = true;
    Future<void>.microtask(_cargarUrlFirmada);
  }

  @override
  Widget build(BuildContext context) {
    final url = _urlFirmada ?? widget.url;
    if (url == null || url.isEmpty) return _placeholder();

    return Image.network(
      url,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      errorBuilder: (context, error, stackTrace) {
        if (_urlFirmada == null) _intentarUrlFirmada();
        return _placeholder();
      },
    );
  }

  Widget _placeholder() {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Tooltip(
        message: _error ?? 'No se pudo cargar la imagen del producto',
        child: const Center(child: Icon(Icons.image_not_supported_outlined)),
      ),
    );
  }
}
