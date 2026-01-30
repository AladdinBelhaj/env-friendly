import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  User? get currentUser => _supabase.auth.currentUser;

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    int? age,
  }) async {
    // 1. TRIM input to prevent hidden whitespace issues during signup
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();
    final trimmedFullName = fullName.trim();

    // 2. BEST PRACTICE: Pass full_name as user metadata during sign up
    // This helps if you have database triggers relying on this data.
    final response = await _supabase.auth.signUp(
      email: trimmedEmail,
      password: trimmedPassword,
      data: {'full_name': trimmedFullName},
    );

    if (response.user != null) {
      int retries = 3;
      while (retries > 0) {
        try {
          // Use trimmedFullName for the profile insert
          await _supabase.from('user_profiles').insert({
            'id': response.user!.id,
            'full_name': trimmedFullName,
            'age': age,
          });
          break;
        } catch (e) {
          retries--;
          if (retries == 0) rethrow;
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
    }

    return response;
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    // FIX: TRIM input to prevent the "Invalid login credentials" error from hidden whitespace
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();

    return await _supabase.auth.signInWithPassword(
      email: trimmedEmail,
      password: trimmedPassword,
    );
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    final userId = currentUser?.id;
    if (userId == null) return null;

    final response = await _supabase
        .from('user_profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    return response;
  }
}