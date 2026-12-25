/// One use of a saved key that asks for approval first
/// (`SavedKey.requireApproval`).
class KeyUseRequest {
  const KeyUseRequest({
    required this.keyName,
    required this.machine,
    this.forwarded = false,
    this.loginUser,
  });

  final String keyName;

  /// The machine being connected to or, for a [forwarded] request, the one
  /// whose programs are asking.
  final String machine;

  /// Whether the request came in over agent forwarding, so nothing the user
  /// just tapped explains it.
  final bool forwarded;

  /// The account a [forwarded] request logs in to, or null when it signs
  /// something other than an SSH login. The agent protocol doesn't say which
  /// machine the login is for.
  final String? loginUser;
}

typedef KeyUseApprover = Future<bool> Function(KeyUseRequest request);

/// Connects the SSH layer to the UI that can ask the user.
class KeyUseApproval {
  KeyUseApproval();

  static final instance = KeyUseApproval();

  final _approvers = <KeyUseApprover>[];
  Future<bool>? _pending;

  void register(KeyUseApprover approver) => _approvers.add(approver);

  void unregister(KeyUseApprover approver) => _approvers.remove(approver);

  /// Asks for one use of a key, one question at a time. Anything but a clear
  /// yes is a no, including when no UI is listening (the app is locked).
  Future<bool> request(KeyUseRequest request) {
    final answer = _ask(request, after: _pending);
    _pending = answer;
    return answer.whenComplete(() {
      if (identical(_pending, answer)) _pending = null;
    });
  }

  Future<bool> _ask(KeyUseRequest request, {Future<bool>? after}) async {
    if (after != null) await after;
    if (_approvers.isEmpty) return false;
    try {
      return await _approvers.last(request);
    } catch (_) {
      return false;
    }
  }
}
