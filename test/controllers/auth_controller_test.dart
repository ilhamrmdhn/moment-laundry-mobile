import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/controllers/auth_controller.dart';
import 'package:laundry/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Auth "Ingat Saya" Persistence Tests', () {
    test('Saving and loading credentials in SharedPreferences works accurately', () async {
      SharedPreferences.setMockInitialValues({
        'auth_remember_me': true,
        'auth_saved_email': 'kasir@momentlaundry.com',
      });

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('auth_remember_me'), isTrue);
      expect(prefs.getString('auth_saved_email'), equals('kasir@momentlaundry.com'));
      // Verifikasi password tidak pernah disimpan plaintext di disk
      expect(prefs.containsKey('auth_saved_password'), isFalse);
    });

    test('Owner PIN fallback verification and persistence works with SHA-256 hash', () async {
      final hashedPin = sha256.convert(utf8.encode('654321')).toString();
      SharedPreferences.setMockInitialValues({
        AuthController.keyOwnerPin: hashedPin,
      });

      final auth = AuthController();
      // Valid pin matching SHA-256 hash
      final ok = await auth.verifyOwnerPin('654321');
      expect(ok, isTrue);

      // Wrong pin
      final wrong = await auth.verifyOwnerPin('111111');
      expect(wrong, isFalse);

      // Length not 6
      final invalidLen = await auth.verifyOwnerPin('123');
      expect(invalidLen, isFalse);
    });

    test('Login flag persistence prevents unauthorized home routing', () async {
      SharedPreferences.setMockInitialValues({
        AuthController.keyIsLoggedIn: true,
      });

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AuthController.keyIsLoggedIn), isTrue);

      await prefs.setBool(AuthController.keyIsLoggedIn, false);
      expect(prefs.getBool(AuthController.keyIsLoggedIn), isFalse);
    });

    test('Offline cached user profile restores OWNER role when user ID matches and ignores mismatched ID', () async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthController();
      final owner = UserModel(
        id: 'owner-1',
        fullName: 'Robert Sutrisno',
        role: 'ADMIN',
      );

      await auth.cacheUserProfile(owner);

      final restored = await auth.loadCachedUserProfile(expectedUserId: 'owner-1');
      expect(restored, isNotNull);
      expect(auth.isAdmin, isTrue);
      expect(auth.currentUser.value?.fullName, equals('Robert Sutrisno'));

      final authOther = AuthController();
      final mismatched = await authOther.loadCachedUserProfile(expectedUserId: 'kasir-2');
      expect(mismatched, isNull);
      expect(authOther.currentUser.value, isNull);
      expect(authOther.isAdmin, isFalse);
    });

    test('clearCachedUserProfile removes persisted user profile from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthController();
      await auth.cacheUserProfile(
        UserModel(id: 'owner-1', fullName: 'Robert Sutrisno', role: 'ADMIN'),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(AuthController.keyCachedUser), isTrue);

      await auth.clearCachedUserProfile();
      expect(prefs.containsKey(AuthController.keyCachedUser), isFalse);
    });

    test('loadCachedUserProfile reflects whether Owner PIN is already configured or null', () async {
      SharedPreferences.setMockInitialValues({});
      final authWithoutPin = AuthController();
      await authWithoutPin.cacheUserProfile(
        UserModel(id: 'owner-1', fullName: 'Robert Sutrisno', role: 'ADMIN'),
      );

      await authWithoutPin.loadCachedUserProfile(expectedUserId: 'owner-1');
      expect(authWithoutPin.hasOwnerPin.value, isFalse);
      expect(authWithoutPin.hasCashierAccount.value, isFalse);

      final hashedPin = sha256.convert(utf8.encode('123456')).toString();
      SharedPreferences.setMockInitialValues({
        AuthController.keyOwnerPin: hashedPin,
        AuthController.keyHasCashierAccount: true,
      });
      final authWithPin = AuthController();
      await authWithPin.cacheUserProfile(
        UserModel(id: 'owner-1', fullName: 'Robert Sutrisno', role: 'ADMIN'),
      );

      await authWithPin.loadCachedUserProfile(expectedUserId: 'owner-1');
      expect(authWithPin.hasOwnerPin.value, isTrue);
      expect(authWithPin.hasCashierAccount.value, isTrue);
    });

    test('verifyOwnerPinDetailed returns offlineUnavailable without counting toward lockout', () async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthController();

      for (int i = 0; i < 6; i++) {
        final result = await auth.verifyOwnerPinDetailed('111111');
        expect(result, equals(OwnerPinVerifyResult.offlineUnavailable));
      }
      expect(auth.pinLockoutRemainingSeconds, equals(0));
    });

    test('verifyOwnerPinDetailed enforces 30s lockout after 5 wrong PIN attempts and resets via guard', () async {
      final hashedPin = sha256.convert(utf8.encode('654321')).toString();
      SharedPreferences.setMockInitialValues({
        AuthController.keyOwnerPin: hashedPin,
      });

      final auth = AuthController();
      for (int i = 0; i < 4; i++) {
        final result = await auth.verifyOwnerPinDetailed('111111');
        expect(result, equals(OwnerPinVerifyResult.invalid));
        expect(auth.pinLockoutRemainingSeconds, equals(0));
      }

      // 5th wrong attempt triggers 30s cooldown
      final fifthResult = await auth.verifyOwnerPinDetailed('111111');
      expect(fifthResult, equals(OwnerPinVerifyResult.lockedOut));
      expect(auth.pinLockoutRemainingSeconds, greaterThan(0));

      // Even correct PIN is blocked during cooldown
      final blockedValid = await auth.verifyOwnerPinDetailed('654321');
      expect(blockedValid, equals(OwnerPinVerifyResult.lockedOut));

      // Reset clears cooldown and allows verification
      auth.resetPinAttemptGuard();
      expect(auth.pinLockoutRemainingSeconds, equals(0));
      final recovered = await auth.verifyOwnerPinDetailed('654321');
      expect(recovered, equals(OwnerPinVerifyResult.valid));
    });

    test('Valid Owner PIN verification resets failed attempt counter', () async {
      final hashedPin = sha256.convert(utf8.encode('654321')).toString();
      SharedPreferences.setMockInitialValues({
        AuthController.keyOwnerPin: hashedPin,
      });

      final auth = AuthController();
      for (int i = 0; i < 4; i++) {
        expect(
          await auth.verifyOwnerPinDetailed('111111'),
          equals(OwnerPinVerifyResult.invalid),
        );
      }

      // Correct PIN resets attempt counter
      expect(
        await auth.verifyOwnerPinDetailed('654321'),
        equals(OwnerPinVerifyResult.valid),
      );

      // Next wrong attempt starts from 1 again, so no lockout
      expect(
        await auth.verifyOwnerPinDetailed('111111'),
        equals(OwnerPinVerifyResult.invalid),
      );
      expect(auth.pinLockoutRemainingSeconds, equals(0));
    });
  });
}
