class ResponseCooldown {
  static const Duration interval = Duration(seconds: 5);
  static final Stopwatch _clock = Stopwatch()..start();
  static final Map<String, int> _lastAcceptedAt = {};

  static bool tryAccept(String userId) {
    final now = _clock.elapsedMicroseconds;
    final intervalMicros = interval.inMicroseconds;

    _lastAcceptedAt.removeWhere(
      (_, acceptedAt) => now - acceptedAt >= intervalMicros,
    );

    final lastAcceptedAt = _lastAcceptedAt[userId];
    if (lastAcceptedAt != null && now - lastAcceptedAt < intervalMicros) {
      return false;
    }

    _lastAcceptedAt[userId] = now;
    return true;
  }
}
