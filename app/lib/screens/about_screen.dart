import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/status.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import 'settings_screen.dart';

/* ==========================================================================
   about — owner details (live from /api/owner) + app / build information
   ========================================================================== */

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  @override
  void initState() {
    super.initState();
    OwnerStore.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
      children: <Widget>[
        _ownerCard(context),
        const SizedBox(height: 14),
        _appCard(context),
        const SizedBox(height: 14),
        _facts(context),
        const SizedBox(height: 18),
        const Center(
          child: Text(
            'Made with Flutter · no WebView · no browser inside the app',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF5C6480)),
          ),
        ),
      ],
    );
  }

  /* ---------------------------------------------------------------- owner */

  Widget _ownerCard(BuildContext context) {
    return GlassCard(
      strong: true,
      padding: const EdgeInsets.all(20),
      child: ListenableBuilder(
        listenable: OwnerStore.instance,
        builder: (BuildContext context, Widget? _) {
          final o = OwnerStore.instance;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[AppColors.magenta, AppColors.primary],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.35),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child:
                        const Icon(Icons.code, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          o.data == null ? 'DC BIND TOOL' : o.toolName,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          o.data == null
                              ? 'loading owner details…'
                              : o.versionLabel,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _row('Developer', o.developer, Icons.person_outline),
              if (o.telegram.isNotEmpty)
                _row(o.telegramLabel, o.telegram, Icons.send),
              _row('Server', App.hostLabel, Icons.dns_outlined),
              if (o.note.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.cyan.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(13),
                    border:
                        Border.all(color: AppColors.cyan.withOpacity(0.28)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(Icons.info_outline,
                          size: 17, color: AppColors.cyan),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          o.note,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.5,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (o.telegram.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Copy ${o.telegramLabel} link',
                  icon: Icons.copy,
                  onPressed: () =>
                      copyText(context, o.telegram, o.telegramLabel),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _row(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 10),
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ------------------------------------------------------------------ app */

  Widget _appCard(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(title: 'This application'),
          _fact('App version', 'v${App.appVersion}'),
          _fact('Package', App.packageName),
          _fact('UI', 'Flutter · glassmorphism · dark'),
          _fact('Website', 'never opened inside the app (no WebView)'),
          _fact('API', 'POST JSON with Origin header · protected by the server'),
          _fact('Server', App.hasServer ? App.server : 'not configured'),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: GhostButton(
                  label: 'Copy server URL',
                  icon: Icons.copy,
                  onPressed: () => copyText(context, App.server, 'Server URL'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GhostButton(
                  label: 'Settings',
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

  Widget _fact(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 96,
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

  /* ---------------------------------------------------------------- facts */

  Widget _facts(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(title: 'What is inside'),
          _bullet(Icons.flash_on, 'Zero lag UI',
              'Every screen is a native widget — no HTML rendering.'),
          _bullet(Icons.layers_outlined, 'All 12 functions',
              'Same steps, same endpoints, same results as the website.'),
          _bullet(Icons.lock_outline, 'Protected API',
              'Only this server accepts the app; foreign origins get 403.'),
          _bullet(Icons.smartphone, 'Works with your live server',
              'Change the URL once in Settings and the app follows it.'),
          _bullet(Icons.shield_outlined, 'Ban tool guarded',
              'Two steps with an explicit confirmation switch.'),
        ],
      ),
    );
  }

  Widget _bullet(IconData icon, String title, String msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Icon(icon, size: 16, color: AppColors.primary),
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
                    height: 1.4,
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
}
