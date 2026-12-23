import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'server_config.dart';

/* ==========================================================================
   app state — server url (file default → saved value) + navigation
   ========================================================================== */

class App {
  App._();

  /// the baked-in URL lives in server_config.dart (edit that file, rebuild)
  static const String buildServer = kServerUrl;

  /// optional build-time override: --dart-define=SERVER=https://…
  static const String defineServer =
      String.fromEnvironment('SERVER', defaultValue: '');

  static const String appVersion = '1.0.0';
  static const String packageName = 'com.devcodex.bindinfo';

  static late ApiClient api;
  static String server = '';
  static SharedPreferences? prefs;

  static bool get hasServer => server.isNotEmpty;

  static Future<void> load() async {
    prefs = await SharedPreferences.getInstance();
    // always use the URL baked into the APK (server_config.dart) or the
    // --dart-define=SERVER override — no manual setup, no stale saved value
    final url = defineServer.isNotEmpty ? defineServer : buildServer;
    server = normalise(url);
    api = ApiClient(server);
  }

  static Future<void> setServer(String url) async {
    server = normalise(url);
    api = ApiClient(server);
    await prefs?.setString('server_url', server);
  }

  static Future<void> clearServer() async {
    server = normalise(defineServer.isNotEmpty ? defineServer : buildServer);
    api = ApiClient(server);
    await prefs?.remove('server_url');
  }

  static String normalise(String u) {
    var s = u.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  /// human readable host for headers / cards
  static String get hostLabel {
    if (server.isEmpty) return 'No server configured';
    try {
      final uri = Uri.parse(server);
      return uri.host + (uri.hasPort ? ':${uri.port}' : '');
    } catch (_) {
      return server;
    }
  }
}

/* --------------------------------------------------------------- navigation */

class Nav {
  Nav._();

  static final ValueNotifier<int> tab = ValueNotifier<int>(0);
  static final ValueNotifier<String?> pendingTool = ValueNotifier<String?>(null);

  /// jump to a bottom-dock tab, optionally pre-selecting a tool
  static void go(int index, [String? tool]) {
    if (tool != null) pendingTool.value = tool;
    tab.value = index;
  }
}
