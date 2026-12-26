import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/app_colors.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  bool _initialized = false;
  bool _listenersAttached = false;
  String? _lastSyncedToken;
  String? _lastSyncedUserId;

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> init() async {
    if (_initialized) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp().timeout(const Duration(seconds: 10));
      }
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      _initialized = true;
      _attachListeners();
    } catch (_) {
      // Aplikasi tetap berjalan meski perangkat tanpa Google Play Services
    }
  }

  void _attachListeners() {
    if (_listenersAttached) return;
    _listenersAttached = true;

    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      _upsertToken(token, force: true);
    });

    FirebaseMessaging.onMessage.listen((message) {
      _showBannerFromMessage(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _showBannerFromMessage(message, durationSeconds: 6);
    });
  }

  Future<void> syncToken() async {
    if (!_initialized) return;
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;

      await FirebaseMessaging.instance
          .requestPermission(alert: true, badge: true, sound: true)
          .timeout(const Duration(seconds: 10));

      final token = await FirebaseMessaging.instance
          .getToken()
          .timeout(const Duration(seconds: 10));
      if (token != null && token.trim().isNotEmpty) {
        await _upsertToken(token.trim());
      }

      final initial = await FirebaseMessaging.instance
          .getInitialMessage()
          .timeout(const Duration(seconds: 5));
      if (initial != null) {
        _showBannerFromMessage(initial, durationSeconds: 6);
      }
    } catch (_) {}
  }

  Future<void> _upsertToken(String token, {bool force = false}) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    if (!force && _lastSyncedToken == token && _lastSyncedUserId == user.id) {
      return;
    }
    try {
      await _client
          .rpc(
            'upsert_fcm_token',
            params: {'p_token': token, 'p_platform': 'android'},
          )
          .timeout(const Duration(seconds: 10));
      _lastSyncedToken = token;
      _lastSyncedUserId = user.id;
    } catch (_) {}
  }

  Future<void> unregisterToken() async {
    final fallbackToken = _lastSyncedToken;
    _lastSyncedToken = null;
    _lastSyncedUserId = null;
    if (!_initialized) return;
    try {
      final token = fallbackToken ??
          await FirebaseMessaging.instance
              .getToken()
              .timeout(const Duration(seconds: 5));
      if (token == null || token.trim().isEmpty) return;
      await _client
          .rpc('delete_fcm_token', params: {'p_token': token.trim()})
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  void _showBannerFromMessage(
    RemoteMessage message, {
    int durationSeconds = 5,
  }) {
    final title = (message.notification?.title ??
            message.data['title']?.toString() ??
            'SANAD')
        .trim();
    final body = (message.notification?.body ??
            message.data['body']?.toString() ??
            '')
        .trim();
    if (body.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final messenger = scaffoldMessengerKey.currentState;
      if (messenger == null) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.indigoDark,
          duration: Duration(seconds: durationSeconds),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xEBFFFFFF),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
