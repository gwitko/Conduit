import 'package:conduit/features/hosts/domain/saved_host.dart';

/// Whether a saved key is an ordinary private key or a FIDO security key
/// stub (`sk-ssh-ed25519`/`sk-ecdsa`), which needs the hardware key present.
enum SavedKeyKind { privateKey, hardwareKey }

/// A key in the keychain, shared by every machine that references it by
/// [id] through [SavedHost.keyIds] (#158). Replacing its material rotates
/// the key for all of them at once.
class SavedKey {
  const SavedKey({
    required this.id,
    required this.name,
    required this.kind,
    required this.privateKey,
    this.passphrase = '',
    this.requireApproval = false,
  });

  final String id;
  final String name;
  final SavedKeyKind kind;

  /// The private key, or for [SavedKeyKind.hardwareKey] the key stub, as
  /// OpenSSH PEM text.
  final String privateKey;
  final String passphrase;

  /// Whether every signature with this key waits for Face ID, a fingerprint
  /// or the device passcode. Only for [SavedKeyKind.privateKey]: a hardware key
  /// already asks for a touch.
  final bool requireApproval;

  bool get isValid => id.isNotEmpty && privateKey.trim().isNotEmpty;

  /// Matches the machine authentication method this key can serve.
  SshAuthMethod get authMethod => kind == SavedKeyKind.hardwareKey
      ? SshAuthMethod.hardwareKey
      : SshAuthMethod.privateKey;

  /// The key as a security-key entry, for hardware key authentication.
  HardwareKeyEntry toHardwareKeyEntry() => HardwareKeyEntry(
    id: 'saved-$id',
    privateKey: privateKey,
    label: name,
    passphrase: passphrase,
  );

  SavedKey copyWith({
    String? name,
    SavedKeyKind? kind,
    String? privateKey,
    String? passphrase,
    bool? requireApproval,
  }) {
    return SavedKey(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      privateKey: privateKey ?? this.privateKey,
      passphrase: passphrase ?? this.passphrase,
      requireApproval: requireApproval ?? this.requireApproval,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'privateKey': privateKey,
    'passphrase': passphrase,
    'requireApproval': requireApproval,
  };

  /// Returns null for an entry that can't be used.
  static SavedKey? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final privateKey = json['privateKey'];
    if (id is! String || privateKey is! String) return null;
    final key = SavedKey(
      id: id,
      name: json['name'] as String? ?? '',
      kind: SavedKeyKind.values.firstWhere(
        (kind) => kind.name == json['kind'],
        orElse: () => SavedKeyKind.privateKey,
      ),
      privateKey: privateKey,
      passphrase: json['passphrase'] as String? ?? '',
      requireApproval: json['requireApproval'] == true,
    );
    return key.isValid ? key : null;
  }
}

typedef SavedKeyResolver = SavedKey? Function(String id);

abstract interface class SavedKeysRepository {
  Future<List<SavedKey>> loadKeys();

  Future<void> saveKeys(List<SavedKey> keys);
}
