import 'dart:math';

/// Source of `Idempotency-Key` values (research R9). Injected so tests get
/// predictable keys.
abstract interface class IdempotencyKeys {
  String next();
}

/// 128-bit random keys as 32 lowercase hex characters.
final class RandomIdempotencyKeys implements IdempotencyKeys {
  RandomIdempotencyKeys([Random? random]) : _random = random ?? Random.secure();

  final Random _random;

  @override
  String next() {
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
