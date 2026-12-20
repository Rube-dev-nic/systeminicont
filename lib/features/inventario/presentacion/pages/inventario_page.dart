import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/inventario/presentacion/providers/inventario_provider.dart';

class InventarioPage extends ConsumerStatefulWidget {
  const InventarioPage({super.key});

  @override
  ConsumerState<InventarioPage> createState() => _InventarioPageState();
}

class _InventarioPageState extends ConsumerState<InventarioPage> {
  bool _cargando = true;
  String? _error;
  String _busqueda = '';
  String _categoriaId = '';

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
      await ref.read(inventarioProvider.notifier).cargar();
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  String _cantidad(double value) {
    if (value == value.truncateToDouble()) return value.toStringAsFixed(0);
    return value
        .toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  String _fecha(DateTime? value) {
    if (value == null) return 'Sin entradas';
    return DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final existencias = ref.watch(inventarioProvider);
    final query = _busqueda.trim().toLowerCase();
    final categorias = <String, String>{};
    for (final existencia in existencias) {
      final id = existencia.categoriaId;
      final nombre = existencia.categoriaNombre;
      if (id != null && id.isNotEmpty && nombre != null && nombre.isNotEmpty) {
        categorias[id] = nombre;
      }
    }
    final categoriasOrdenadas = categorias.entries.toList()
      ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    final categoriaSeleccionada = categorias.containsKey(_categoriaId)
        ? _categoriaId
        : '';
    final filtradas = existencias.where((existencia) {
      final coincideBusqueda =
          query.isEmpty ||
          existencia.productoNombre.toLowerCase().contains(query) ||
          existencia.sku.toLowerCase().contains(query) ||
          existencia.bodegaNombre.toLowerCase().contains(query);
      final coincideCategoria =
          categoriaSeleccionada.isEmpty ||
          existencia.categoriaId == categoriaSeleccionada;
      return coincideBusqueda && coincideCategoria;
    }).toList();

    return PopScopeWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Inventario'),
          leading: const BackButton(),
          actions: [
            IconButton(
              onPressed: _cargar,
              tooltip: 'Actualizar existencias',
              icon: const Icon(Icons.refresh),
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
            : Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Existencias por producto, SKU y bodega; incluye el '
                        'número de movimientos y la fecha de la última entrada.',
                        style: TextStyle(color: AppColors.textoSecundario),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: TextField(
                      onChanged: (value) => setState(() => _busqueda = value),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Buscar producto, SKU o bodega',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Categoría',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: categoriaSeleccionada,
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('Todas las categorías'),
                            ),
                            ...categoriasOrdenadas.map(
                              (categoria) => DropdownMenuItem(
                                value: categoria.key,
                                child: Text(categoria.value),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => _categoriaId = value ?? ''),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtradas.isEmpty
                        ? Center(
                            child: Text(
                              existencias.isEmpty
                                  ? 'Todavía no hay existencias registradas'
                                  : 'No se encontraron existencias',
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _cargar,
                            child: ListView.separated(
                              itemCount: filtradas.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final existencia = filtradas[index];
                                final colorEstado = existencia.agotado
                                    ? AppColors.error
                                    : existencia.pocasDisponibles
                                    ? AppColors.alerta
                                    : AppColors.exito;
                                return ListTile(
                                  leading: Icon(
                                    Icons.inventory_2_outlined,
                                    color: colorEstado,
                                  ),
                                  title: Text(existencia.productoNombre),
                                  subtitle: Text(
                                    'SKU: ${existencia.sku} • '
                                    '${existencia.bodegaNombre}\n'
                                    '${existencia.categoriaNombre ?? 'Sin categoría'} • '
                                    '${existencia.movimientos} movimientos • '
                                    'Última entrada: ${_fecha(existencia.ultimaEntrada)}',
                                  ),
                                  isThreeLine: true,
                                  trailing: Text(
                                    _cantidad(existencia.cantidad),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: colorEstado,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
