import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exceptions.dart' as app_exceptions;
import '../../../../core/services/supabase_service.dart';
import '../../domain/models/photographer.dart';

class AuthRepository {
  SupabaseClient get _client => SupabaseService.client;

  Future<Photographer> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email, password: password,
      );
      if (response.user == null) {
        throw const app_exceptions.AuthException('Sign in failed');
      }
      return await getPhotographer(response.user!.id);
    } on app_exceptions.AuthException {
      rethrow;
    } catch (e) {
      throw app_exceptions.AuthException('Sign in failed: $e');
    }
  }

  Future<Photographer> signUp({
    required String email,
    required String password,
    required String fullName,
    required String studioName,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email, password: password,
      );
      if (response.user == null) {
        throw const app_exceptions.AuthException('Registration failed');
      }

      final photographer = Photographer(
        id:        response.user!.id,
        fullName:  fullName,
        studioName: studioName,
        createdAt: DateTime.now(),
      );

      await _client.from(AppConstants.photographersTable).insert(photographer.toMap());
      return photographer;
    } on app_exceptions.AuthException {
      rethrow;
    } catch (e) {
      throw app_exceptions.AuthException('Registration failed: $e');
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
    } catch (e) {
      throw app_exceptions.AuthException('Failed to send reset email: $e');
    }
  }

  Future<Photographer> getPhotographer(String userId) async {
    try {
      final data = await _client
          .from(AppConstants.photographersTable)
          .select()
          .eq('id', userId)
          .single();
      return Photographer.fromMap(data);
    } catch (e) {
      throw app_exceptions.DatabaseException('Failed to load profile: $e');
    }
  }

  Future<Photographer> updatePhotographer(Photographer photographer) async {
    try {
      final data = await _client
          .from(AppConstants.photographersTable)
          .update(photographer.toMap())
          .eq('id', photographer.id)
          .select()
          .single();
      return Photographer.fromMap(data);
    } catch (e) {
      throw app_exceptions.DatabaseException('Failed to update profile: $e');
    }
  }

  Photographer? get currentPhotographerFromCache => null;
  User? get currentUser => SupabaseService.currentUser;
  String? get currentUserId => SupabaseService.currentUserId;
  bool get isAuthenticated => SupabaseService.isAuthenticated;
  Stream<AuthState> get authStateChanges => SupabaseService.authStateChanges;
}
