import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

// Unit tests for AuthRepository
// Run: flutter test test/unit/auth_repository_test.dart

void main() {
  group('AuthRepository', () {
    test('signIn returns Photographer on success', () async {
      // TODO: Mock Supabase client and test signIn
      expect(true, isTrue); // placeholder
    });

    test('signUp creates photographer profile', () async {
      // TODO: Mock Supabase and verify profile insert
      expect(true, isTrue);
    });

    test('signOut clears session', () async {
      // TODO: Verify session cleared after signOut
      expect(true, isTrue);
    });
  });
}
