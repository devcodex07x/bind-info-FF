import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/remote_config.dart';
import '../core/status.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/lock_overlay.dart';
import '../widgets/update_dialog.dart';
import 'about_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';
import 'status_screen.dart';
import 'tools_screen.dart';

/* ==========================================================================
   shell — hamburger (three lines) drawer + bottom dock
   Home / Tools / Status / About  (same dock as the website)
   ========================================================================== */

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  static const List<String> _titles = <String>[
    'Home',
    'Tools',
    'Status',
    'About',
  ];

  int _i = 0;

  late final List<Widget> _pages = const <Widget>[
    HomeScreen(),
    ToolsScreen(),
    StatusScreen(),
    AboutScreen(),
  ];

  @override
  void initState() {
    super.initState();
    Nav.tab.addListener(_onTab);
    StatusStore.instance.start();
    OwnerStore.instance.load();
    RemoteConfig.instance.addListener(_onRemote);
    RemoteConfig.instance.start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeUpdate());
  }

  void _onRemote() {
    if (!mounted) return;
    setState(() {}); // lock overlay / branding refresh live
    _maybeUpdate();
  }

  void _maybeUpdate() {
    final cfg = RemoteConfig.instance;
    if (cfg.updateAvailable && !cfg.updateShown && mounted) {
      // let the first frame paint before the dialog animates in
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showUpdateDialog(context);
      });
    }
  }

  void _onTab() {
    if (Nav.tab.value != _i && mounted) {
      setState(() => _i = Nav.tab.value);
    }
  }

  @override
  void dispose() {
    Nav.tab.removeListener(_onTab);
    RemoteConfig.instance.removeListener(_onRemote);
    RemoteConfig.instance.stop();
    StatusStore.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // live lock — flips the instant the admin enables maintenance
    if (RemoteConfig.instance.locked) {
      return const Scaffold(
        backgroundColor: Color(0xFF060912),
        body: LockOverlay(),
      );
    }

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawer: const AppDrawer(),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          leadingWidth: 62,
          leading: Builder(
            builder: (BuildContext ctx) => IconButton(
              tooltip: 'Menu',
              onPressed: () => Scaffold.of(ctx).openDrawer(),
              icon: const MenuLines(size: 21),
            ),
          ),
          title: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOut,
            child: Text(
              _titles[_i],
              key: ValueKey<int>(_i),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
          actions: const <Widget>[
            LivePill(),
            SizedBox(width: 12),
          ],
        ),
        body: IndexedStack(index: _i, children: _pages),
        bottomNavigationBar: GlassDock(
          index: _i,
          onChanged: (int i) => Nav.go(i),
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------- live status */

class LivePill extends StatelessWidget {
  const LivePill({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StatusStore.instance,
      builder: (BuildContext context, Widget? _) {
        final s = StatusStore.instance;
        final Color color;
        final String text;
        if (s.loading) {
          color = AppColors.muted;
          text = '…';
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
        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Nav.go(2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/* ------------------------------------------------------------------ drawer */

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static const List<_NavItem> _nav = <_NavItem>[
    _NavItem(Icons.home_outlined, Icons.home, 'Home', 0),
    _NavItem(Icons.dashboard_outlined, Icons.dashboard, 'Tools', 1),
    _NavItem(Icons.sensors_outlined, Icons.sensors, 'Status', 2),
    _NavItem(Icons.info_outline, Icons.info, 'About', 3),
  ];

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        // solid glass panel — the drawer used to be fully transparent and
        // looked empty; this gives it a real background without a BackdropFilter
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF0C1122), Color(0xFF080B16)],
          ),
          border: Border(
            right: BorderSide(color: Color(0x1FFFFFFF)),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0x99000000),
              blurRadius: 24,
              offset: Offset(6, 0),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              /* header ---------------------------------------------- */
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: GlassCard(
                  radius: 22,
                  strong: true,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: <Widget>[
                      const LogoMark(size: 46),
                      const SizedBox(width: 13),
                      Expanded(
                        child: ListenableBuilder(
                          listenable: Listenable.merge(<Listenable>[
                            OwnerStore.instance,
                            RemoteConfig.instance,
                          ]),
                          builder: (BuildContext context, Widget? _) {
                            final remote = RemoteConfig.instance;
                            final owner = OwnerStore.instance;
                            final name = remote.ready
                                ? remote.toolName
                                : owner.toolName;
                            final host = remote.ready
                                ? remote.build
                                : (App.hasServer
                                    ? App.hostLabel
                                    : 'No server configured');
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  App.hasServer
                                      ? '${App.hostLabel} · build $host'
                                      : 'No server configured',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              /* nav ------------------------------------------------- */
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  children: <Widget>[
                    for (final item in _nav)
                      _DrawerTile(
                        icon: item.icon,
                        activeIcon: item.activeIcon,
                        label: item.label,
                        selected: item.index == _current(context),
                        onTap: () {
                          Navigator.pop(context);
                          Nav.go(item.index);
                        },
                      ),
                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 6),
                    _DrawerTile(
                      icon: Icons.dns_outlined,
                      activeIcon: Icons.dns,
                      label: 'Server & connection',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.of(context).push(
                          fadeRoute(const SettingsScreen()),
                        );
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.refresh,
                      activeIcon: Icons.refresh,
                      label: 'Refresh status',
                      onTap: () {
                        Navigator.pop(context);
                        StatusStore.instance.refresh();
                        RemoteConfig.instance.refresh();
                        OwnerStore.instance.clear();
                        OwnerStore.instance.load();
                        showToast(
                          context,
                          kind: 'info',
                          title: 'Refreshing',
                          msg: 'Pinging ${App.hostLabel}',
                        );
                      },
                    ),
                  ],
                ),
              ),

              /* footer --------------------------------------------- */
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 10, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Divider(),
                    SizedBox(height: 10),
                    Text(
                      'v${App.appVersion} · ${App.packageName}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF5C6480),
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Native API client — the website is never opened inside the app.',
                      style:
                          TextStyle(fontSize: 11, color: Color(0xFF5C6480)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _current(BuildContext context) => Nav.tab.value;
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int index;

  const _NavItem(this.icon, this.activeIcon, this.label, this.index);
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.primary.withOpacity(0.16) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: <Widget>[
                Icon(
                  selected ? activeIcon : icon,
                  size: 20,
                  color: selected ? AppColors.primary : AppColors.muted,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppColors.text : AppColors.muted,
                    ),
                  ),
                ),
                if (selected)
                  const ToneDot(color: AppColors.primary, size: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------- bottom dock */

class GlassDock extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;

  const GlassDock({super.key, required this.index, required this.onChanged});

  static const List<_NavItem> _items = <_NavItem>[
    _NavItem(Icons.home_outlined, Icons.home, 'Home', 0),
    _NavItem(Icons.dashboard_outlined, Icons.dashboard, 'Tools', 1),
    _NavItem(Icons.sensors_outlined, Icons.sensors, 'Status', 2),
    _NavItem(Icons.info_outline, Icons.info, 'About', 3),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A0E1B).withOpacity(0.92),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.08))),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 9, 8, 10),
            child: Row(
              children: <Widget>[
                for (final item in _items)
                  Expanded(
                    child: _DockItem(
                      item: item,
                      active: item.index == index,
                      onTap: () => onChanged(item.index),
                    ),
                  ),
              ],
            ),
          ),
        ),
    );
  }
}

class _DockItem extends StatelessWidget {
  final _NavItem item;
  final bool active;
  final VoidCallback onTap;

  const _DockItem({
    required this.item,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = active ? AppColors.primary : AppColors.muted;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primary.withOpacity(0.18)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                active ? item.activeIcon : item.icon,
                size: 21,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.text : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
