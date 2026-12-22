import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/precios_repository.dart';
import 'package:system_inicont/features/productos/presentacion/widgets/editor_codigos_barras.dart';

class CodigosBarrasPage extends ConsumerStatefulWidget {
  final String varianteId;

  const CodigosBarrasPage({super.key, required this.varianteId});

  @override
  ConsumerState<CodigosBarrasPage> createState() => _CodigosBarrasPageState();
}

class _CodigosBarrasPageState extends ConsumerState<CodigosBarrasPage> {
  bool _cargando = true;
  String? _sku;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarVariante();
  }

  Future<void> _cargarVariante() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final variante = await ref
          .read(preciosRepositoryProvider)
          .obtenerVariante(widget.varianteId);
      if (variante == null) {
        throw StateError('No se encontró la variante en tu organización');
      }
      if (mounted) setState(() => _sku = variante.sku);
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: Text(_sku == null ? 'Códigos de barras' : 'Códigos • $_sku'),
          leading: const BackButton(),
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _cargarVariante,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text('Asigna uno o más códigos de barras al SKU ${_sku!}.'),
                  const SizedBox(height: 20),
                  EditorCodigosBarras(varianteId: widget.varianteId),
                ],
              ),
      ),
    );
  }
}
