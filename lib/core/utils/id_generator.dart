import 'dart:math';

/// Generates IDs without adding a package.
///
/// In Phase 2 the database (PostgreSQL `gen_random_uuid()`) creates the real
/// IDs; this is only for records the app creates locally in Phase 1.
class IdGenerator {
  IdGenerator._();

  static final Random _random = Random.secure();

  /// Random version-4 UUID, e.g. "3f2b8c1e-9a4d-4c7e-b1f0-2d6a8e9c0b13".
  /// Never derived from names or phone numbers.
  static String uuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 10xx
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  /// Short human-readable booking reference, e.g. "TRB-482913".
  static String bookingNumber() =>
      'TRB-${(100000 + _random.nextInt(900000)).toString()}';
}
