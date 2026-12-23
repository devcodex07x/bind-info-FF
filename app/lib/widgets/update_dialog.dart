import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/remote_config.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

/* ==========================================================================
   update dialog — appears the moment the admin publishes a newer version
   (RemoteConfig polls /api/app-config every 5s, no restart needed).

   · animated  : scale + fade entrance, shimmering border, pulsing badge
   · force     : when the admin marks the update mandatory the close button
                 disappears and back-dispatch is ignored
   · download  : opens the APK url in the system browser (never a WebView)
   ========================================================================== */

Future<void> showUpdateDialog(BuildContext context) async {
  final cfg = RemoteConfig.instance;
  if (!cfg.updateAvailable || cfg.updateShown) return;
  cfg.markUpdateShown(cfg.updateVersion);

  await showDialog<void>(
    context: context,
    barrierDismissible: !cfg.updateForced,
    barrierColor: Colors.black.withOpacity(0.72),
    builder: (_) => PopScope(
      canPop: !cfg.updateForced,
      child: const _UpdateDialog(),
    ),
  );
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog();

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
  )..forward();

  bool _launching = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    final url = RemoteConfig.instance.updateUrl.trim();
    if (url.isEmpty || _launching) return;
    setState(() => _launching = true);
    try {
      final uri = Uri.parse(url);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open $url'),
            backgroundColor: const Color(0xFF1A2033),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid download link — contact the administrator'),
            backgroundColor: Color(0xFF1A2033),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _launching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = RemoteConfig.instance;
    final forced = cfg.updateForced;

    return AnimatedBuilder(
      animation: _c,
      builder: (BuildContext context, Widget? _) {
        final eased = Curves.easeOutBack.transform(_c.value.clamp(0.0, 1.0));
        final fade = Curves.easeOut.transform(
          (_c.value * 1.6).clamp(0.0, 1.0).toDouble(),
        );
        return Opacity(
          opacity: fade,
          child: Center(
            child: Transform.scale(
              scale: 0.86 + 0.14 * eased,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Material(
                  color: Colors.transparent,
                  child: GlassCard(
                    strong: true,
                    radius: 26,
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
                    border: AppColors.primary.withOpacity(0.45),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _badge(),
                        const SizedBox(height: 16),
                        const Text(
                          'Update available',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _verChip('v${App.appVersion}'),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(Icons.arrow_forward,
                                  size: 14, color: AppColors.muted),
                            ),
                            _verChip(
                              'v${cfg.updateVersion}',
                              highlight: true,
                            ),
                          ],
                        ),
                        if (cfg.updateMessage.trim().isNotEmpty) ...<Widget>[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.28),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.08)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text(
                                  "WHAT'S NEW",
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  cfg.updateMessage.trim(),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: AppColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        PrimaryButton(
                          label: _launching
                              ? 'Opening…'
                              : 'Download update',
                          icon: Icons.download_rounded,
                          busy: _launching,
                          onPressed: _launching ? null : _download,
                        ),
                        if (!forced) ...<Widget>[
                          const SizedBox(height: 8),
                          GhostButton(
                            label: 'Maybe later',
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ] else ...<Widget>[
                          const SizedBox(height: 12),
                          Text(
                            'This update is required to keep using the app.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.warn.withOpacity(0.9),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _badge() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (BuildContext context, double v, Widget? _) {
        return Transform.scale(
          scale: v,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[AppColors.cyan, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.45),
                  blurRadius: 26,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.system_update_rounded,
                size: 34, color: Colors.white),
          ),
        );
      },
    );
  }

  Widget _verChip(String text, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (highlight ? AppColors.ok : AppColors.primary)
            .withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (highlight ? AppColors.ok : AppColors.primary)
              .withOpacity(0.45),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: highlight ? AppColors.ok : AppColors.primary,
        ),
      ),
    );
  }
}
