import 'package:flutter/foundation.dart';
import 'package:safeguard/core/utils/supabase_helper.dart';
import 'package:safeguard/features/auth/data/models/user_model.dart';

class AuthException implements Exception {
  final String message;
  final String? code;
  final AuthErrorType type;

  AuthException({
    required this.message,
    this.code,
    required this.type,
  });

  @override
  String toString() => message;
}

enum AuthErrorType {
  emailNotConfirmed,
  invalidCredentials,
  userNotFound,
  weakPassword,
  emailAlreadyInUse,
  networkError,
  unknown,
}

class AuthRepository {
  Future<UserModel> signUp({
    required String email,
    required String password,
    required String role,
  }) async {
    final response = await SupabaseHelper.signUp(
      email: email,
      password: password,
      role: role,
    );

    if (response.user == null) {
      throw Exception('Failed to create user: No user returned from Supabase Auth');
    }

    final userId = response.user!.id;
    final userEmail = response.user!.email!;

    debugPrint('Sign up successful - User ID: $userId, Email: $userEmail, Role: $role');

    // Wait for any DB triggers
    await Future.delayed(const Duration(milliseconds: 1000));

    // Check if profile was created by trigger, if not create manually
    try {
      final existingProfile = await SupabaseHelper.getProfile(userId);

      if (existingProfile != null) {
        debugPrint('Profile already exists (created by trigger)');
        // Ensure role is correct
        if (existingProfile['role'] != role) {
          await SupabaseHelper.updateProfile(userId, {
            'role': role,
            'updated_at': DateTime.now().toIso8601String(),
          });
        }
      } else {
        debugPrint('Creating profile manually for user: $userId');
        await SupabaseHelper.createProfile({
          'id': userId,
          'email': userEmail,
          'role': role,
          'created_at': DateTime.now().toIso8601String(),
        });
        debugPrint('Profile created successfully!');
      }
    } catch (e) {
      debugPrint('Profile creation error: $e');
      // Retry once
      try {
        await Future.delayed(const Duration(milliseconds: 500));
        final check = await SupabaseHelper.getProfile(userId);
        if (check == null) {
          await SupabaseHelper.createProfile({
            'id': userId,
            'email': userEmail,
            'role': role,
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      } catch (retryError) {
        debugPrint('Profile creation retry error: $retryError');
      }
    }

    return UserModel(
      id: userId,
      email: userEmail,
      role: role == 'admin' ? UserRole.admin : UserRole.student,
      createdAt: DateTime.now(),
    );
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await SupabaseHelper.signIn(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw AuthException(
          message: 'Failed to sign in. Please check your credentials.',
          type: AuthErrorType.invalidCredentials,
        );
      }

      final profile = await SupabaseHelper.getProfile(response.user!.id);
      if (profile != null) {
        return UserModel.fromJson(profile);
      }

      final metadata = response.user!.userMetadata;
      return UserModel(
        id: response.user!.id,
        email: response.user!.email!,
        role: metadata?['role'] == 'admin' ? UserRole.admin : UserRole.student,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      final errorString = e.toString().toLowerCase();

      if (errorString.contains('email_not_confirmed')) {
        throw AuthException(
          message: 'Please verify your email address. Check your inbox for a confirmation link.',
          code: 'email_not_confirmed',
          type: AuthErrorType.emailNotConfirmed,
        );
      }
      if (errorString.contains('invalid login credentials') ||
          errorString.contains('invalid_credentials')) {
        throw AuthException(
          message: 'Invalid email or password. Please try again.',
          code: 'invalid_credentials',
          type: AuthErrorType.invalidCredentials,
        );
      }
      if (errorString.contains('user not found') ||
          errorString.contains('user_not_found')) {
        throw AuthException(
          message: 'No account found with this email address.',
          code: 'user_not_found',
          type: AuthErrorType.userNotFound,
        );
      }
      if (errorString.contains('network') || errorString.contains('connection')) {
        throw AuthException(
          message: 'Network error. Please check your internet connection.',
          type: AuthErrorType.networkError,
        );
      }

      rethrow;
    }
  }

  Future<bool> resendConfirmationEmail(String email) async {
    try {
      await SupabaseHelper.resendConfirmation(email);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> signOut() async {
    await SupabaseHelper.signOut();
  }

  UserModel? get currentUser {
    final user = SupabaseHelper.currentUser;
    if (user == null) return null;
    return UserModel(
      id: user.id,
      email: user.email ?? '',
      role: user.userMetadata?['role'] == 'admin' ? UserRole.admin : UserRole.student,
    );
  }

  Stream<UserModel?> get authStateChanges {
    return SupabaseHelper.authState.map((event) {
      if (event.session == null) return null;
      final user = event.session!.user;
      return UserModel(
        id: user.id,
        email: user.email ?? '',
        role: user.userMetadata?['role'] == 'admin' ? UserRole.admin : UserRole.student,
      );
    });
  }

  Future<void> updateProfile(String userId, Map<String, dynamic> data) async {
    await SupabaseHelper.updateProfile(userId, data);
  }

  Future<UserModel?> getProfile(String userId) async {
    final profile = await SupabaseHelper.getProfile(userId);
    if (profile == null) return null;
    return UserModel.fromJson(profile);
  }

  Future<void> createProfile(UserModel user) async {
    // Strip nulls and DateTime objects — only send serializable data
    final json = {
      'id': user.id,
      'email': user.email,
      'role': user.role == UserRole.admin ? 'admin' : 'student',
      'created_at': DateTime.now().toIso8601String(),
    };
    await SupabaseHelper.createProfile(json);
  }
}