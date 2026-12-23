import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/events.dart';
import '../core/status.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import 'settings_screen.dart';

/* ==========================================================================
   status — live /api/ping panel + the realtime request stream
   ========================================================================== */

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
      children: <Widget>[
        _liveCard(context),
        const SizedBox(height: 14),
        _serverCard(context),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Request stream'),
        _stream(context),
      ],
    );
  }

  /* ------------------------------------------------------------- live card */

  Widget _liveCard(BuildContext context) {
    return GlassCard(
      strong: true,
      padding: const EdgeInsets.all(18),
      child: ListenableBuilder(
        listenable: StatusStore.instance,
        builder: (BuildContext context, Widget? _) {
          final s = StatusStore.instance;
          final Color color;
          final String text;
          if (s.loading) {
            color = AppColors.muted;
            text = 'connecting…';
          } else if (s.reachable && !s.maintenance) {
            color = AppColors.ok;
            text = 'operational';
          } else if (s.maintenance) {
            color = AppColors.warn;
            text = 'maintenance';
          } else {
            color = AppColors.err;
            text = 'offline';
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: color.withOpacity(0.4)),
                    ),
                    child: Icon(
                      s.reachable ? Icons.cloud_done : Icons.cloud_off,
                      size: 22,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          text,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.reachable
                              ? 'answered in ${s.pingMs} ms'
                              : (s.lastError ?? 'no response'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GhostButton(
                    label: 'Refresh',
                    icon: Icons.refresh,
                    onPressed: () => StatusStore.instance.refresh(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _stat('PING', s.reachable ? '${s.pingMs} ms' : '—'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _stat(
                      'UPTIME',
                      s.reachable ? fmtDuration(s.uptime) : '—',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _stat('TOOLS', '${s.toolsOnline} online'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _stat('API MODE', s.apiMode),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _stat('PROTOCOL', s.protocol, full: true),
              if (s.checkedAt != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  'last checked ${_clock(s.checkedAt!)} · engine ${s.engine} · build ${s.version}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF5C6480),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  String _clock(DateTime t) {
    String two(int n) => n < 10 ? '0$n' : '$n';
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  Widget _stat(String label, String value, {bool full = false}) {
    final w = Container(
      width: full ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
    return w;
  }

  /* ----------------------------------------------------------- server card */

  Widget _serverCard(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'CONNECTED SERVER',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const Icon(Icons.dns_outlined, size: 17, color: AppColors.cyan),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  App.server.isEmpty ? 'No server configured' : App.server,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: <Widget>[
              Expanded(
                child: GhostButton(
                  label: 'Copy URL',
                  icon: Icons.copy,
                  onPressed: () => copyText(
                    context,
                    App.server,
                    'Server URL',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'Change',
                  icon: Icons.settings,
                  onPressed: () => Navigator.of(context).push(
                    fadeRoute(const SettingsScreen()),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /* ---------------------------------------------------------------- stream */

  Widget _stream(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: ValueListenableBuilder<List<AppLine>>(
        valueListenable: AppEvents.lines,
        builder: (BuildContext context, List<AppLine> lines, _) {
          if (lines.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Nothing yet — every API call shows up here live.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            );
          }
          final reversed = lines.reversed.toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final line in reversed.take(30)) _Row(line: line),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Text(
                    '${AppEvents.requests} requests this session'
                    '${AppEvents.lastMs > 0 ? ' · last ${AppEvents.lastMs} ms' : ''}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF5C6480),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: AppEvents.clear,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 30),
                    ),
                    child: const Text(
                      'Clear',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final AppLine line;

  const _Row({required this.line});

  @override
  Widget build(BuildContext context) {
    final Color color = line.kind == 'err'
        ? AppColors.err
        : line.kind == 'ok'
            ? AppColors.ok
            : line.kind == 'ping'
                ? AppColors.primary
                : AppColors.cyan;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: ToneDot(color: color, size: 6),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              line.tag,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              line.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, height: 1.35),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            line.clock,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF5C6480),
            ),
          ),
        ],
      ),
    );
  }
}
