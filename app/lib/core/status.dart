import 'dart:async';

import 'package:flutter/foundation.dart';

import 'app_state.dart';
import 'events.dart';

/* ==========================================================================
   live status — /api/ping polled every 5s + cached /api/owner payload
   ========================================================================== */

class StatusStore extends ChangeNotifier {
  StatusStore._();

  static final StatusStore instance = StatusStore._();

  Timer? _timer;

  Map<String, dynamic>? data;
  int pingMs = 0;
  bool reachable = false;
  bool loading = true;
  DateTime? checkedAt;
  String? lastError;

  String get status => data == null
      ? (reachable ? 'operational' : 'offline')
      : (data!['status']?.toString() ?? 'operational');

  bool get maintenance => status == 'maintenance';

  int get uptime => int.tryParse('${data?['uptime'] ?? 0}') ?? 0;
  String get protocol => '${data?['protocol'] ?? '—'}';
  String get apiMode => '${data?['api_mode'] ?? '—'}';
  String get version => '${data?['version'] ?? '—'}';
  String get engine => '${data?['engine'] ?? '—'}';
  int get toolsOnline => int.tryParse('${data?['tools_online'] ?? 0}') ?? 0;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
    refresh();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// server url changed → drop the old server's numbers
  void reset() {
    data = null;
    reachable = false;
    loading = true;
    lastError = null;
    pingMs = 0;
    notifyListeners();
  }

  Future<void> refresh() async {
    final r = await App.api.ping();
    final wasUp = reachable;
    data = r.ok ? r.body : null;
    reachable = r.ok;
    pingMs = r.ms;
    checkedAt = DateTime.now();
    loading = false;
    lastError = r.ok ? null : r.error;

    if (wasUp != reachable) {
      AppEvents.add(
        reachable ? 'ok' : 'err',
        'ping',
        reachable
            ? 'server online · ${r.ms} ms'
            : 'server unreachable · ${r.error}',
        ms: r.ms,
      );
    }
    notifyListeners();
  }
}

/* ------------------------------------------------------------------- owner */

class OwnerStore extends ChangeNotifier {
  OwnerStore._();

  static final OwnerStore instance = OwnerStore._();

  Map<String, dynamic>? data;
  bool loading = false;

  String get toolName => '${data?['tool'] ?? 'DC BIND TOOL'}';
  String get developer => '${data?['developer'] ?? '—'}';
  String get telegram => '${data?['telegram'] ?? ''}';
  String get telegramLabel => '${data?['telegram_label'] ?? 'Telegram'}';
  String get versionLabel => '${data?['version'] ?? '—'}';
  String get note => '${data?['note'] ?? ''}';

  Future<void> load() async {
    if (loading || data != null) return;
    loading = true;
    final r = await App.api.post('/api/owner', body: const {}, tag: 'owner');
    loading = false;
    if (r.ok && r.body['owner'] is Map) {
      data = Map<String, dynamic>.from(r.body['owner'] as Map);
      notifyListeners();
    }
  }

  void clear() {
    data = null;
    loading = false;
  }
}

/* ---------------------------------------------------------------- formatting */

String fmtDuration(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final d = s ~/ 86400;
  final h = (s % 86400) ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  if (d > 0) return '${d}d ${h}h';
  if (h > 0) return '${h}h ${m}m';
  if (m > 0) return '${m}m ${sec}s';
  return '${sec}s';
}
