import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/features/productos/data/models/variante.dart';
import 'package:system_inicont/features/productos/presentacion/providers/precios_provider.dart';

class VariantesProductoSection extends ConsumerStatefulWidget {
  final String productoId;

  const VariantesProductoSection({super.key, required this.productoId});

  @override
  ConsumerState<VariantesProductoSection> createState() =>
      _VariantesProductoSectionState();
}

class _VariantesProductoSectionState
    extends ConsumerState<VariantesProductoSection> {
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref
          .read(preciosProvider.notifier)
          .cargarVariantes(widget.productoId);
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _crearVariante() async {
    await context.push(
      '/productos/${Uri.encodeComponent(widget.productoId)}/variantes/nueva',
    );
    if (mounted) await _cargar();
  }

  Future<void> _editarVariante(Variante variante) async {
    await context.push(
      '/productos/${Uri.encodeComponent(widget.productoId)}/variantes/'
      '${Uri.encodeComponent(variante.id)}/editar',
      extra: variante,
    );
    if (mounted) await _cargar();
  }

  Future<void> _codigosBarras(Variante variante) async {
    await context.push(
      '/productos/variantes/${Uri.encodeComponent(variante.id)}/codigos-barras',
    );
    if (mounted) await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final variantes = ref.watch(
      preciosProvider.select(
        (state) =>
            state['variantes_producto_${widget.productoId}']
                as List<Variante>? ??
            const <Variante>[],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Variantes y SKU',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: _cargando ? null : _crearVariante,
                  tooltip: 'Agregar variante',
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            if (_cargando)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Column(
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton.icon(
                    onPressed: _cargar,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              )
            else if (variantes.isEmpty)
              const Text(
                'Este producto todavía no tiene variantes activas.',
                style: TextStyle(color: AppColors.textoSecundario),
              )
            else
              ...variantes.map(
                (variante) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.sell_outlined),
                  title: Text(variante.sku),
                  subtitle: Text(
                    [
                      if (variante.talla?.isNotEmpty == true)
                        'Talla ${variante.talla}',
                      if (variante.color?.isNotEmpty == true)
                        'Color ${variante.color}',
                      'Precio: ${variante.precio.toStringAsFixed(2)}',
                    ].join(' • '),
                  ),
                  trailing: Wrap(
                    spacing: 0,
                    children: [
                      IconButton(
                        tooltip: 'Códigos de barras',
                        onPressed: () => _codigosBarras(variante),
                        icon: const Icon(Icons.qr_code_2_outlined),
                      ),
                      IconButton(
                        tooltip: 'Editar variante',
                        onPressed: () => _editarVariante(variante),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
