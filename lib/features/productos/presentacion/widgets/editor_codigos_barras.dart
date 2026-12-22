import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/utils/validadores.dart';
import 'package:system_inicont/features/productos/data/models/codigo_barras.dart';
import 'package:system_inicont/features/productos/presentacion/providers/precios_provider.dart';

/// Widget para editar códigos de barras de una variante específica.
class EditorCodigosBarras extends ConsumerStatefulWidget {
  final String varianteId;

  const EditorCodigosBarras({super.key, required this.varianteId});

  @override
  ConsumerState<EditorCodigosBarras> createState() =>
      _EditorCodigosBarrasState();
}

class _EditorCodigosBarrasState extends ConsumerState<EditorCodigosBarras> {
  final _codigoController = TextEditingController();
  bool _cargando = false;
  bool _cargandoLista = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarCodigos();
  }

  Future<void> _cargarCodigos() async {
    setState(() {
      _cargandoLista = true;
      _error = null;
    });
    try {
      await ref
          .read(preciosProvider.notifier)
          .cargarCodigosBarras(widget.varianteId);
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargandoLista = false);
    }
  }

  @override
  void dispose() {
    _codigoController.dispose();
    super.dispose();
  }

  Future<void> _agregarCodigo() async {
    final codigo = _codigoController.text.trim();
    if (codigo.isEmpty) return;
    setState(() => _cargando = true);
    try {
      await ref
          .read(preciosProvider.notifier)
          .crearCodigoBarras(
            CodigoBarras(id: '', varianteId: widget.varianteId, codigo: codigo),
          );
      _codigoController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _eliminarCodigo(String id) async {
    try {
      await ref
          .read(preciosProvider.notifier)
          .eliminarCodigoBarras(id, widget.varianteId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final codigos = ref.watch(
      preciosProvider.select(
        (state) =>
            state['codigos_variante_${widget.varianteId}']
                as List<CodigoBarras>? ??
            const <CodigoBarras>[],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Códigos de Barras',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _codigoController,
                decoration: const InputDecoration(
                  labelText: 'Código de barras',
                  hintText: 'Ej: 1234567890123',
                ),
                validator: Validadores.requerido,
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: _cargando ? null : _agregarCodigo,
              icon: _cargando
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add, size: 16),
              label: const Text('Agregar'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_cargandoLista)
          const Center(child: CircularProgressIndicator())
        else if (_error != null)
          Column(
            children: [
              Text(_error!, textAlign: TextAlign.center),
              TextButton.icon(
                onPressed: _cargarCodigos,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          )
        else if (codigos.isEmpty)
          const Center(
            child: Text(
              'Sin códigos de barras asignados',
              style: TextStyle(color: AppColors.textoSecundario, fontSize: 12),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: codigos.length,
            itemBuilder: (context, index) {
              final c = codigos[index];
              return ListTile(
                leading: const Icon(Icons.qr_code, size: 24),
                title: Text(c.codigo),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.alerta,
                  ),
                  onPressed: _cargando ? null : () => _eliminarCodigo(c.id),
                ),
              );
            },
          ),
      ],
    );
  }
}
