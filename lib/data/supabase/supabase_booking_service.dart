import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/id_generator.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/place.dart';
import '../models/transporter_listing.dart';
import '../models/vehicle_category.dart';
import '../services/booking_service.dart';
import 'json_mappers.dart';
import 'server_call.dart';

/// Bookings stored in the database and shared between phones.
///
/// It keeps a copy of the user's bookings in memory so screens can read them
/// instantly. Supabase Realtime tells us when one changes; we then load the
/// list again and the screens rebuild.
class SupabaseBookingService extends BookingService {
  SupabaseBookingService(this._client);
  final SupabaseClient _client;

  static const _bucket = 'booking-photos';
  static const _linkLifetime = Duration(hours: 1);

  String? _userId;
  List<Booking> _bookings = const [];
  RealtimeChannel? _channel;
  int _latestRefresh = 0;

  /// Storage path → temporary link, reused until shortly before it expires.
  final Map<String, (String url, DateTime until)> _photoLinks = {};

  // ── Loading and live updates ────────────────────────────────────────────

  @override
  Future<void> start(AppUser user) async {
    if (_userId == user.id) return;
    stop();
    _userId = user.id;
    // The database rules make sure we only hear about our own bookings.
    _channel = _client
        .channel('my-bookings')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'bookings',
          callback: (_) => _refreshQuietly(),
        )
        .subscribe((status, _) {
      // Also runs after a lost connection returns, to catch missed changes.
      if (status == RealtimeSubscribeStatus.subscribed) _refreshQuietly();
    });
    await refresh();
  }

  @override
  void stop() {
    final channel = _channel;
    if (channel != null) unawaited(_client.removeChannel(channel));
    _channel = null;
    _userId = null;
    _bookings = const [];
    _photoLinks.clear();
    notifyListeners();
  }

  void _refreshQuietly() => unawaited(
        refresh().catchError((Object e) => debugPrint('Refresh failed: $e')),
      );

  @override
  Future<void> refresh() async {
    final userId = _userId;
    if (userId == null) return;
    final number = ++_latestRefresh;
    final loaded = await serverCall(() async {
      final rows = jsonList(await _client.rpc<dynamic>('my_bookings'));
      final links = await _linksFor(rows);
      return [for (final r in rows) bookingFromJson(r, photoUrls: links)];
    });
    // Ignore the answer if the user changed or a newer refresh has started.
    if (_userId != userId || number != _latestRefresh) return;
    _bookings = loaded;
    notifyListeners();
  }

  /// Photos are private, so each needs a temporary link to be displayed.
  Future<Map<String, String>> _linksFor(List<Json> bookings) async {
    final paths = [
      for (final b in bookings)
        for (final p in jsonList(b['photos'])) p['path'] as String,
    ];
    final now = DateTime.now();
    final missing = paths
        .where((p) => !(_photoLinks[p]?.$2.isAfter(now) ?? false))
        .toList();
    if (missing.isNotEmpty) {
      try {
        final until = now.add(_linkLifetime - const Duration(minutes: 5));
        for (final path in missing) {
          final url = await _client.storage
              .from(_bucket)
              .createSignedUrl(path, _linkLifetime.inSeconds);
          _photoLinks[path] = (url, until);
        }
      } catch (e) {
        // A missing photo must not stop the bookings from loading.
        debugPrint('Photo links failed: $e');
      }
    }
    return {
      for (final p in paths)
        if (_photoLinks[p] case (final url, _)) p: url,
    };
  }

  // ── Reading ─────────────────────────────────────────────────────────────

  @override
  List<Booking> bookingsForCustomer(String customerId) =>
      _bookings.where((b) => b.customerId == customerId).toList();

  @override
  List<Booking> bookingsForTransporter(String transporterProfileId) => _bookings
      .where((b) => b.listing.transporterProfileId == transporterProfileId)
      .toList();

  @override
  Booking? bookingById(String id) =>
      _bookings.where((b) => b.id == id).firstOrNull;

  // ── Actions (every rule is checked by the database functions) ───────────

  static String _date(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)}';
  static String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Future<List<TransporterListing>> findAvailableTransporters({
    required VehicleCategory vehicle,
    required Place pickup,
    required Place destination,
    required DateTime pickupDate,
  }) =>
      serverCall(() async {
        final json = await _client.rpc<dynamic>('find_transporters', params: {
          'p_category': vehicle.id,
          'p_pickup_place': pickup.id,
          'p_destination_place': destination.id,
          'p_date': _date(pickupDate),
        });
        return jsonList(json).map(listingFromJson).toList();
      });

  @override
  Future<Booking> createBooking(NewBookingRequest r) async {
    final booking = await serverCall(() async {
      // Cargo, route and price are not sent: the server uses the ones it
      // stored with the quote.
      final json = await _client.rpc<dynamic>('create_booking', params: {
        'p_quote_id': r.fare.quoteId,
        'p_vehicle_id': r.listing.id,
        'p_pickup_date': _date(r.pickupDate),
        'p_pickup_time': '${_two(r.pickupHour)}:${_two(r.pickupMinute)}',
        'p_payment_method': r.paymentMethod.name,
      });
      return bookingFromJson(json as Json);
    });
    // Show it at once; the refresh then brings the full list up to date.
    _bookings = [booking, ..._bookings.where((b) => b.id != booking.id)];
    notifyListeners();
    _refreshQuietly();
    return booking;
  }

  /// Calls a server function, then shows the new state (or, if the server
  /// refused, the true current state).
  Future<void> _act(String function, Json params) async {
    try {
      await serverCall(() => _client.rpc<dynamic>(function, params: params));
    } catch (_) {
      _refreshQuietly();
      rethrow;
    }
    try {
      await refresh();
    } on BookingException catch (e) {
      // The action itself succeeded; Realtime or the next refresh catches up.
      debugPrint('Refresh failed: $e');
    }
  }

  @override
  Future<void> acceptBooking(String bookingId) =>
      _act('accept_booking', {'p_booking_id': bookingId});

  @override
  Future<void> rejectBooking(String bookingId, String reason) =>
      _act('reject_booking', {'p_booking_id': bookingId, 'p_reason': reason});

  @override
  Future<void> cancelBooking(String bookingId, String reason) =>
      _act('cancel_booking', {'p_booking_id': bookingId, 'p_reason': reason});

  @override
  Future<void> advanceTrip(
    String bookingId, {
    List<String> photoPaths = const [],
  }) async {
    final booking = bookingById(bookingId);
    if (booking == null) throw const BookingException('Booking not found.');
    final uploaded = <String>[];
    for (final local in photoPaths) {
      uploaded.add(await serverCall(() => _upload(bookingId, local)));
    }
    await _act('advance_trip', {
      'p_booking_id': bookingId,
      'p_from_status': booking.status.name,
      'p_photo_paths': uploaded,
    });
  }

  Future<String> _upload(String bookingId, String localPath) async {
    final extension = localPath.split('.').last.toLowerCase();
    final type = switch (extension) {
      'png' => 'png',
      'webp' => 'webp',
      'heic' => 'heic',
      _ => 'jpeg',
    };
    final path = '$bookingId/${IdGenerator.uuid()}.$type';
    await _client.storage.from(_bucket).upload(
          path,
          File(localPath),
          fileOptions: FileOptions(contentType: 'image/$type'),
        );
    return path;
  }
}
