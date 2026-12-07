abstract interface class SshTerminalSession {
  Stream<List<int>> get stdout;

  Stream<List<int>> get stderr;

  Future<void> get done;

  /// Whether the session ended because its shell exited (`exit`, Ctrl-D),
  /// as opposed to the connection dropping. Read after [done] completes.
  bool get exitedCleanly;

  Future<void> send(List<int> data);

  void resize(int columns, int rows, int pixelWidth, int pixelHeight);

  Future<void> close();
}
