import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/utils/validadores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/usuarios/data/models/rol.dart';
import 'package:system_inicont/features/usuarios/data/usuarios_repository.dart';
import 'package:system_inicont/features/usuarios/data/roles_repository.dart';

/// Pantalla para crear o editar un usuario.
class UsuarioFormPage extends ConsumerStatefulWidget {
  final String? usuarioId;

  const UsuarioFormPage({super.key, this.usuarioId});

  @override
  ConsumerState<UsuarioFormPage> createState() => _UsuarioFormPageState();
}

class _UsuarioFormPageState extends ConsumerState<UsuarioFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  final _telefono = TextEditingController();
  String? _rolSeleccionadoId;
  List<Rol> _rolesDisponibles = [];
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _prepararFormulario();
  }

  Future<void> _prepararFormulario() async {
    await _cargarRoles();
    final usuarioId = widget.usuarioId;
    if (usuarioId != null) await _cargarUsuario(usuarioId);
  }

  Future<void> _cargarRoles() async {
    try {
      final roles = await ref.read(rolesRepositoryProvider).listarRoles();
      if (mounted) {
        setState(() => _rolesDisponibles = roles);
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Error cargando roles: $e');
    }
  }

  Future<void> _cargarUsuario(String id) async {
    setState(() => _cargando = true);
    try {
      final usuario = await ref
          .read(usuariosRepositoryProvider)
          .obtenerUsuario(id);
      if (usuario != null && mounted) {
        _nombre.text = usuario.nombre;
        _correo.text = usuario.correo;
        _telefono.text = usuario.telefono ?? '';
        final rol = _rolesDisponibles.firstWhere(
          (r) => r.nombre == usuario.rolNombre,
          orElse: () => _rolesDisponibles.isNotEmpty
              ? _rolesDisponibles.first
              : Rol(id: '', nombre: '', descripcion: ''),
        );
        setState(() => _rolSeleccionadoId = rol.id.isNotEmpty ? rol.id : null);
      }
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_rolSeleccionadoId == null || _rolSeleccionadoId!.isEmpty) {
      setState(() => _error = 'Selecciona un rol');
      return;
    }

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      if (widget.usuarioId == null) {
        await ref
            .read(usuariosRepositoryProvider)
            .crearUsuario(
              nombre: _nombre.text.trim(),
              correo: _correo.text.trim(),
              clave: _clave.text,
              rolId: _rolSeleccionadoId!,
              telefono: _telefono.text.trim().isEmpty
                  ? null
                  : _telefono.text.trim(),
            );
      } else {
        await ref
            .read(usuariosRepositoryProvider)
            .actualizarUsuario(
              usuarioId: widget.usuarioId!,
              nombre: _nombre.text.trim(),
              correo: _correo.text.trim(),
              telefono: _telefono.text.trim().isEmpty
                  ? null
                  : _telefono.text.trim(),
              rolId: _rolSeleccionadoId!,
            );
      }

      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/usuarios');
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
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
            widget.usuarioId == null ? 'Nuevo usuario' : 'Editar usuario',
          ),
          leading: BackButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/usuarios');
              }
            },
          ),
        ),
        body: _cargando && _rolesDisponibles.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nombre,
                        decoration: const InputDecoration(
                          labelText: 'Nombre completo',
                        ),
                        validator: Validadores.requerido,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _correo,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Correo electrónico',
                        ),
                        validator: Validadores.correo,
                      ),
                      const SizedBox(height: 16),
                      if (widget.usuarioId == null)
                        TextFormField(
                          controller: _clave,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Contraseña',
                          ),
                          validator: Validadores.clave,
                        ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _telefono,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono',
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'Rol'),
                        initialValue: _rolSeleccionadoId?.isNotEmpty == true
                            ? _rolSeleccionadoId
                            : null,
                        items: _rolesDisponibles.map((rol) {
                          return DropdownMenuItem(
                            value: rol.id,
                            child: Text(rol.nombre),
                          );
                        }).toList(),
                        onChanged: (v) =>
                            setState(() => _rolSeleccionadoId = v),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Selecciona un rol' : null,
                      ),
                      const SizedBox(height: 24),
                      if (_error != null)
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      const SizedBox(height: 8),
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
                            : const Text('Guardar'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _clave.dispose();
    _telefono.dispose();
    super.dispose();
  }
}
