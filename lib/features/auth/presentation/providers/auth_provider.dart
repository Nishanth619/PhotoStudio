import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/models/photographer.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

final photographerProvider = StateNotifierProvider<PhotographerNotifier, AsyncValue<Photographer?>>((ref) {
  return PhotographerNotifier(ref.watch(authRepositoryProvider));
});

class PhotographerNotifier extends StateNotifier<AsyncValue<Photographer?>> {
  final AuthRepository _repo;
  final Duration _initTimeout;

  PhotographerNotifier(
    this._repo, {
    Duration initTimeout = const Duration(seconds: 12),
  })  : _initTimeout = initTimeout,
        super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    try {
      if (!_repo.isAuthenticated) {
        state = const AsyncValue.data(null);
        return;
      }

      final userId = _repo.currentUserId;
      if (userId == null) {
        state = const AsyncValue.data(null);
        return;
      }

      final p = await _repo.getPhotographer(userId).timeout(_initTimeout);
      state = AsyncValue.data(p);
    } on TimeoutException {
      await _resetToSignedOutState();
    } catch (e, st) {
      await _resetToSignedOutState();
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> _resetToSignedOutState() async {
    try {
      await _repo.signOut();
    } catch (_) {
      // Best effort only. We still need to leave the loading state.
    }
    state = const AsyncValue.data(null);
  }

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncValue.loading();
    try {
      final p = await _repo.signIn(email: email, password: password);
      state = AsyncValue.data(p);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String studioName,
  }) async {
    state = const AsyncValue.loading();
    try {
      final p = await _repo.signUp(
        email: email, password: password,
        fullName: fullName, studioName: studioName,
      );
      state = AsyncValue.data(p);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AsyncValue.data(null);
  }

  void markSignedOut() {
    state = const AsyncValue.data(null);
  }

  Future<void> updateProfile(Photographer updated) async {
    try {
      final p = await _repo.updatePhotographer(updated);
      state = AsyncValue.data(p);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    await _repo.sendPasswordResetEmail(email);
  }

  Photographer? get photographer => state.valueOrNull;
}
