import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/categoria.dart';
import 'package:system_inicont/features/productos/presentacion/providers/categorias_provider.dart';

class CategoriasPage extends ConsumerStatefulWidget {
  const CategoriasPage({super.key});

  @override
  ConsumerState<CategoriasPage> createState() => _CategoriasPageState();
}

class _CategoriasPageState extends ConsumerState<CategoriasPage> {
  @override
  void initState() {
    super.initState();
    ref.read(categoriasProvider.notifier).cargar();
  }

  Future<void> _abrirFormulario({Categoria? categoria}) async {
    await context.push('/productos/categorias/nuevo', extra: categoria);
    if (mounted) ref.read(categoriasProvider.notifier).cargar();
  }

  @override
  Widget build(BuildContext context) {
    final categorias = ref.watch(categoriasProvider);

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Categorías'),
          leading: const BackButton(),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: _abrirFormulario,
              tooltip: 'Agregar categoría',
            ),
          ],
        ),
        body: categorias.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.category_outlined,
                      size: 64,
                      color: AppColors.textoSecundario,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No hay categorías registradas',
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _abrirFormulario,
                      icon: const Icon(Icons.category),
                      label: const Text('Agregar primera categoría'),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                itemCount: categorias.length,
                itemBuilder: (context, index) {
                  final c = categorias[index];
                  return ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        c.nombre.isNotEmpty ? c.nombre[0].toUpperCase() : '?',
                      ),
                    ),
                    title: Text(c.nombre),
                    subtitle: c.categoriaPadreId == null
                        ? null
                        : Text(
                            'Subcategoría de ${categorias.firstWhere(
                              (item) => item.id == c.categoriaPadreId,
                              orElse: () => const Categoria(id: '', nombre: 'categoría desconocida'),
                            ).nombre}',
                          ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _abrirFormulario(categoria: c),
                      tooltip: 'Editar',
                    ),
                  );
                },
              ),
      ),
    );
  }
}
