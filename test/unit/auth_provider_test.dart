import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_workflow_app/features/auth/data/repositories/auth_repository.dart';
import 'package:photo_workflow_app/features/auth/domain/models/photographer.dart';
import 'package:photo_workflow_app/features/auth/presentation/providers/auth_provider.dart';

class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository({
    required this.authenticated,
    this.userId,
    this.getPhotographerHandler,
  });

  final bool authenticated;
  final String? userId;
  final Future<Photographer> Function(String userId)? getPhotographerHandler;
  int signOutCalls = 0;

  @override
  bool get isAuthenticated => authenticated;

  @override
  String? get currentUserId => userId;

  @override
  Future<Photographer> getPhotographer(String userId) {
    return getPhotographerHandler!(userId);
  }

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
  }
}

void main() {
  group('PhotographerNotifier', () {
    test('resolves to null immediately when not authenticated', () async {
      final repo = FakeAuthRepository(authenticated: false);
      final notifier = PhotographerNotifier(
        repo,
        initTimeout: const Duration(milliseconds: 50),
      );

      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(notifier.state, const AsyncData<Photographer?>(null));
    });

    test('falls back out of loading when startup profile fetch times out', () async {
      final completer = Completer<Photographer>();
      final repo = FakeAuthRepository(
        authenticated: true,
        userId: 'user-1',
        getPhotographerHandler: (_) => completer.future,
      );

      final notifier = PhotographerNotifier(
        repo,
        initTimeout: const Duration(milliseconds: 50),
      );

      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(notifier.state, const AsyncData<Photographer?>(null));
      expect(repo.signOutCalls, 1);
    });
  });
}
