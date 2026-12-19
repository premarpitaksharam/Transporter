import 'package:flutter/foundation.dart';

import '../data/models/app_user.dart';

/// Remembers who is signed in. Screens that listen to it rebuild when the
/// user logs in or out.
///
/// This is kept in memory. With Supabase, the login itself is saved on the
/// phone and the splash screen restores it when the app starts.
class SessionController extends ChangeNotifier {
  AppUser? _user;
  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;

  void signIn(AppUser user) {
    _user = user;
    notifyListeners();
  }

  void signOut() {
    _user = null;
    notifyListeners();
  }
}
