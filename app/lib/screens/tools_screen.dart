import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/remote_config.dart';
import '../core/theme.dart';
import '../core/tools.dart';
import '../widgets/glass.dart';
import 'stage.dart';

/* ==========================================================================
   tools — grouped horizontal rail (same 4 groups as the site) + the
   guided multi-step runner for the selected function
   ========================================================================== */

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  String? _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    Nav.pendingTool.addListener(_onPending);
    RemoteConfig.instance.addListener(_onRemote);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPending());
  }

  void _onRemote() {
    // live lock/unlock from the admin panel
    if (mounted) setState(() {});
  }

  void _onPending() {
    final id = Nav.pendingTool.value;
    if (id == null) return;
    Nav.pendingTool.value = null;
    if (toolById(id) == null) return;
    if (RemoteConfig.instance.isToolDisabled(id)) {
      showToast(
        context,
        kind: 'warn',
        title: 'Locked',
        msg: 'This function has been disabled by the administrator',
      );
      return;
    }
    setState(() => _selected = id);
    // make sure the rail chip is visible
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected();
    });
  }

  void _scrollToSelected() {
    // handled implicitly: the stage sits at the bottom of the list
  }

  @override
  void dispose() {
    Nav.pendingTool.removeListener(_onPending);
    RemoteConfig.instance.removeListener(_onRemote);
    super.dispose();
  }

  bool _visible(ToolDef t) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return ('${t.title} ${t.small} ${t.desc} ${t.keys} ${t.group} ${t.id}')
        .toLowerCase()
        .contains(q);
  }

  void _select(String id) {
    // admin locked this tool from the panel — reflect it instantly
    if (RemoteConfig.instance.isToolDisabled(id)) {
      showToast(
        context,
        kind: 'warn',
        title: 'Locked',
        msg: 'This function has been disabled by the administrator',
      );
      return;
    }
    setState(() => _selected = id);
  }

  @override
  Widget build(BuildContext context) {
    final groups = toolGroups();
    // drop the selection when the admin disables the open tool (live)
    if (_selected != null && RemoteConfig.instance.isToolDisabled(_selected!)) {
      _selected = null;
    }
    final selected = _selected == null ? null : toolById(_selected!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        /* search ---------------------------------------------------- */
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
          child: TextField(
            onChanged: (String v) => setState(() => _query = v),
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search 12 functions…',
              prefixIcon: const Icon(Icons.search,
                  size: 19, color: AppColors.muted),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      onPressed: () => setState(() => _query = ''),
                      icon: const Icon(Icons.close,
                          size: 18, color: AppColors.muted),
                    ),
            ),
          ),
        ),

        /* rail ------------------------------------------------------ */
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 26),
            children: <Widget>[
              for (final group in groups)
                if (group.any(_visible)) _groupRail(group),

              const SizedBox(height: 6),

              if (selected == null)
                _emptyState()
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ToolStage(
                    key: ValueKey<String>(selected.id),
                    tool: selected,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /* ----------------------------------------------------------------- rail */

  Widget _groupRail(List<ToolDef> group) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: <Widget>[
                Text(
                  group.first.group.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(height: 1, color: Colors.white.withOpacity(0.07)),
                ),
                const SizedBox(width: 8),
                Text(
                  '${group.where(_visible).length}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF5C6480),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: group.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (BuildContext context, int i) {
                final t = group[i];
                if (!_visible(t)) return const SizedBox.shrink();
                return _ToolChip(
                  tool: t,
                  active: _selected == t.id,
                  onTap: () => _select(t.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /* --------------------------------------------------------------- empty */

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 30, 16, 40),
      child: GlassCard(
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
        child: Column(
          children: <Widget>[
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.14),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: AppColors.primary.withOpacity(0.35)),
              ),
              child: const Icon(Icons.touch_app_outlined,
                  size: 28, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pick a function',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose any chip above — 12 tools, grouped exactly like the website.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Start with Check Bind Info',
              icon: Icons.search,
              expand: false,
              onPressed: () => _select('bind-info'),
            ),
          ],
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------------- chip */

class _ToolChip extends StatelessWidget {
  final ToolDef tool;
  final bool active;
  final VoidCallback onTap;

  const _ToolChip({
    required this.tool,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = toneColor(tool.tone);
    final locked = RemoteConfig.instance.isToolDisabled(tool.id);
    if (locked) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.lock_outline,
                size: 14, color: Color(0xFF5C6480)),
            const SizedBox(width: 7),
            Text(
              tool.title,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF5C6480),
                decoration: TextDecoration.lineThrough,
                decorationColor: Color(0xFF5C6480),
              ),
            ),
          ],
        ),
      );
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            gradient: active
                ? LinearGradient(
                    colors: <Color>[
                      color.withOpacity(0.26),
                      color.withOpacity(0.12),
                    ],
                  )
                : null,
            color: active ? null : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: active ? color.withOpacity(0.6) : Colors.white.withOpacity(0.09),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(tool.icon, size: 15, color: active ? color : AppColors.muted),
              const SizedBox(width: 7),
              Text(
                tool.title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.text : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
