import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  User? get currentUser => _supabase.auth.currentUser;

  Stream<AuthState> get userStream => _supabase.auth.onAuthStateChange;

  Future<User?> signInWithEmail(String email, String password) async {
    final response = await _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password.trim(),
    );
    return response.user;
  }

  Future<User?> signUpWithEmail(String email, String password) async {
    final response = await _supabase.auth.signUp(
      email: email.trim(),
      password: password.trim(),
    );
    return response.user;
  }

  Future<User?> signInAnonymously() async {
    // Supabase doesn't have anonymous auth like Firebase
    // We'll create a temporary user instead
    final randomId = DateTime.now().millisecondsSinceEpoch.toString();
    final response = await _supabase.auth.signUp(
      email: 'guest_$randomId@temp.local',
      password: 'temp_password_$randomId',
    );
    return response.user;
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }
}