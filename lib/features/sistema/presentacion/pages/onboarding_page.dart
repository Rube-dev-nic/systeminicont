import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:system_inicont/core/errors/manejo_errores.dart';
import 'package:system_inicont/core/theme/app_colors.dart';
import 'package:system_inicont/core/utils/validadores.dart';
import 'package:system_inicont/core/widgets/pop_scope_wrapper.dart';
import 'package:system_inicont/features/auth/data/auth_repository.dart';
import 'package:system_inicont/features/sistema/providers/sistema_provider.dart';

/// Primer uso: crea la sucursal, la bodega y la caja del negocio.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  final _sucursal = TextEditingController(text: 'Sucursal principal');
  final _bodega = TextEditingController(text: 'Bodega principal');
  final _caja = TextEditingController(text: 'Caja 1');
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _sucursal.dispose();
    _bodega.dispose();
    _caja.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref.read(sistemaRepositoryProvider).crearNegocioInicial(
            sucursal: _sucursal.text.trim(),
            bodega: _bodega.text.trim(),
            caja: _caja.text.trim(),
          );
      ref.invalidate(negocioConfiguradoProvider);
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
          title: const Text('Configura tu negocio'),
          leading: const BackButton(),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SvgPicture.asset('assets/logo/inicont-logo.svg', height: 56),
                    const SizedBox(height: 24),
                    const Text(
                      'Configura tu negocio',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Solo toma un minuto. Podrás cambiar estos nombres después.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _sucursal,
                      decoration: const InputDecoration(
                        labelText: 'Sucursal',
                        helperText: 'El local donde vendes',
                      ),
                      validator: Validadores.requerido,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _bodega,
                      decoration: const InputDecoration(
                        labelText: 'Bodega',
                        helperText: 'Donde guardas tu mercadería',
                      ),
                      validator: Validadores.requerido,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _caja,
                      onFieldSubmitted: (_) => _guardar(),
                      decoration: const InputDecoration(
                        labelText: 'Caja',
                        helperText: 'La caja o terminal donde cobrarás',
                      ),
                      validator: Validadores.requerido,
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_error!, style: const TextStyle(color: AppColors.error)),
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
                          : const Text('Empezar'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => ref.read(authRepositoryProvider).cerrarSesion(),
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
