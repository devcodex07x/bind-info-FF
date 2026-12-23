import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/tools.dart';
import '../widgets/glass.dart';

/* ==========================================================================
   result renderer — port of tools.js::R (bindInfo / jwt / eat / revoke /
   history / platforms / owner / ban / generic) as real Flutter widgets
   ========================================================================== */

class ToolResult extends StatelessWidget {
  final ToolDef tool;
  final Map<String, dynamic> data;
  final bool ok;
  final int ms;
  final VoidCallback onClear;

  const ToolResult({
    super.key,
    required this.tool,
    required this.data,
    required this.ok,
    required this.ms,
    required this.onClear,
  });

  String get _rawJson {
    try {
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return '$data';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = ok ? AppColors.ok : AppColors.err;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.09)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          /* header ------------------------------------------------- */
          Row(
            children: <Widget>[
              ToneDot(color: color, size: 8),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  tool.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              Text(
                '${ok ? 'success' : 'error'}${ms > 0 ? ' · $ms ms' : ''}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Copy raw JSON',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                onPressed: () => copyText(context, _rawJson, 'Raw response'),
                icon: const Icon(Icons.copy, size: 16, color: AppColors.muted),
              ),
              IconButton(
                tooltip: 'Clear',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                onPressed: onClear,
                icon: const Icon(Icons.close, size: 17, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._body(context),
        ],
      ),
    );
  }

  /* ---------------------------------------------------------------- body */

  List<Widget> _body(BuildContext context) {
    switch (tool.id) {
      case 'bind-info':
        return _bindInfo(context);
      case 'jwt':
        return _jwt(context);
      case 'eat':
        return _eat(context);
      case 'revoke':
        return _revoke(context);
      case 'history':
        return _history(context);
      case 'platforms':
        return _platforms(context);
      case 'owner':
        return _owner(context);
      case 'ban':
        return _ban(context);
      default:
        return _generic(context);
    }
  }

  /* ------------------------------------------------------------ helpers */

  Map<String, dynamic> get _player {
    final p = data['player'];
    if (p is Map) return Map<String, dynamic>.from(p);
    return <String, dynamic>{};
  }

  Widget _kvGrid(List<MapEntry<String, String>> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final colW = (c.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (final e in items)
              SizedBox(
                width: colW,
                child: _kv(e.key, e.value),
              ),
          ],
        );
      },
    );
  }

  static MapEntry<String, String> _e(String k, Object? v) =>
      MapEntry<String, String>(k, v == null ? '' : '$v');

  Widget _kv(String label, String value) {
    final empty = value.trim().isEmpty || value == 'null';
    final Color fg = value == 'true' || value.endsWith(' ✓')
        ? AppColors.ok
        : value.endsWith(' ✗')
            ? AppColors.warn
            : AppColors.text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.045),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            empty ? '—' : value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: empty ? const Color(0xFF5C6480) : fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _alert(String kind, String title, String msg) {
    final color = kind == 'err'
        ? AppColors.err
        : kind == 'ok'
            ? AppColors.ok
            : AppColors.cyan;
    final icon = kind == 'err'
        ? Icons.error_outline
        : kind == 'ok'
            ? Icons.check_circle_outline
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
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.text,
                ),
                children: <TextSpan>[
                  TextSpan(
                    text: '$title  ',
                    style: TextStyle(fontWeight: FontWeight.w700, color: color),
                  ),
                  TextSpan(text: msg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tokenBox(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.primary.withOpacity(0.32)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SelectableText(
                value,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.text,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  const Spacer(),
                  GhostButton(
                    label: 'Copy',
                    icon: Icons.copy,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: value));
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF6E7690)),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _raw(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text(
          'Raw response',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.35),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.07)),
            ),
            child: SelectableText(
              _rawJson,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: Color(0xFFA8B0C8),
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ----------------------------------------------------------- renderers */

  List<Widget> _bindInfo(BuildContext context) {
    final p = _player;
    final okFlag = data['ok'] == true;
    return <Widget>[
      _kvGrid(<MapEntry<String, String>>[
        _e('UID', p['uid']),
        _e('Nickname', p['nickname']),
        _e('Region', p['region']),
        _e('Token', data['token_valid'] == true ? 'valid ✓' : 'invalid ✗'),
        _e('Current email', data['email']),
        _e('Pending email', data['email_to_be']),
        if (data['countdown'] != null)
          _e('Confirms in', data['countdown_human']),
      ]),
      const SizedBox(height: 12),
      _alert(
        okFlag ? 'ok' : 'err',
        okFlag ? 'Bind status' : 'Failed',
        okFlag
            ? '${data['summary'] ?? ''}'
            : '${data['error'] ?? data['summary'] ?? ''}',
      ),
      const SizedBox(height: 8),
      _raw(context),
    ];
  }

  List<Widget> _jwt(BuildContext context) {
    final m = data['meta'] is Map
        ? Map<String, dynamic>.from(data['meta'] as Map)
        : <String, dynamic>{};
    return <Widget>[
      _tokenBox(
        'Game JWT token · copy it anywhere a session token is required',
        '${data['jwt'] ?? ''}',
      ),
      _kvGrid(<MapEntry<String, String>>[
        _e('UID', m['uid']),
        _e('Name', m['name']),
        _e('Region', data['region'] ?? m['region']),
        _e('Platform', m['platform'] ?? data['platform']),
        _e('Server', data['server_url']),
      ]),
      const SizedBox(height: 8),
      _raw(context),
    ];
  }

  List<Widget> _eat(BuildContext context) {
    final p = _player;
    return <Widget>[
      _tokenBox(
        'Access token resolved from the EAT callback',
        '${data['access_token'] ?? ''}',
      ),
      _kvGrid(<MapEntry<String, String>>[
        _e('UID', p['uid']),
        _e('Nickname', p['nickname']),
        _e('Region', p['region']),
      ]),
      const SizedBox(height: 8),
      _raw(context),
    ];
  }

  List<Widget> _revoke(BuildContext context) {
    final p = _player;
    return <Widget>[
      _alert('ok', 'Session revoked',
          'The access token was logged out successfully.'),
      const SizedBox(height: 12),
      _kvGrid(<MapEntry<String, String>>[
        _e('UID', p['uid']),
        _e('Nickname', p['nickname']),
        _e('Region', p['region']),
        _e('Status', 'revoked'),
      ]),
      const SizedBox(height: 8),
      _raw(context),
    ];
  }

  List<Widget> _history(BuildContext context) {
    final p = _player;
    final records = data['records'] is List
        ? (data['records'] as List)
            .whereType<Map>()
            .map(Map<String, dynamic>.from)
            .toList()
        : <Map<String, dynamic>>[];

    return <Widget>[
      _kvGrid(<MapEntry<String, String>>[
        _e('Player', p['name']),
        _e('UID', p['uid']),
        _e('Region', data['region']),
        _e('Endpoint', data['host']),
        _e('Records', data['count']),
      ]),
      const SizedBox(height: 12),
      if (records.isEmpty)
        _alert('info', 'No records',
            'No login history was returned for this account.')
      else
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(top: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 38,
              dataRowMinHeight: 40,
              dataRowMaxHeight: 44,
              columnSpacing: 18,
              horizontalMargin: 14,
              headingTextStyle: const TextStyle(
                fontSize: 11,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
              dataTextStyle: const TextStyle(
                fontSize: 12.5,
                color: AppColors.text,
              ),
              columns: const <DataColumn>[
                DataColumn(label: Text('#')),
                DataColumn(label: Text('LAST LOGIN')),
                DataColumn(label: Text('DEVICE')),
                DataColumn(label: Text('ARCH')),
                DataColumn(label: Text('RAM')),
              ],
              rows: <DataRow>[
                for (final r in records)
                  DataRow(
                    cells: <DataCell>[
                      DataCell(Text('${r['n'] ?? ''}')),
                      DataCell(Text('${r['when'] ?? ''}')),
                      DataCell(Text('${r['device'] ?? ''}')),
                      DataCell(Text('${r['arch'] ?? ''}')),
                      DataCell(Text('${r['ram'] ?? ''} MB')),
                    ],
                  ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 8),
      _raw(context),
    ];
  }

  List<Widget> _platforms(BuildContext context) {
    final bound = _stringList(data['bound']);
    final available = _stringList(data['available']);

    return <Widget>[
      const Text(
        'BOUND ACCOUNTS',
        style: TextStyle(
          fontSize: 10.5,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
        ),
      ),
      const SizedBox(height: 8),
      _chips(bound, Icons.check, AppColors.ok),
      const SizedBox(height: 16),
      const Text(
        'AVAILABLE TO LINK',
        style: TextStyle(
          fontSize: 10.5,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
        ),
      ),
      const SizedBox(height: 8),
      _chips(available, Icons.add, AppColors.muted),
      const SizedBox(height: 10),
      _raw(context),
    ];
  }

  List<String> _stringList(Object? v) {
    if (v is List) return v.map((e) => '$e').toList();
    return <String>[];
  }

  Widget _chips(List<String> names, IconData icon, Color color) {
    if (names.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: const Text(
          'None reported',
          style: TextStyle(fontSize: 12.5, color: AppColors.muted),
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final n in names)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.30)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 6),
                Text(
                  n,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _owner(BuildContext context) {
    final o = data['owner'] is Map
        ? Map<String, dynamic>.from(data['owner'] as Map)
        : <String, dynamic>{};
    final telegram = '${o['telegram'] ?? ''}';
    return <Widget>[
      _kvGrid(<MapEntry<String, String>>[
        _e('Developer', o['developer']),
        _e('Telegram', o['telegram_label'] ?? o['telegram']),
        _e('Tool', o['tool']),
        _e('Version', o['version']),
      ]),
      const SizedBox(height: 12),
      _alert('info', 'Special note', '${o['note'] ?? ''}'),
      if (telegram.isNotEmpty) ...<Widget>[
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            const Spacer(),
            GhostButton(
              label: 'Copy channel link',
              icon: Icons.send,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: telegram));
              },
            ),
          ],
        ),
      ],
      const SizedBox(height: 8),
      _raw(context),
    ];
  }

  List<Widget> _ban(BuildContext context) {
    final okFlag = data['ok'] == true;
    final dt = data['data'] is Map
        ? Map<String, dynamic>.from(data['data'] as Map)
        : <String, dynamic>{};
    final rows = <MapEntry<String, String>>[];
    for (final k in dt.keys) {
      if (k.startsWith('_')) continue;
      final v = dt[k];
      if (v is Map || v is List) continue;
      rows.add(_e(k.replaceAll('_', ' '), v));
      if (rows.length >= 8) break;
    }
    return <Widget>[
      _alert(
        okFlag ? 'ok' : 'err',
        okFlag ? 'Ban request sent' : 'Ban failed',
        '${data['message'] ?? data['error'] ?? ''}',
      ),
      if (rows.isNotEmpty) ...<Widget>[
        const SizedBox(height: 12),
        _kvGrid(rows),
      ],
      const SizedBox(height: 8),
      _raw(context),
    ];
  }

  List<Widget> _generic(BuildContext context) {
    final rows = <MapEntry<String, String>>[];
    for (final k in data.keys) {
      if (k.startsWith('_')) continue;
      final v = data[k];
      if (v is Map || v is List) continue;
      rows.add(_e(k.replaceAll('_', ' '), v));
      if (rows.length >= 8) break;
    }
    return <Widget>[
      if (rows.isNotEmpty) ...<Widget>[
        _kvGrid(rows),
        const SizedBox(height: 12),
      ],
      _alert(
        data['ok'] == true ? 'ok' : 'err',
        data['ok'] == true ? 'Completed' : 'Failed',
        '${data['error'] ?? data['summary'] ?? ''}',
      ),
      const SizedBox(height: 8),
      _raw(context),
    ];
  }
}
