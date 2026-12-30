import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns raw backend/network errors into messages a user can act on.
/// Raw exception text (socket errors, URLs, stack details) must never
/// reach the UI.
String friendlyErrorMessage(Object error) {
  if (error is SocketException ||
      error is http.ClientException ||
      error is TimeoutException) {
    return 'No internet connection. Check your connection and try again.';
  }
  if (error is AuthException) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (message.contains('already registered') ||
        message.contains('already exists')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (message.contains('email not confirmed')) {
      return 'Please confirm your email first, then sign in.';
    }
    if (message.contains('password should be')) {
      return 'Password is too weak. Use at least 6 characters.';
    }
    if (message.contains('rate limit') || message.contains('too many')) {
      return 'Too many attempts. Wait a minute and try again.';
    }
    return 'Something went wrong. Please try again.';
  }
  if (error is PostgrestException) {
    return 'Could not load data from the server. Please try again.';
  }
  return 'Something went wrong. Please try again.';
}
