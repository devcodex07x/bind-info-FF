import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/events.dart';
import '../core/remote_config.dart';
import '../core/status.dart';
import '../core/theme.dart';
import '../core/tools.dart';
import '../widgets/glass.dart';

/* ==========================================================================
   home — hero card, live stats, quick actions, activity feed, developer
   ========================================================================== */

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    StatusStore.instance.refresh();
    OwnerStore.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
      children: <Widget>[
        _hero(context),
        const SizedBox(height: 14),
        _stats(context),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Quick actions'),
        _quick(context),
        const SizedBox(height: 20),
        _activity(context),
        const SizedBox(height: 18),
        _developer(context),
      ],
    );
  }

  /* ------------------------------------------------------------------ hero */

  Widget _hero(BuildContext context) {
    return GlassCard(
      strong: true,
      padding: const EdgeInsets.all(20),
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[
          StatusStore.instance,
          OwnerStore.instance,
          RemoteConfig.instance,
        ]),
        builder: (BuildContext context, Widget? _) {
          final s = StatusStore.instance;
          final o = OwnerStore.instance;
          final remote = RemoteConfig.instance;
          // live branding: the admin panel wins the moment it answers
          final title = remote.ready ? remote.toolName : o.toolName;
          final String statusText;
          final Color statusColor;
          if (!App.hasServer) {
            statusText = 'no server';
            statusColor = AppColors.warn;
          } else if (remote.locked) {
            statusText = 'locked';
            statusColor = AppColors.warn;
          } else if (s.loading) {
            statusText = 'connecting';
            statusColor = AppColors.muted;
          } else if (s.reachable && !s.maintenance) {
            statusText = 'operational';
            statusColor = AppColors.ok;
          } else if (s.maintenance) {
            statusText = 'maintenance';
            statusColor = AppColors.warn;
          } else {
            statusText = 'offline';
            statusColor = AppColors.err;
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Professional account toolkit · native Android client',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _statusChip(statusText, statusColor),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.dns_outlined,
                        size: 15, color: AppColors.cyan),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        App.hasServer ? App.hostLabel : 'Set a server URL',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      s.reachable ? '${s.pingMs} ms' : '—',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: PrimaryButton(
                      label: 'Open tools',
                      icon: Icons.chevron_right,
                      onPressed: () => Nav.go(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GhostButton(
                    label: 'Copy link',
                    icon: Icons.copy,
                    onPressed: () => copyText(
                      context,
                      App.server.isEmpty ? '' : App.server,
                      'Server URL',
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

  Widget _statusChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ToneDot(color: color, size: 7),
          const SizedBox(width: 7),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  /* ----------------------------------------------------------------- stats */

  Widget _stats(BuildContext context) {
    return ListenableBuilder(
      listenable: StatusStore.instance,
      builder: (BuildContext context, Widget? _) {
        final s = StatusStore.instance;
        return Row(
          children: <Widget>[
            Expanded(
              child: _statCard(
                'PING',
                s.reachable ? '${s.pingMs}' : '—',
                'ms',
                Icons.speed_outlined,
                AppColors.cyan,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'UPTIME',
                s.reachable ? fmtDuration(s.uptime) : '—',
                '',
                Icons.schedule,
                AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'TOOLS',
                '${s.toolsOnline}',
                '/ ${kTools.length}',
                Icons.dashboard_outlined,
                AppColors.magenta,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statCard(
    String label,
    String value,
    String unit,
    IconData icon,
    Color color,
  ) {
    return GlassCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 15, color: color),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ),
              if (unit.isNotEmpty) ...<Widget>[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    unit,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  /* ------------------------------------------------------------ quick grid */

  static const List<String> _quickIds = <String>[
    'bind-info',
    'bind-email',
    'jwt',
    'ban',
  ];

  Widget _quick(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final colW = (c.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            for (final id in _quickIds)
              if (toolById(id) != null)
                SizedBox(
                  width: colW,
                  child: _QuickTile(tool: toolById(id)!),
                ),
          ],
        );
      },
    );
  }

  /* -------------------------------------------------------------- activity */

  Widget _activity(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'LATEST ACTIVITY',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Nav.go(2),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 30),
                ),
                child: const Text(
                  'View all',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ValueListenableBuilder<List<AppLine>>(
            valueListenable: AppEvents.lines,
            builder: (BuildContext context, List<AppLine> lines, _) {
              if (lines.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No requests yet — run a tool and it will appear here.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                );
              }
              final recent = lines.reversed.take(5).toList();
              return Column(
                children: <Widget>[
                  for (final line in recent) _ActivityRow(line: line),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  /* ------------------------------------------------------------- developer */

  Widget _developer(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: ListenableBuilder(
        listenable: OwnerStore.instance,
        builder: (BuildContext context, Widget? _) {
          final o = OwnerStore.instance;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'DEVELOPER',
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
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[AppColors.magenta, AppColors.primary],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.code, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          o.developer,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          o.versionLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (o.telegram.isNotEmpty)
                    GhostButton(
                      label: 'Channel',
                      icon: Icons.send,
                      onPressed: () =>
                          copyText(context, o.telegram, o.telegramLabel),
                    ),
                ],
              ),
              if (o.note.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  o.note,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/* ------------------------------------------------------------------ pieces */

class _QuickTile extends StatelessWidget {
  final ToolDef tool;

  const _QuickTile({required this.tool});

  @override
  Widget build(BuildContext context) {
    final color = toneColor(tool.tone);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Nav.go(1, tool.id),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.09)),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: color.withOpacity(0.35)),
                    ),
                    child: Icon(tool.icon, size: 17, color: color),
                  ),
                  const Spacer(),
                  Text(
                    tool.num,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF5C6480),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Text(
                tool.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                tool.small,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final AppLine line;

  const _ActivityRow({required this.line});

  @override
  Widget build(BuildContext context) {
    final Color color = line.kind == 'err'
        ? AppColors.err
        : line.kind == 'ok'
            ? AppColors.ok
            : AppColors.cyan;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: ToneDot(color: color, size: 6),
          ),
          const SizedBox(width: 10),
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
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
