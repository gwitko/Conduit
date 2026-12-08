import 'dart:convert';

import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the keychain in the platform secure storage, next to the machines.
class SecureSavedKeysRepository implements SavedKeysRepository {
  const SecureSavedKeysRepository(this._storage);

  static const _keysKey = 'conduit.saved_keys.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<List<SavedKey>> loadKeys() async {
    final raw = await _storage.read(key: _keysKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return [for (final entry in decoded) ?SavedKey.fromJson(entry)];
  }

  @override
  Future<void> saveKeys(List<SavedKey> keys) async {
    await _storage.write(
      key: _keysKey,
      value: jsonEncode([for (final key in keys) key.toJson()]),
    );
  }
}
