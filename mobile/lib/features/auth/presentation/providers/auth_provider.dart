import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/constants/api_endpoints.dart';

/// Emits the current Firebase [User] or null when signed out.
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

/// Google sign-in action provider
final authActionsProvider = Provider<AuthActions>((ref) {
  return AuthActions(ref.watch(dioProvider));
});

class AuthActions {
  final Dio _dio;
  AuthActions(this._dio);

  Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    final credential =
        await FirebaseAuth.instance.signInWithProvider(provider);

    // Register / upsert with our backend
    final user = credential.user!;
    await _dio.post(ApiEndpoints.register, data: {
      'firebaseUid': user.uid,
      'email': user.email,
      'displayName': user.displayName,
    });
  }

  Future<void> signOut() => FirebaseAuth.instance.signOut();

  Future<void> deleteAccount() async {
    await _dio.delete(ApiEndpoints.deleteMe);
    await FirebaseAuth.instance.currentUser?.delete();
    await FirebaseAuth.instance.signOut();
  }
}
