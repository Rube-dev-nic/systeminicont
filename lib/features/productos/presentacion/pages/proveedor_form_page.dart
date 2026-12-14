import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/utils/validadores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/proveedor.dart';
import 'package:system_inicont/features/productos/presentacion/providers/proveedores_provider.dart';

class ProveedorFormPage extends ConsumerStatefulWidget {
  final Proveedor? proveedor;

  const ProveedorFormPage({super.key, this.proveedor});

  @override
  ConsumerState<ProveedorFormPage> createState() => _ProveedorFormPageState();
}

class _ProveedorFormPageState extends ConsumerState<ProveedorFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _correo = TextEditingController();
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    if (widget.proveedor != null) {
      _nombre.text = widget.proveedor!.nombre;
      _telefono.text = widget.proveedor?.telefono ?? '';
      _correo.text = widget.proveedor?.correo ?? '';
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _correo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final notifier = ref.read(proveedoresProvider.notifier);
      if (widget.proveedor == null) {
        await notifier.crear(
          _nombre.text.trim(),
          telefono: _telefono.text.trim(),
          correo: _correo.text.trim(),
        );
      } else {
        await notifier.actualizar(
          widget.proveedor!.id,
          _nombre.text.trim(),
          telefono: _telefono.text.trim(),
          correo: _correo.text.trim(),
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
            widget.proveedor == null ? 'Nuevo proveedor' : 'Editar proveedor',
          ),
          leading: const BackButton(),
        ),
        body: SingleChildScrollView(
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
                    labelText: 'Nombre del proveedor',
                  ),
                  validator: Validadores.requerido,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _telefono,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Teléfono (opcional)',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo (opcional)',
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _cargando ? null : _guardar,
                  child: _cargando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar proveedor'),
                ),
                const SizedBox(height: 8),
                if (widget.proveedor != null)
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
