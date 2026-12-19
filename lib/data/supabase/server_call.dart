import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/booking_service.dart';

/// Runs a server request and turns any failure into a [BookingException]
/// with a message that can be shown to the user.
Future<T> serverCall<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on BookingException {
    rethrow;
  } on PostgrestException catch (e) {
    // P0001 = our own "raise exception" messages, written for users.
    if (e.code == 'P0001') throw BookingException(e.message);
    debugPrint('Server error ${e.code}: ${e.message}');
    throw const BookingException(
      'Something went wrong on the server. Please try again.',
    );
  } on StorageException catch (e) {
    debugPrint('Photo error: ${e.message}');
    throw const BookingException(
      'The photo could not be uploaded. Please try again.',
    );
  } catch (e) {
    debugPrint('Connection error: $e');
    throw const BookingException(
      'Could not reach the server. Check your internet connection.',
    );
  }
}
