import 'dart:async';

import 'package:flutter/foundation.dart';

import 'app_state.dart';
import 'events.dart';

/* ==========================================================================
   remote config — polls /api/app-config every few seconds.

   This is the admin panel's live wire into the app:
     · maintenance.enabled  -> the app locks itself (animated lock screen)
     · app_update.*         -> the animated in-app update dialog
     · disabled_tools       -> tools grey out immediately
     · branding fields      -> name / developer / telegram update in place

   Everything applies WITHOUT restarting the app.
   ========================================================================== */

class RemoteConfig extends ChangeNotifier {
  RemoteConfig._();

  static final RemoteConfig instance = RemoteConfig._();

  static const Duration pollInterval = Duration(seconds: 5);

  Timer? _timer;
  Map<String, dynamic>? _data;
  bool _loading = false;
  bool _updateShown = false;
  String _lastError = '';

  Map<String, dynamic>? get data => _data;
  bool get loading => _loading;
  String get lastError => _lastError;

  bool get ready => _data != null;

  /* ---------------------------------------------------------- maintenance */

  bool get locked => _bool(_nest('maintenance', 'enabled'));

  String get lockMessage {
    final m = _nest('maintenance', 'message');
    if (m == null || '$m'.trim().isEmpty) {
      return 'Scheduled maintenance is in progress. Please check back soon.';
    }
    return '$m';
  }

  /* ------------------------------------------------------------ branding */

  String get toolName => '${_data?['tool_name'] ?? 'DC BIND TOOL'}';
  String get developer => '${_data?['developer'] ?? ''}';
  String get telegram => '${_data?['telegram'] ?? ''}';
  String get telegramLabel => '${_data?['telegram_label'] ?? 'Telegram'}';
  String get versionLabel => '${_data?['version_label'] ?? ''}';
  String get build => '${_data?['build'] ?? ''}';
  String get footerNote => '${_data?['footer_note'] ?? ''}';

  /* --------------------------------------------------------------- tools */

  Set<String> get disabledTools {
    final raw = _data?['disabled_tools'];
    if (raw is! List) return <String>{};
    return raw.map((e) => '$e').toSet();
  }

  bool isToolDisabled(String id) => disabledTools.contains(id);

  /* -------------------------------------------------------- app update */

  bool get updateAvailable {
    if (!_bool(_nest('app_update', 'enabled'))) return false;
    final remote = '${_nest('app_update', 'version') ?? ''}'.trim();
    if (remote.isEmpty) return false;
    return isNewerVersion(remote, App.appVersion);
  }

  bool get updateForced => _bool(_nest('app_update', 'force'));
  String get updateVersion => '${_nest('app_update', 'version') ?? ''}';
  String get updateUrl => '${_nest('app_update', 'url') ?? ''}';
  String get updateMessage => '${_nest('app_update', 'message') ?? ''}';

  /// true once the dialog for the current version has been shown (so a
  /// non-forced update does not re-open after the user dismisses it)
  bool get updateShown => _updateShown;
  String _shownVersion = '';

  void markUpdateShown(String version) {
    _updateShown = true;
    _shownVersion = version;
    notifyListeners();
  }

  /// called after a successful poll — reset when a NEWER version appears
  void _syncUpdateShown() {
    if (_updateShown && _shownVersion != updateVersion) {
      _updateShown = false;
    }
  }

  /* ------------------------------------------------------------ polling */

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(pollInterval, (_) => refresh());
    refresh();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// server url changed → drop the old server's answers
  void reset() {
    _data = null;
    _updateShown = false;
    _shownVersion = '';
    _lastError = '';
    notifyListeners();
  }

  Future<void> refresh() async {
    if (!App.hasServer || _loading) return;
    _loading = true;
    final r = await App.api.getConfig();
    _loading = false;

    if (!r.ok) {
      _lastError = r.error;
      // keep the previous config on a transient failure — never unlock or
      // forget an update just because one poll timed out.
      notifyListeners();
      return;
    }

    final wasLocked = locked;
    _lastError = '';
    _data = r.body;
    _syncUpdateShown();

    if (wasLocked != locked) {
      AppEvents.add(
        locked ? 'err' : 'ok',
        'lock',
        locked ? 'app locked by administrator' : 'app unlocked',
      );
    }
    notifyListeners();
  }

  /* ------------------------------------------------------------- helpers */

  dynamic _nest(String a, String b) {
    final v = _data?[a];
    if (v is Map) return v[b];
    return null;
  }

  bool _bool(dynamic v) => v == true;

  /// 1.2.0 < 1.10.0 < 2.0.0 — numeric segments, non-numeric ignored
  static bool isNewerVersion(String remote, String local) {
    final a = _segments(remote);
    final b = _segments(local);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false; // equal → no update
  }

  static List<int> _segments(String v) {
    return v
        .split(RegExp(r'[^0-9]+'))
        .where((s) => s.isNotEmpty)
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
  }
}
