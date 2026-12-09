import 'dart:async';
import 'package:flutter/foundation.dart';

/// Hace que el router vuelva a revisar el acceso cuando cambia la sesión.
class RefrescarConAuth extends ChangeNotifier {
  late final StreamSubscription<dynamic> _sub;

  RefrescarConAuth(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
