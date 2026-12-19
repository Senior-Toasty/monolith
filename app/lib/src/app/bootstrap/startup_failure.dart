class StartupFailure implements Exception {
  const StartupFailure(this.message, {this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  String get details {
    final buffer = StringBuffer(message);
    if (cause != null) {
      buffer
        ..write('\n\nCause: ')
        ..write(cause);
    }
    if (stackTrace != null) {
      buffer
        ..write('\n\n')
        ..write(stackTrace);
    }
    return buffer.toString();
  }

  @override
  String toString() => 'StartupFailure: $message';
}
