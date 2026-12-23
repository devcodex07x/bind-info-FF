import 'package:flutter/foundation.dart';

/* ==========================================================================
   request stream — mirrors the website's live activity feed
   ========================================================================== */

class AppLine {
  final String kind; // ok | err | ping | info
  final String tag;
  final String text;
  final int ms;
  final DateTime at;

  const AppLine({
    required this.kind,
    required this.tag,
    required this.text,
    required this.ms,
    required this.at,
  });

  String get clock {
    final now = at;
    String two(int n) => n < 10 ? '0$n' : '$n';
    return '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
  }
}

class AppEvents {
  AppEvents._();

  static final ValueNotifier<List<AppLine>> lines = ValueNotifier<List<AppLine>>(
    const <AppLine>[],
  );

  static int requests = 0;
  static int lastMs = 0;
  static DateTime? lastAt;

  static void add(String kind, String tag, String text, {int ms = 0}) {
    requests += 1;
    if (ms > 0) {
      lastMs = ms;
    }
    lastAt = DateTime.now();
    final next = List<AppLine>.from(lines.value)
      ..add(AppLine(
        kind: kind,
        tag: tag,
        text: text,
        ms: ms,
        at: lastAt!,
      ));
    lines.value = next.length > 60
        ? next.sublist(next.length - 60)
        : next;
  }

  static void clear() {
    lines.value = const <AppLine>[];
  }
}
