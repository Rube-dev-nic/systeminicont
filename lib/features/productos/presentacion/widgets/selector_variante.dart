import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/features/productos/data/models/variante.dart';
import 'package:system_inicont/features/productos/presentacion/providers/precios_provider.dart';

class SelectorVariante extends ConsumerStatefulWidget {
  final String productoId;
  final String? varianteIdSeleccionada;
  final ValueChanged<String?> onVarianteSeleccionada;

  const SelectorVariante({
    super.key,
    required this.productoId,
    this.varianteIdSeleccionada,
    required this.onVarianteSeleccionada,
  });

  @override
  ConsumerState<SelectorVariante> createState() => _SelectorVarianteState();
}

class _SelectorVarianteState extends ConsumerState<SelectorVariante> {
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(covariant SelectorVariante oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productoId != widget.productoId) _cargar();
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
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Column(
        children: [
          Text(_error!, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: _cargar,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      );
    }

    final varianteSeleccionada =
        variantes.any(
          (variante) => variante.id == widget.varianteIdSeleccionada,
        )
        ? widget.varianteIdSeleccionada
        : '';
    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(labelText: 'Seleccionar variante'),
      initialValue: varianteSeleccionada,
      items: [
        const DropdownMenuItem<String>(
          value: '',
          child: Text('Seleccionar variante...'),
        ),
        ...variantes.map(
          (variante) => DropdownMenuItem<String>(
            value: variante.id,
            child: Text(
              '${variante.sku} ${variante.nombreCompleto.isNotEmpty ? '(${variante.nombreCompleto})' : ''}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      validator: (value) =>
          value == null || value.isEmpty ? 'Selecciona una variante' : null,
      onChanged: widget.onVarianteSeleccionada,
    );
  }
}
