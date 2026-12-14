import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/utils/validadores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/categoria.dart';
import 'package:system_inicont/features/productos/presentacion/providers/categorias_provider.dart';

class CategoriaFormPage extends ConsumerStatefulWidget {
  final Categoria? categoria;

  const CategoriaFormPage({super.key, this.categoria});

  @override
  ConsumerState<CategoriaFormPage> createState() => _CategoriaFormPageState();
}

class _CategoriaFormPageState extends ConsumerState<CategoriaFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  bool _cargando = false;
  bool _cargandoCategorias = true;
  String? _categoriaPadreId;
  String? _error;
  List<Categoria> _categorias = [];

  @override
  void initState() {
    super.initState();
    if (widget.categoria != null) {
      _nombre.text = widget.categoria!.nombre;
      _categoriaPadreId = widget.categoria!.categoriaPadreId;
    }
    _cargarCategorias();
  }

  Future<void> _cargarCategorias() async {
    try {
      await ref.read(categoriasProvider.notifier).cargar();
      if (mounted) {
        setState(() {
          _categorias = ref.read(categoriasProvider);
          _cargandoCategorias = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = mensajeDeError(e);
          _cargandoCategorias = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final notifier = ref.read(categoriasProvider.notifier);
      if (widget.categoria == null) {
        await notifier.crear(
          _nombre.text.trim(),
          categoriaPadreId: _categoriaPadreId,
        );
      } else {
        await notifier.actualizar(
          widget.categoria!.id,
          _nombre.text.trim(),
          categoriaPadreId: _categoriaPadreId,
        );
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
            widget.categoria == null ? 'Nueva categoría' : 'Editar categoría',
          ),
          leading: const BackButton(),
        ),
        body: _cargandoCategorias
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, textAlign: TextAlign.center),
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
                          labelText: 'Nombre de la categoría',
                        ),
                        validator: Validadores.requerido,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Categoría padre (opcional)',
                        ),
                        initialValue: _categoriaPadreId,
                        items: [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('Sin categoría padre'),
                          ),
                          ..._categorias
                              .where(
                                (categoria) =>
                                    categoria.id != widget.categoria?.id,
                              )
                              .map(
                                (categoria) => DropdownMenuItem<String>(
                                  value: categoria.id,
                                  child: Text(categoria.nombre),
                                ),
                              ),
                        ],
                        onChanged: (value) =>
                            setState(() => _categoriaPadreId = value),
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
                            : const Text('Guardar categoría'),
                      ),
                      const SizedBox(height: 8),
                      if (widget.categoria != null)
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
}
