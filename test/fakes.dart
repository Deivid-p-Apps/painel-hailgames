/// Fakes compartilhados dos testes (sem canais de plataforma).
library;

import 'package:painel_hailgames/data/auth/session.dart';

/// Secure storage em memória para testes.
class FakeSecureStorage implements SecureStore {
  final Map<String, String?> map = {};

  @override
  Future<String?> read(String key) async => map[key];

  @override
  Future<void> write(String key, String? value) async {
    map[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    map.remove(key);
  }
}
