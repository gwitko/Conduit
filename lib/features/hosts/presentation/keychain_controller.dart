import 'dart:math';

import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:flutter/foundation.dart';

/// The shared keychain (#158): keys saved once and referenced by machines.
///
/// Writes are ordered so a failure part-way never strands a machine without
/// its key: keys are saved before machines start referencing them, and
/// machines stop referencing a key before it is deleted.
class KeychainController extends ChangeNotifier {
  KeychainController(this._repository, this._hosts);

  final SavedKeysRepository _repository;
  final HostsController _hosts;

  List<SavedKey> _keys = const [];
  bool _loaded = false;
  String? _errorMessage;

  List<SavedKey> get keys => _keys;
  bool get isLoaded => _loaded;
  String? get errorMessage => _errorMessage;

  SavedKey? byId(String id) {
    for (final key in _keys) {
      if (key.id == id) return key;
    }
    return null;
  }

  /// Machines whose [SavedHost.keyIds] include [keyId].
  List<SavedHost> machinesUsing(String keyId) => [
    for (final host in _hosts.hosts)
      if (host.keyIds.contains(keyId)) host,
  ];

  Future<void> load() async {
    try {
      _keys = await _repository.loadKeys();
      _loaded = true;
      _errorMessage = null;
    } on Object catch (error) {
      // Stay unloaded: saving now would overwrite keys we couldn't read.
      _errorMessage = '$error';
    }
    notifyListeners();
  }

  static String newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  /// Adds [key], or replaces the key with the same id (rename, rotation).
  Future<void> save(SavedKey key) async {
    final updated = [..._keys];
    final index = updated.indexWhere((existing) => existing.id == key.id);
    if (index < 0) {
      updated.add(key);
    } else {
      updated[index] = key;
    }
    await _saveKeys(updated);
  }

  /// Deletes the key after removing it from every machine that used it.
  Future<void> delete(String keyId) async {
    await _hosts.upsertAll([
      for (final host in machinesUsing(keyId))
        host.copyWith(keyIds: host.keyIds.where((id) => id != keyId).toList()),
    ]);
    if (_hosts.errorMessage != null) {
      throw StateError(_hosts.errorMessage!);
    }
    await _saveKeys(_keys.where((key) => key.id != keyId).toList());
  }

  /// Makes exactly the machines in [hostIds] use [keyId], among those whose
  /// authentication method fits the key.
  Future<void> setMachines(String keyId, Set<String> hostIds) async {
    final key = byId(keyId);
    if (key == null) return;
    final changed = <SavedHost>[];
    for (final host in _hosts.hosts) {
      final uses = host.keyIds.contains(keyId);
      final wanted =
          hostIds.contains(host.id) && host.authMethod == key.authMethod;
      if (uses == wanted) continue;
      changed.add(
        host.copyWith(
          keyIds: wanted
              ? [...host.keyIds, keyId]
              : host.keyIds.where((id) => id != keyId).toList(),
        ),
      );
    }
    await _hosts.upsertAll(changed);
    if (_hosts.errorMessage != null) {
      throw StateError(_hosts.errorMessage!);
    }
  }

  /// Moves the keys stored on machines into the keychain, one entry per
  /// distinct key, and points the machines at them. Returns how many keys
  /// were added.
  Future<int> importFromMachines() async {
    _requireLoaded();
    final byMaterial = <String, SavedKey>{
      for (final key in _keys)
        _materialKey(key.kind, key.privateKey, key.passphrase): key,
    };
    final added = <SavedKey>[];
    SavedKey keyFor(
      SavedKeyKind kind,
      String pem,
      String passphrase,
      String name,
    ) {
      final material = _materialKey(kind, pem, passphrase);
      return byMaterial[material] ??= () {
        final key = SavedKey(
          id: newId(),
          name: name,
          kind: kind,
          privateKey: pem,
          passphrase: passphrase,
        );
        added.add(key);
        return key;
      }();
    }

    final changed = <SavedHost>[];
    for (final host in _hosts.hosts) {
      final ids = <String>[];
      switch (host.authMethod) {
        case SshAuthMethod.privateKey when host.privateKey.trim().isNotEmpty:
          ids.add(
            keyFor(
              SavedKeyKind.privateKey,
              host.privateKey,
              host.passphrase,
              host.name,
            ).id,
          );
        case SshAuthMethod.hardwareKey:
          for (final entry in host.effectiveHardwareKeys) {
            ids.add(
              keyFor(
                SavedKeyKind.hardwareKey,
                entry.privateKey,
                entry.passphrase,
                entry.label.trim().isEmpty ? host.name : entry.label.trim(),
              ).id,
            );
          }
        default:
          break;
      }
      if (ids.isEmpty) continue;
      changed.add(
        host.copyWith(
          privateKey: '',
          passphrase: '',
          hardwareKeys: const [],
          keyIds: [...ids, ...host.keyIds.where((id) => !ids.contains(id))],
        ),
      );
    }

    if (added.isNotEmpty) await _saveKeys([..._keys, ...added]);
    await _hosts.upsertAll(changed);
    if (_hosts.errorMessage != null) {
      throw StateError(_hosts.errorMessage!);
    }
    return added.length;
  }

  static String _materialKey(
    SavedKeyKind kind,
    String pem,
    String passphrase,
  ) => '${kind.name}\u0000${pem.trim()}\u0000$passphrase';

  void _requireLoaded() {
    if (!_loaded) {
      throw StateError(_errorMessage ?? 'The keychain has not loaded yet');
    }
  }

  Future<void> _saveKeys(List<SavedKey> keys) async {
    _requireLoaded();
    await _repository.saveKeys(keys);
    _keys = List.unmodifiable(keys);
    notifyListeners();
  }
}
