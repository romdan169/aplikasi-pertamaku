import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/app_colors.dart';

class NotificationPermissionStatus {
  const NotificationPermissionStatus({
    required this.appEnabled,
    required this.channelEnabled,
    this.known = true,
  });

  final bool appEnabled;
  final bool channelEnabled;
  final bool known;

  bool get isFullyEnabled => appEnabled && channelEnabled;

  static const unknown = NotificationPermissionStatus(
    appEnabled: true,
    channelEnabled: true,
    known: false,
  );

  String get title {
    if (!known) return 'Status Notifikasi';
    if (!appEnabled) return 'Izin Notifikasi Nonaktif';
    if (!channelEnabled) return 'Channel Notifikasi Dibisukan';
    return 'Notifikasi Aktif';
  }

  String get description {
    if (!known) return 'Periksa izin notifikasi dan baterai di pengaturan HP.';
    if (!appEnabled) {
      return 'Aktifkan izin notifikasi agar info tagihan, Daftar Kuliah, dan surat langsung masuk.';
    }
    if (!channelEnabled) {
      return 'Channel "Notifikasi SANAD" sedang dibisukan. Buka pengaturan untuk mengaktifkannya.';
    }
    return 'Izin aktif. Jika notif sering telat, atur baterai SANAD ke Tidak dibatasi.';
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

class FcmService with WidgetsBindingObserver {
  FcmService._();
  static final FcmService instance = FcmService._();

  static const MethodChannel _platformChannel =
      MethodChannel('com.romdan.aplikasi_pertamaku/notifications');

  static const Set<String> _routableTypes = {
    'pengumuman',
    'tagihan',
    'pembayaran',
    'krs',
    'surat',
  };

  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  final ValueNotifier<NotificationPermissionStatus> permissionStatus =
      ValueNotifier<NotificationPermissionStatus>(
    NotificationPermissionStatus.unknown,
  );

  bool _firebaseReady = false;
  bool _listenersAttached = false;
  bool _observerAttached = false;
  bool _initialMessageChecked = false;
  bool _syncing = false;

  String? _lastSyncedToken;
  String? _lastSyncedUserId;
  bool? _lastSyncedEnabled;
  DateTime? _lastSyncedAt;

  void Function(Map<String, dynamic> data)? _onNotificationTap;
  Map<String, dynamic>? _pendingTapData;

  SupabaseClient get _client => Supabase.instance.client;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    _attachObserver();
    if (_firebaseReady) {
      unawaited(refreshNotificationState());
      return;
    }
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp().timeout(const Duration(seconds: 10));
      }
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      _firebaseReady = true;
      _attachListeners();
      await _checkInitialMessage();
    } catch (_) {
      // Aplikasi tetap berjalan meski perangkat tanpa Google Play Services
    }
    unawaited(refreshNotificationState());
  }

  void _attachObserver() {
    if (_observerAttached) return;
    _observerAttached = true;
    WidgetsBinding.instance.addObserver(this);
  }

  void _attachListeners() {
    if (_listenersAttached) return;
    _listenersAttached = true;

    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      unawaited(_upsertToken(token, force: true));
    });

    FirebaseMessaging.onMessage.listen((message) {
      _showBannerFromMessage(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _dispatchOrQueueTap(Map<String, dynamic>.from(message.data));
    });
  }

  Future<void> _checkInitialMessage() async {
    if (!_firebaseReady || _initialMessageChecked) return;
    _initialMessageChecked = true;
    try {
      final initial = await FirebaseMessaging.instance
          .getInitialMessage()
          .timeout(const Duration(seconds: 5));
      if (initial != null) {
        _dispatchOrQueueTap(Map<String, dynamic>.from(initial.data));
      }
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_onAppResumed());
    }
  }

  Future<void> _onAppResumed() async {
    await refreshNotificationState();
    if (!_syncing && _client.auth.currentUser != null) {
      await syncToken(requestPermission: false);
    }
  }

  void registerNotificationHandler(
    void Function(Map<String, dynamic> data) handler,
  ) {
    _onNotificationTap = handler;
    final pending = _pendingTapData;
    if (pending != null) {
      _pendingTapData = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onNotificationTap?.call(pending);
      });
    }
  }

  void unregisterNotificationHandler(
    void Function(Map<String, dynamic> data) handler,
  ) {
    if (_onNotificationTap == handler) {
      _onNotificationTap = null;
    }
  }

  bool _isRoutableData(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString().trim().toLowerCase();
    return _routableTypes.contains(type);
  }

  void _dispatchOrQueueTap(Map<String, dynamic> data) {
    if (!_isRoutableData(data)) return;
    final handler = _onNotificationTap;
    if (handler == null) {
      _pendingTapData = data;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onNotificationTap?.call(data);
    });
  }

  Future<NotificationPermissionStatus> refreshNotificationState() async {
    if (!_isAndroid) {
      return permissionStatus.value;
    }
    try {
      final raw = await _platformChannel
          .invokeMapMethod<String, dynamic>('getNotificationStatus');
      if (raw != null) {
        final status = NotificationPermissionStatus(
          appEnabled: raw['appEnabled'] == true,
          channelEnabled: raw['channelEnabled'] != false,
          known: true,
        );
        permissionStatus.value = status;
        return status;
      }
    } catch (_) {}
    return permissionStatus.value;
  }

  Future<void> openNotificationSettings({bool channelOnly = false}) async {
    if (!_isAndroid) return;
    try {
      await _platformChannel.invokeMethod<bool>(
        'openNotificationSettings',
        {'channelOnly': channelOnly},
      );
    } catch (_) {}
  }

  Future<void> openAppDetailsSettings() async {
    if (!_isAndroid) return;
    try {
      await _platformChannel.invokeMethod<bool>('openAppDetailsSettings');
    } catch (_) {}
  }

  Future<void> syncToken({bool requestPermission = true}) async {
    if (_syncing) return;
    _syncing = true;
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;

      var status = await refreshNotificationState();
      if (!_firebaseReady) return;

      if (requestPermission && (!status.known || !status.appEnabled)) {
        await FirebaseMessaging.instance
            .requestPermission(alert: true, badge: true, sound: true)
            .timeout(const Duration(seconds: 10));
        status = await refreshNotificationState();
      }

      final token = await FirebaseMessaging.instance
          .getToken()
          .timeout(const Duration(seconds: 10));
      if (token != null && token.trim().isNotEmpty) {
        final enabledChanged =
            status.known && _lastSyncedEnabled != status.isFullyEnabled;
        await _upsertToken(
          token.trim(),
          force: enabledChanged,
          enabledState: status.known ? status.isFullyEnabled : null,
        );
      }

      await _checkInitialMessage();
    } catch (_) {
    } finally {
      _syncing = false;
    }
  }

  Future<void> _upsertToken(
    String token, {
    bool force = false,
    bool? enabledState,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final cleanToken = token.trim();
    if (cleanToken.isEmpty) return;

    final recentlySynced = _lastSyncedAt != null &&
        DateTime.now().difference(_lastSyncedAt!) < const Duration(hours: 6);
    if (!force &&
        _lastSyncedToken == cleanToken &&
        _lastSyncedUserId == user.id &&
        recentlySynced) {
      return;
    }

    try {
      await _client
          .rpc(
            'upsert_fcm_token',
            params: {'p_token': cleanToken, 'p_platform': 'android'},
          )
          .timeout(const Duration(seconds: 10));
      _lastSyncedToken = cleanToken;
      _lastSyncedUserId = user.id;
      _lastSyncedEnabled = enabledState ?? _lastSyncedEnabled;
      _lastSyncedAt = DateTime.now();
    } catch (_) {}
  }

  Future<void> unregisterToken() async {
    final fallbackToken = _lastSyncedToken;
    _pendingTapData = null;
    _lastSyncedToken = null;
    _lastSyncedUserId = null;
    _lastSyncedEnabled = null;
    _lastSyncedAt = null;
    if (!_firebaseReady) return;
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

  void _showBannerFromMessage(RemoteMessage message) {
    final title = (message.notification?.title ??
            message.data['title']?.toString() ??
            'SANAD')
        .trim();
    final body = (message.notification?.body ??
            message.data['body']?.toString() ??
            '')
        .trim();
    if (body.isEmpty) return;

    final data = Map<String, dynamic>.from(message.data);
    final canOpen = _isRoutableData(data);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final messenger = scaffoldMessengerKey.currentState;
      if (messenger == null) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.indigoDark,
          duration: const Duration(seconds: 5),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          action: canOpen
              ? SnackBarAction(
                  label: 'Lihat',
                  textColor: const Color(0xFF99F6E4),
                  onPressed: () => _dispatchOrQueueTap(data),
                )
              : null,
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
