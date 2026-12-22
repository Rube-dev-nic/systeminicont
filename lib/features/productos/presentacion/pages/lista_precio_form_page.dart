import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/utils/validadores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/lista_precio.dart';
import 'package:system_inicont/features/productos/presentacion/providers/precios_provider.dart';

class ListaPrecioFormPage extends ConsumerStatefulWidget {
  final ListaPrecio? lista;

  const ListaPrecioFormPage({super.key, this.lista});

  @override
  ConsumerState<ListaPrecioFormPage> createState() =>
      _ListaPrecioFormPageState();
}

class _ListaPrecioFormPageState extends ConsumerState<ListaPrecioFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _nombre.text = widget.lista?.nombre ?? '';
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final notifier = ref.read(preciosProvider.notifier);
      final lista = ListaPrecio(
        id: widget.lista?.id ?? '',
        nombre: _nombre.text.trim(),
      );
      if (widget.lista == null) {
        await notifier.crearListaPrecio(lista);
      } else {
        await notifier.actualizarListaPrecio(lista);
      }
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(error))));
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.lista != null;
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            editando ? 'Editar lista de precios' : 'Nueva lista de precios',
          ),
          leading: const BackButton(),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nombre,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la lista',
                    hintText: 'Ej. Público, Mayorista',
                    border: OutlineInputBorder(),
                  ),
                  validator: Validadores.requerido,
                  maxLength: 80,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _guardando ? null : _guardar,
                  icon: _guardando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_guardando ? 'Guardando...' : 'Guardar lista'),
                ),
                TextButton(
                  onPressed: _guardando ? null : () => context.pop(),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
