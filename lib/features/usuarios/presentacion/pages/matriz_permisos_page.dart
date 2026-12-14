import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/usuarios/data/roles_repository.dart';
import 'package:system_inicont/features/usuarios/data/models/permiso.dart';

/// Pantalla para asignar permisos a un rol específico.
class MatrizPermisosPage extends ConsumerStatefulWidget {
  final String rolId;
  final String rolNombre;

  const MatrizPermisosPage({
    super.key,
    required this.rolId,
    required this.rolNombre,
  });

  @override
  ConsumerState<MatrizPermisosPage> createState() => _MatrizPermisosPageState();
}

class _MatrizPermisosPageState extends ConsumerState<MatrizPermisosPage> {
  List<Permiso> _todosLosPermisos = [];
  Set<String> _permisosSeleccionados = {};
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _cargarPermisos();
  }

  Future<void> _cargarPermisos() async {
    setState(() => _cargando = true);
    try {
      final todos = await ref.read(rolesRepositoryProvider).listarPermisos();
      final delRol = await ref
          .read(rolesRepositoryProvider)
          .listarPermisosDeRol(widget.rolId);

      if (mounted) {
        setState(() {
          _todosLosPermisos = todos;
          _permisosSeleccionados = Set<String>.from(delRol);
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final modulos = <String, List<Permiso>>{};
    for (final p in _todosLosPermisos) {
      modulos.putIfAbsent(p.modulo, () => []).add(p);
    }

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: Text('Permisos: ${widget.rolNombre}'),
          leading: BackButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/usuarios/roles');
              }
            },
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.check_circle_outline),
              onPressed: () async {
                final permisoIds = _todosLosPermisos
                    .where(
                      (p) => _permisosSeleccionados.contains(
                        '${p.modulo} - ${p.accion}',
                      ),
                    )
                    .map((p) => p.id)
                    .toList();
                try {
                  await ref
                      .read(rolesRepositoryProvider)
                      .asignarPermisosARol(
                        rolId: widget.rolId,
                        permisoIds: permisoIds,
                      );
                  if (context.mounted) context.pop();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                }
              },
              tooltip: 'Guardar permisos',
            ),
          ],
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : _todosLosPermisos.isEmpty
            ? const Center(child: Text('No hay permisos disponibles'))
            : ListView.builder(
                itemCount: modulos.keys.length,
                itemBuilder: (context, index) {
                  final modulo = modulos.keys.elementAt(index);
                  final permisosModulo = modulos[modulo]!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text(
                          modulo.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textoSecundario,
                          ),
                        ),
                      ),
                      ...permisosModulo.map((p) {
                        final clave = '${p.modulo} - ${p.accion}';
                        final seleccionado = _permisosSeleccionados.contains(
                          clave,
                        );
                        return CheckboxListTile(
                          title: Text(
                            p.accion.isNotEmpty
                                ? p.accion[0].toUpperCase() +
                                      p.accion.substring(1)
                                : p.accion,
                          ),
                          subtitle: Text(p.modulo),
                          value: seleccionado,
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              _permisosSeleccionados.add(clave);
                            } else {
                              _permisosSeleccionados.remove(clave);
                            }
                          }),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
