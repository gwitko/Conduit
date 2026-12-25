import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:conduit/core/app_failure.dart';
import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/features/terminal/domain/key_use_approval.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart' show listEquals;

/// A private key that signs only after the user approves that signature.
class ApprovedKeyPair implements SSHKeyPair {
  ApprovedKeyPair(
    this.inner, {
    required this.keyName,
    required this.machine,
    required this.approve,
  });

  final SSHKeyPair inner;
  final String keyName;
  final String machine;
  final KeyUseApprover approve;

  @override
  String get name => inner.name;

  @override
  String get type => inner.type;

  @override
  SSHHostKey toPublicKey() => inner.toPublicKey();

  @override
  Future<SSHSignature> signAsync(Uint8List data) async {
    if (!await approve(KeyUseRequest(keyName: keyName, machine: machine))) {
      throw AppFailure(AppLocalizationsHolder.current.sshErrorKeyUseDenied);
    }
    return inner.signAsync(data);
  }

  /// Asking takes time, so there is no way to sign synchronously.
  @override
  SSHSignature sign(Uint8List data) =>
      throw UnsupportedError('This key needs approval; use signAsync.');

  @override
  String toPem() => inner.toPem();
}

/// An SSH agent that asks before every signature with an [ApprovedKeyPair].
///
/// The check sits in front of [SSHKeyPairAgent] rather than in the key,
/// because that agent signs with RSA keys itself instead of calling
/// [SSHKeyPair.signAsync].
class ApprovingKeyPairAgent implements SSHAgentHandler {
  ApprovingKeyPairAgent(List<SSHKeyPair> identities)
    : _protected = identities.whereType<ApprovedKeyPair>().toList(),
      _agent = SSHKeyPairAgent([
        for (final identity in identities)
          identity is ApprovedKeyPair ? identity.inner : identity,
      ]);

  final List<ApprovedKeyPair> _protected;
  final SSHKeyPairAgent _agent;

  @override
  Future<Uint8List> handleRequest(Uint8List request) async {
    if (request.isNotEmpty && request.first == SSHAgentProtocol.signRequest) {
      final fields = _WireReader(request, 1);
      final publicKey = fields.string();
      final data = fields.string();
      if (publicKey == null || data == null) return _failure();
      for (final key in _protected) {
        if (!listEquals(key.toPublicKey().encode(), publicKey)) continue;
        final approved = await key.approve(
          KeyUseRequest(
            keyName: key.keyName,
            machine: key.machine,
            forwarded: true,
            loginUser: loginUserOf(data),
          ),
        );
        if (!approved) return _failure();
        break;
      }
    }
    return _agent.handleRequest(request);
  }

  static Uint8List _failure() => Uint8List.fromList([SSHAgentProtocol.failure]);
}

/// The account in an SSH login signature (RFC 4252 section 7), or null when
/// [data] is something else, such as a signed file or git commit.
String? loginUserOf(Uint8List data) {
  const userauthRequest = 50;
  final fields = _WireReader(data, 0);
  if (fields.string() == null || fields.byte() != userauthRequest) return null;
  final user = fields.string();
  final service = fields.string();
  final method = fields.string();
  if (user == null || service == null || method == null) return null;
  if (ascii.decode(service, allowInvalid: true) != 'ssh-connection' ||
      !ascii.decode(method, allowInvalid: true).startsWith('publickey')) {
    return null;
  }
  // The other machine chose this text, so keep it to one short, plain line.
  final name = utf8
      .decode(user, allowMalformed: true)
      .replaceAll(RegExp(r'[\p{C}\p{Z}]+', unicode: true), ' ')
      .trim();
  return name.length > 64 ? '${name.substring(0, 64)}…' : name;
}

/// Reads SSH wire format, returning null past the end instead of throwing.
class _WireReader {
  _WireReader(this._data, this._offset);

  final Uint8List _data;
  int _offset;

  int? byte() => _offset < _data.length ? _data[_offset++] : null;

  Uint8List? string() {
    if (_data.length - _offset < 4) return null;
    final length = ByteData.sublistView(_data).getUint32(_offset);
    final start = _offset + 4;
    if (_data.length - start < length) return null;
    _offset = start + length;
    return Uint8List.sublistView(_data, start, _offset);
  }
}
