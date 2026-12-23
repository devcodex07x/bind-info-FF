import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/status.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

/* ==========================================================================
   server & connection — the app connects BY ITSELF.
   The server URL is baked into the APK (core/server_config.dart) and is used
   automatically on launch.  There is nothing to paste here: this screen only
   shows the active server and lets you run a live connection test.
   ========================================================================== */

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  bool? _ok;
  String? _msg;

  Future<void> _test() async {
    setState(() {
      _busy = true;
      _ok = null;
      _msg = null;
    });

    final r = await App.api.ping();
    if (!mounted) return;

    setState(() {
      _busy = false;
      _ok = r.ok;
      _msg = r.ok
          ? 'Connected · ${r.ms} ms · build ${r.body['version'] ?? ''} · ${r.body['tools_online'] ?? '?'} tools online'
          : r.error;
    });

    if (r.ok) {
      StatusStore.instance.refresh();
      OwnerStore.instance.clear();
      OwnerStore.instance.load();
      showToast(context, kind: 'ok', title: 'Connected', msg: App.hostLabel);
    } else {
      showToast(context, kind: 'err', title: 'Connection failed', msg: r.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back, size: 21),
        ),
        title: const Text(
          'Server & connection',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: AmbientBackground(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: <Widget>[
              GlassCard(
                strong: true,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: Text(
                            'SERVER · AUTO-CONNECTED',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.ok.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppColors.ok.withOpacity(0.4)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(Icons.bolt,
                                  size: 12, color: AppColors.ok),
                              SizedBox(width: 3),
                              Text(
                                'BUILT-IN',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: AppColors.ok,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'The app is already connected. The server address is '
                      'built into this APK, so there is nothing to set up — '
                      'open the app and the 12 functions work straight away.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.28),
                        borderRadius: BorderRadius.circular(13),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.08)),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(Icons.link,
                              size: 18, color: AppColors.cyan),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SelectableText(
                              App.server,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_msg != null) ...<Widget>[
                      const SizedBox(height: 12),
                      _resultBox(),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Test connection',
                      icon: Icons.wifi_tethering,
                      busy: _busy,
                      onPressed: _busy ? null : _test,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                radius: 18,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SectionHeader(title: 'How it connects'),
                    _step(
                      '1',
                      'Zero setup',
                      'The server URL is baked into the app at build time — '
                          'no login or link is needed on first launch.',
                    ),
                    _step(
                      '2',
                      'Connects automatically',
                      'On every launch the app pings the server and loads the '
                          'live controls from the admin panel.',
                    ),
                    _step(
                      '3',
                      'Admin panel stays in control',
                      'Maintenance lock, branding, disabled tools and app '
                          'updates are pushed from the panel in real time.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                radius: 18,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SectionHeader(title: 'Current device'),
                    _kvRow('Active URL', App.server.isEmpty ? '—' : App.server),
                    _kvRow('Baked-in URL',
                        App.buildServer.isEmpty ? '—' : App.buildServer),
                    _kvRow('App version', 'v${App.appVersion}'),
                    _kvRow('Package', App.packageName),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resultBox() {
    final color = _ok == true
        ? AppColors.ok
        : _ok == false
            ? AppColors.err
            : AppColors.cyan;
    final icon = _ok == true
        ? Icons.check_circle_outline
        : _ok == false
            ? Icons.error_outline
            : Icons.info_outline;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withOpacity(0.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _msg ?? '',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(String n, String title, String msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.18),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.primary.withOpacity(0.4)),
            ),
            child: Text(
              n,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  msg,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kvRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
