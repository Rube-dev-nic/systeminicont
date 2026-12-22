import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/productos/data/models/lista_precio.dart';
import 'package:system_inicont/features/productos/presentacion/providers/precios_provider.dart';

class ListasPreciosPage extends ConsumerStatefulWidget {
  const ListasPreciosPage({super.key});

  @override
  ConsumerState<ListasPreciosPage> createState() => _ListasPreciosPageState();
}

class _ListasPreciosPageState extends ConsumerState<ListasPreciosPage> {
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref.read(preciosProvider.notifier).cargarListasPrecios();
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _abrirFormulario({ListaPrecio? lista}) async {
    await context.push('/productos/lista-precios/nuevo', extra: lista);
    if (mounted) await _cargar();
  }

  Future<void> _abrirDetalle(ListaPrecio lista) async {
    await context.push(
      '/productos/lista-precios/${Uri.encodeComponent(lista.id)}',
      extra: lista,
    );
  }

  Future<void> _eliminarLista(ListaPrecio lista) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar lista de precios'),
        content: Text(
          '¿Eliminar "${lista.nombre}"? Los precios asociados a esta lista también se eliminarán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    try {
      await ref.read(preciosProvider.notifier).eliminarListaPrecio(lista.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeDeError(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(preciosProvider);
    final listas = state['listas_precios'] as List<ListaPrecio>? ?? const [];

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Listas de Precios'),
          leading: const BackButton(),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: _abrirFormulario,
              tooltip: 'Agregar lista de precios',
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
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _cargar,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : listas.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.price_change_outlined,
                      size: 64,
                      color: AppColors.textoSecundario,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No hay listas de precios registradas',
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _abrirFormulario,
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar primera lista'),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _cargar,
                child: ListView.separated(
                  itemCount: listas.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final lista = listas[index];
                    return ListTile(
                      onTap: () => _abrirDetalle(lista),
                      leading: const CircleAvatar(
                        child: Icon(Icons.price_change_outlined),
                      ),
                      title: Text(lista.nombre),
                      subtitle: const Text(
                        'Toca para agregar productos y definir sus precios',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.chevron_right),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _abrirFormulario(lista: lista),
                            tooltip: 'Editar lista',
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            color: AppColors.alerta,
                            onPressed: () => _eliminarLista(lista),
                            tooltip: 'Eliminar lista',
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
