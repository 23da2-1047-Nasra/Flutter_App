import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/auth_constants.dart';
import '../utils/constants.dart';
import 'firebase_service.dart';

class AuthService extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  GoogleSignIn? _googleSignIn;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  GoogleSignIn get _google {
    _googleSignIn ??= GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: AuthConstants.googleWebClientId,
    );
    return _googleSignIn!;
  }

  AuthService() {
    _user = _firebaseService.currentUser;
    _firebaseService.authStateChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  Future<UserCredential> _signInWithProviderSafe(AuthProvider provider) async {
    if (kIsWeb) {
      return _firebaseService.auth.signInWithPopup(provider);
    }
    return _firebaseService.auth.signInWithProvider(provider);
  }

  String _friendlyMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'account-exists-with-different-credential':
          return 'An account already exists with this email using a different sign-in method.';
        case 'invalid-credential':
          return 'Sign-in credentials are invalid or expired. Please try again.';
        case 'operation-not-allowed':
          return 'This sign-in method is not enabled in Firebase Authentication.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
          return 'Sign-in was cancelled.';
        case 'network-request-failed':
          return 'Network error. Check your connection and try again.';
        default:
          return error.message ?? 'Authentication failed. Please try again.';
      }
    }
    if (error is PlatformException) {
      if (error.code == 'sign_in_canceled' ||
          error.code == 'CANCELED' ||
          error.message?.toLowerCase().contains('cancel') == true) {
        return 'Sign-in was cancelled.';
      }
      return error.message ?? 'Sign-in failed on this device.';
    }
    return error.toString();
  }

  Future<void> ensureUserProfile(
    User user, {
    String? fullNameOverride,
    String? usernameOverride,
    String? phoneOverride,
  }) async {
    final ref = _firebaseService.firestore.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;

    final email = user.email ?? '';
    final name =
        fullNameOverride ??
        user.displayName ??
        (email.isNotEmpty ? email.split('@').first : 'User');
    var uname = (usernameOverride ?? name)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    if (uname.isEmpty) uname = 'user_${user.uid.substring(0, 6)}';
    final publicId =
        (10000 + (email.isEmpty ? user.uid : email).hashCode.abs() % 90000)
            .toString();

    await ref.set({
      'name': name,
      'fullName': name,
      'email': email,
      'username': uname,
      'publicUserId': publicId,
      'profilePictureUrl': user.photoURL ?? '',
      'phone': phoneOverride ?? '',
      'gender': '',
      'dateOfBirth': null,
      'accountClosed': false,
      'defaultAddress': '',
      'selectedPaymentMethod': 'cash_on_delivery',
      'selectedCardId': '',
      'notificationsEnabled': true,
      'accountPrivacyAnalytics': true,
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      UserCredential result = await _firebaseService.auth
          .signInWithEmailAndPassword(email: email, password: password);
      _user = result.user;
      if (result.user != null) {
        await ensureUserProfile(result.user!);
      }
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_friendlyMessage(e));
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String username,
    required String phone,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      UserCredential result = await _firebaseService.auth
          .createUserWithEmailAndPassword(email: email, password: password);

      if (result.user != null) {
        final fullName = '$firstName $lastName'.trim();
        await result.user!.updateDisplayName(fullName);
        var uname = username
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9_]'), '_')
            .replaceAll(RegExp(r'_+'), '_');
        if (uname.isEmpty) uname = 'user_${result.user!.uid.substring(0, 6)}';
        await ensureUserProfile(
          result.user!,
          fullNameOverride: fullName,
          usernameOverride: uname,
          phoneOverride: phone,
        );
      }

      _user = result.user;
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_friendlyMessage(e));
      _setLoading(false);
      return false;
    }
  }

  /// Opens the device Google account picker, then signs in with Firebase.
  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _clearError();
    try {
      late final UserCredential cred;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.addScope('email');
        provider.addScope('profile');
        cred = await _firebaseService.auth.signInWithPopup(provider);
      } else {
        // `signIn()` shows all Google accounts on the device for the user to pick.
        final account = await _google.signIn();
        if (account == null) {
          _setLoading(false);
          return false;
        }

        final auth = await account.authentication;
        final idToken = auth.idToken;
        if (idToken == null || idToken.isEmpty) {
          _setError(
            'Could not verify Google account. Ensure Google Sign-In is enabled in Firebase and SHA-1 is added for Android.',
          );
          _setLoading(false);
          return false;
        }

        final credential = GoogleAuthProvider.credential(
          idToken: idToken,
          accessToken: auth.accessToken,
        );
        cred = await _firebaseService.auth.signInWithCredential(credential);
      }
      if (cred.user != null) await ensureUserProfile(cred.user!);
      _user = cred.user;
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(_friendlyMessage(e));
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signInWithFacebook() async {
    _setLoading(true);
    _clearError();
    try {
      late final UserCredential cred;
      if (kIsWeb) {
        final provider = FacebookAuthProvider();
        provider.addScope('email');
        provider.addScope('public_profile');
        cred = await _firebaseService.auth.signInWithPopup(provider);
      } else {
        final result = await FacebookAuth.instance.login(
          permissions: ['email', 'public_profile'],
        );
        if (result.status != LoginStatus.success) {
          _setError(result.message ?? 'Facebook sign-in was not completed');
          _setLoading(false);
          return false;
        }
        final accessToken = result.accessToken;
        if (accessToken == null) {
          _setError('Facebook did not return an access token');
          _setLoading(false);
          return false;
        }
        final credential = FacebookAuthProvider.credential(
          accessToken.tokenString,
        );
        cred = await _firebaseService.auth.signInWithCredential(credential);
      }
      if (cred.user != null) await ensureUserProfile(cred.user!);
      _user = cred.user;
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(_friendlyMessage(e));
      _setLoading(false);
      return false;
    }
  }

  /// GitHub OAuth via Firebase — browser sheet on mobile, popup on web.
  Future<bool> signInWithGitHub() async {
    _setLoading(true);
    _clearError();
    try {
      final githubProvider = GithubAuthProvider();
      githubProvider.addScope('read:user');
      githubProvider.addScope('user:email');
      githubProvider.setCustomParameters({'allow_signup': 'true'});

      final cred = await _signInWithProviderSafe(githubProvider);
      if (cred.user != null) await ensureUserProfile(cred.user!);
      _user = cred.user;
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(_friendlyMessage(e));
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signInWithApple() async {
    _setLoading(true);
    _clearError();
    try {
      final appleProvider = OAuthProvider('apple.com');
      appleProvider.addScope('email');
      appleProvider.addScope('name');
      final cred = await _signInWithProviderSafe(appleProvider);
      if (cred.user != null) await ensureUserProfile(cred.user!);
      _user = cred.user;
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(_friendlyMessage(e));
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signInWithLinkedIn() async {
    _setLoading(true);
    _clearError();
    try {
      final provider = OAuthProvider(Constants.linkedinOidcProviderId);
      provider.addScope('openid');
      provider.addScope('profile');
      provider.addScope('email');
      final cred = await _signInWithProviderSafe(provider);
      if (cred.user != null) await ensureUserProfile(cred.user!);
      _user = cred.user;
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(
        'LinkedIn needs an OIDC provider in Firebase (${Constants.linkedinOidcProviderId}). ${_friendlyMessage(e)}',
      );
      _setLoading(false);
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(Constants.loginRememberEmailKey);
    } catch (_) {}
    try {
      await FacebookAuth.instance.logOut();
    } catch (_) {}
    try {
      await _google.signOut();
    } catch (_) {}
    await _firebaseService.auth.signOut();
    _user = null;
    notifyListeners();
  }

  Future<void> resetPassword(String email) async {
    _setLoading(true);
    _clearError();

    try {
      await _firebaseService.auth.sendPasswordResetEmail(email: email);
      _setLoading(false);
    } on FirebaseAuthException catch (e) {
      _setError(_friendlyMessage(e));
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  String get userFirstName {
    if (_user == null) return 'Guest';
    final displayName = _user!.displayName;
    if (displayName == null || displayName.isEmpty) {
      return _user!.email?.split('@').first ?? 'Guest';
    }
    return displayName.split(' ').first;
  }

  String get userDisplayName {
    if (_user == null) return 'Guest';
    final displayName = _user!.displayName;
    if (displayName != null && displayName.trim().isNotEmpty) {
      return displayName.trim();
    }
    return _user!.email?.split('@').first ?? 'Guest';
  }
}
