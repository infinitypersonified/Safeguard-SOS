import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseHelper {
  static final SupabaseClient _client = Supabase.instance.client;

  static SupabaseClient get client => _client;

  // Auth Methods
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String role,
  }) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
      data: {'role': role},
    );
  }

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  static Future<void> resendConfirmation(String email) async {
    await _client.auth.resend(
      type: OtpType.signup,
      email: email,
    );
  }

  static User? get currentUser => _client.auth.currentUser;

  static Stream<AuthState> get authState => _client.auth.onAuthStateChange;

  // Profile Methods
  static Future<Map<String, dynamic>?> getProfile(String userId) async {
    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return response;
  }

  static Future<void> createProfile(Map<String, dynamic> profile) async {
    await _client.from('profiles').insert(profile);
  }

  static Future<void> updateProfile(String userId, Map<String, dynamic> data) async {
    await _client
        .from('profiles')
        .update(data)
        .eq('id', userId);
  }

  // SOS Alert Methods
  static Future<void> createSOSAlert(Map<String, dynamic> alert) async {
    await _client.from('sos_alerts').insert(alert);
  }

  static Stream<List<Map<String, dynamic>>> watchSOSAlerts() {
    return _client
        .from('sos_alerts')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((maps) => maps.cast<Map<String, dynamic>>());
  }

  static Future<void> updateAlertStatus(String alertId, String status) async {
    await _client
        .from('sos_alerts')
        .update({'status': status})
        .eq('id', alertId);
  }

  // Location History
  static Future<void> updateLocation(String userId, Map<String, dynamic> location) async {
    await _client.from('location_history').insert({
      'user_id': userId,
      ...location,
    });
  }

  static Stream<List<Map<String, dynamic>>> watchUserLocation(String userId) {
    return _client
        .from('location_history')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(1)
        .map((maps) => maps.cast<Map<String, dynamic>>());
  }

  // Notifications - fixed using neq filter instead of or
  static Stream<List<Map<String, dynamic>>> watchNotifications(String userId) {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .neq('user_id', '')
        .order('created_at', ascending: false)
        .map((maps) => maps.cast<Map<String, dynamic>>());
  }

  static Future<void> createNotification(Map<String, dynamic> notification) async {
    await _client.from('notifications').insert(notification);
  }

  static Future<void> markNotificationRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  // Admin Methods
  static Future<List<Map<String, dynamic>>> getAllAlerts() async {
    final response = await _client
        .from('sos_alerts')
        .select()
        .order('created_at', ascending: false);
    return response;
  }

  static Future<List<Map<String, dynamic>>> getAlertHistory() async {
    final response = await _client
        .from('sos_alerts')
        .select()
        .eq('status', 'resolved')
        .order('created_at', ascending: false);
    return response;
  }

  static Future<int> getUnreadAlertCount() async {
    final response = await _client
        .from('sos_alerts')
        .select('id')
        .eq('status', 'pending');
    return response.length;
  }

  // Realtime Subscriptions using Supabase Flutter v2 API
  // Note: These methods return the channel for manual subscription management
  // The channel can be used with .on() to listen to changes
  static RealtimeChannel subscribeToAlerts() {
    return _client.channel('alerts');
  }

  static RealtimeChannel subscribeToNotifications(String userId) {
    return _client.channel('notifications_$userId');
  }
}
