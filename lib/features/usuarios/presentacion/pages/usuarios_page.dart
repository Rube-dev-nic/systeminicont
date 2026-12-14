import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/usuarios/data/models/usuario.dart';
import 'package:system_inicont/features/usuarios/data/usuarios_repository.dart';

/// Pantalla de administración de usuarios de la organización.
class UsuariosPage extends ConsumerStatefulWidget {
  const UsuariosPage({super.key});

  @override
  ConsumerState<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends ConsumerState<UsuariosPage> {
  List<Usuario> _usuarios = [];
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  Future<void> _cargarUsuarios() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await ref.read(usuariosRepositoryProvider).listarUsuarios();
      if (mounted) {
        setState(() {
          _usuarios = lista;
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = mensajeDeError(e);
        });
      }
    }
  }

  Future<void> _toggleEstado(String usuarioId, bool nuevoEstado) async {
    try {
      await ref
          .read(usuariosRepositoryProvider)
          .cambiarEstado(usuarioId, nuevoEstado);
      await _cargarUsuarios();
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    }
  }

  Future<void> _abrirFormulario(BuildContext context, String ruta) async {
    await context.push(ruta);
    if (mounted) await _cargarUsuarios();
  }

  @override
  Widget build(BuildContext context) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Usuarios del negocio'),
          leading: BackButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/pos');
              }
            },
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => _abrirFormulario(context, '/usuarios/nuevo'),
              tooltip: 'Agregar usuario',
            ),
          ],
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
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.error),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _cargarUsuarios,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : _usuarios.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.people_outline,
                      size: 64,
                      color: AppColors.textoSecundario,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No hay usuarios registrados',
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () =>
                          _abrirFormulario(context, '/usuarios/nuevo'),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Agregar primer usuario'),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _cargarUsuarios,
                child: ListView.builder(
                  itemCount: _usuarios.length,
                  itemBuilder: (context, index) {
                    final u = _usuarios[index];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          u.nombre.isNotEmpty ? u.nombre[0].toUpperCase() : '?',
                        ),
                      ),
                      title: Text(u.nombre),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.rolNombre,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            u.activo ? 'Activo' : 'Inactivo',
                            style: TextStyle(
                              fontSize: 12,
                              color: u.activo
                                  ? AppColors.exito
                                  : AppColors.alerta,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(
                              u.activo ? Icons.check_circle : Icons.block,
                              color: u.activo
                                  ? AppColors.exito
                                  : AppColors.alerta,
                            ),
                            onPressed: () => _toggleEstado(u.id, !u.activo),
                            tooltip: u.activo ? 'Desactivar' : 'Activar',
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () =>
                                context.go('/usuarios/${u.id}/editar'),
                            tooltip: 'Editar',
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
