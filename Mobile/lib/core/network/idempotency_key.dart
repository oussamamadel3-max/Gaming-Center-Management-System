import 'dart:math';

/// A new `Idempotency-Key` for one create request.
String newIdempotencyKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}

/// Header required by `POST` create endpoints.
Map<String, String> idempotencyHeaders() => {
  'Idempotency-Key': newIdempotencyKey(),
};
