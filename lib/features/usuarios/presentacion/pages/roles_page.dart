import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/usuarios/data/models/rol.dart';
import 'package:system_inicont/features/usuarios/data/roles_repository.dart';

/// Pantalla de administración de roles.
class RolesPage extends ConsumerStatefulWidget {
  const RolesPage({super.key});

  @override
  ConsumerState<RolesPage> createState() => _RolesPageState();
}

class _RolesPageState extends ConsumerState<RolesPage> {
  List<Rol> _roles = [];
  Map<String, List<String>> _permisosPorRol = {};
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarRoles();
  }

  Future<void> _cargarRoles() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final rolesLista = await ref.read(rolesRepositoryProvider).listarRoles();
      Map<String, List<String>> permisosPorRol = {};
      for (final rol in rolesLista) {
        final permisosDelRol = await ref
            .read(rolesRepositoryProvider)
            .listarPermisosDeRol(rol.id);
        permisosPorRol[rol.id] = permisosDelRol;
      }

      if (mounted) {
        setState(() {
          _roles = rolesLista;
          _permisosPorRol = permisosPorRol;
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

  @override
  Widget build(BuildContext context) {
    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Roles y permisos'),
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
              onPressed: () => context.push('/usuarios/roles/nuevo'),
              tooltip: 'Crear rol',
            ),
          ],
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : _roles.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.work_outline,
                      size: 64,
                      color: AppColors.textoSecundario,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No hay roles creados',
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () => context.push('/usuarios/roles/nuevo'),
                      icon: const Icon(Icons.add),
                      label: const Text('Crear primer rol'),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                itemCount: _roles.length,
                itemBuilder: (context, index) {
                  final rol = _roles[index];
                  final permisosDelRol = _permisosPorRol[rol.id] ?? const [];
                  return ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        rol.nombre.isNotEmpty
                            ? rol.nombre[0].toUpperCase()
                            : '?',
                      ),
                    ),
                    title: Text(rol.nombre),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '${permisosDelRol.length} permiso(s)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textoSecundario,
                          ),
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => context.push(
                            '/usuarios/roles/${rol.id}/permisos?nombre=${rol.nombre}',
                          ),
                          tooltip: 'Editar permisos',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final confirmar = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Eliminar rol'),
                                content: const Text(
                                  '¿Estás seguro de eliminar este rol? Los usuarios con este rol perderán sus permisos.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Cancelar'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const Text('Eliminar'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmar == true && context.mounted) {
                              try {
                                await ref
                                    .read(rolesRepositoryProvider)
                                    .eliminarRol(rol.id);
                                await _cargarRoles();
                              } catch (e) {
                                if (context.mounted) {
                                  setState(() => _error = mensajeDeError(e));
                                }
                              }
                            }
                          },
                          tooltip: 'Eliminar',
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
