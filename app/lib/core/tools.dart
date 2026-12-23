import 'package:flutter/material.dart';

/* ==========================================================================
   tool registry — 1:1 port of static/js/tools.js + app.py::TOOLS_META
   Every id / endpoint / step order matches the website exactly.
   ========================================================================== */

/// response keys carried forward between the steps of one flow
const List<String> kCarryKeys = [
  'token',
  'email',
  'otp',
  'code',
  'sec_code',
  'method',
  'verifier_token',
  'identity_token',
  'input',
  'region',
  'new_email',
];

/// endpoint can be a fixed path or one chosen from the current state
typedef ApiPathFn = String? Function(Map<String, dynamic> probe);

/// where to go after a step: step index, or a stop with a message
class NextResult {
  final int? step;
  final String? stopTitle;
  final String? stopMsg;
  final String? okMsg;

  const NextResult.next(int s)
      : step = s,
        stopTitle = null,
        stopMsg = null,
        okMsg = null;

  const NextResult.nextOk(int s, String msg)
      : step = s,
        stopTitle = null,
        stopMsg = null,
        okMsg = msg;

  const NextResult.stop(String title, String msg)
      : step = null,
        stopTitle = title,
        stopMsg = msg,
        okMsg = null;
}

typedef NextFn = NextResult Function(Map<String, dynamic> data);

class FieldDef {
  final String name;
  final String label;

  /// text | password | select | checkbox
  final String type;
  final bool required;
  final bool optional;
  final bool noCarry;
  final String ph;
  final String hint;
  final String? dflt;
  final String? valueFrom;
  final List<List<String>> options;

  const FieldDef({
    required this.name,
    required this.label,
    this.type = 'text',
    this.required = false,
    this.optional = false,
    this.noCarry = false,
    this.ph = '',
    this.hint = '',
    this.dflt,
    this.valueFrom,
    this.options = const <List<String>>[],
  });
}

class ToolAction {
  /// String path | ApiPathFn | null (local step)
  final Object api;
  final String label;
  final String progress;
  final String? inline;
  final String? okMsg;

  const ToolAction({
    required this.api,
    required this.label,
    required this.progress,
    this.inline,
    this.okMsg,
  });
}

class ToolStep {
  final String title;
  final List<FieldDef> fields;
  final ToolAction action;
  final bool finalStep;
  final NextFn? next;

  const ToolStep({
    required this.title,
    required this.fields,
    required this.action,
    this.finalStep = false,
    this.next,
  });
}

class ToolDef {
  final String id;
  final String num;
  final String group;
  final String title;
  final String small;
  final String desc;
  final IconData icon;
  final String tone;
  final String keys;
  final bool danger;
  final List<ToolStep> steps;

  const ToolDef({
    required this.id,
    required this.num,
    required this.group,
    required this.title,
    required this.small,
    required this.desc,
    required this.icon,
    required this.tone,
    required this.keys,
    this.danger = false,
    required this.steps,
  });
}

/* ------------------------------------------------------------- field presets */

const FieldDef _fToken = FieldDef(
  name: 'token',
  label: 'Access Token',
  type: 'password',
  required: true,
  ph: 'Paste the Garena access token',
  hint: 'Also accepts an EAT link in utilities.',
);

const FieldDef _fTokenJ = FieldDef(
  name: 'token',
  label: 'Token',
  type: 'password',
  required: true,
  ph: 'Access token or a game JWT (ey…)',
);

const FieldDef _fEmailFresh = FieldDef(
  name: 'email',
  label: 'Email address',
  required: true,
  noCarry: true,
  ph: 'name@example.com',
);

const FieldDef _fOtp = FieldDef(
  name: 'otp',
  label: 'OTP code',
  required: true,
  ph: '6-digit code from the email',
);

const FieldDef _fCode = FieldDef(
  name: 'code',
  label: 'Security code',
  type: 'password',
  required: true,
  ph: '6-digit secondary password',
);

const FieldDef _fSec = FieldDef(
  name: 'sec_code',
  label: 'New security code',
  type: 'password',
  required: true,
  ph: 'exactly 6 digits',
  hint: 'This becomes the account secondary password.',
);

const FieldDef _fMethod = FieldDef(
  name: 'method',
  label: 'Verification method',
  type: 'select',
  dflt: 'otp',
  options: <List<String>>[
    <String>['otp', 'Email OTP (code sent to the bound address)'],
    <String>['code', '6-digit security code'],
  ],
);

const FieldDef _fVerifier = FieldDef(
  name: 'verifier_token',
  label: 'Verifier token',
  optional: true,
  ph: 'auto-filled from the previous step',
  valueFrom: 'verifier_token',
);

const FieldDef _fAck = FieldDef(
  name: 'ack',
  label: 'I understand this action is irreversible and I own this account',
  type: 'checkbox',
  required: true,
  ph: 'Tick to enable the ban button',
  hint: 'The request will not be sent until this is confirmed.',
);

/* ------------------------------------------------------------------ registry */

List<ToolDef> _buildTools() {
  return <ToolDef>[
    /* ------------------------------------------------------ account info */
    const ToolDef(
      id: 'bind-info',
      num: '01',
      group: 'Account info',
      title: 'Check Bind Info',
      small: 'Account & email status',
      desc: 'UID, nickname, region and the recovery-email status of an account.',
      icon: Icons.search,
      tone: 'cyan',
      keys: 'check bind info status email',
      steps: <ToolStep>[
        ToolStep(
          title: 'Account token',
          fields: <FieldDef>[_fToken],
          action: ToolAction(
            api: '/api/bind-info',
            label: 'Check status',
            progress: 'Fetching bind info…',
          ),
          finalStep: true,
        ),
      ],
    ),

    const ToolDef(
      id: 'platforms',
      num: '02',
      group: 'Account info',
      title: 'Platform Binds',
      small: 'Linked third-party accounts',
      desc: 'Which third-party platforms are linked, and which can still be linked.',
      icon: Icons.people_outline,
      tone: 'cyan',
      keys: 'bound accounts platform binds',
      steps: <ToolStep>[
        ToolStep(
          title: 'Account token',
          fields: <FieldDef>[_fToken],
          action: ToolAction(
            api: '/api/platforms',
            label: 'Fetch platforms',
            progress: 'Reading platform info…',
          ),
          finalStep: true,
        ),
      ],
    ),

    const ToolDef(
      id: 'history',
      num: '03',
      group: 'Account info',
      title: 'Get Login History',
      small: 'Devices & sessions',
      desc: 'Past sessions with device, architecture and memory details.',
      icon: Icons.schedule,
      tone: 'ok',
      keys: 'login history devices sessions',
      steps: <ToolStep>[
        ToolStep(
          title: 'Token',
          fields: <FieldDef>[_fTokenJ],
          action: ToolAction(
            api: '/api/history',
            label: 'Fetch history',
            progress: 'Resolving session & fetching records…',
          ),
          finalStep: true,
        ),
      ],
    ),

    const ToolDef(
      id: 'owner',
      num: '04',
      group: 'Account info',
      title: 'Owner Details',
      small: 'Developer information',
      desc: 'Developer, channel and version information for this build.',
      icon: Icons.star_outline,
      tone: 'magenta',
      keys: 'owner developer details info',
      steps: <ToolStep>[
        ToolStep(
          title: 'About',
          fields: <FieldDef>[],
          action: ToolAction(
            api: '/api/owner',
            label: 'Show details',
            progress: 'Loading…',
          ),
          finalStep: true,
        ),
      ],
    ),

    /* ------------------------------------------------------- bind actions */
    ToolDef(
      id: 'bind-email',
      num: '05',
      group: 'Bind actions',
      title: 'Bind Email',
      small: 'Attach a recovery email',
      desc: 'Attach a recovery email using the OTP + security-code flow.',
      icon: Icons.mail_outline,
      tone: 'violet',
      keys: 'bind email new otp',
      steps: <ToolStep>[
        ToolStep(
          title: 'Account',
          fields: const <FieldDef>[_fToken],
          action: const ToolAction(
            api: '/api/bind-info',
            label: 'Load account',
            progress: 'Loading account…',
          ),
          next: (d) => d['ok'] == true
              ? const NextResult.next(1)
              : const NextResult.stop('Could not load',
                  'The account could not be resolved with this token.'),
        ),
        const ToolStep(
          title: 'New email',
          fields: <FieldDef>[_fEmailFresh],
          action: ToolAction(
            api: '/api/email/send-otp',
            label: 'Send OTP',
            progress: 'Sending OTP…',
            inline: 'email',
            okMsg: 'OTP sent — check the inbox',
          ),
        ),
        const ToolStep(
          title: 'Verify OTP',
          fields: <FieldDef>[_fOtp],
          action: ToolAction(
            api: '/api/email/verify-otp',
            label: 'Verify OTP',
            progress: 'Verifying code…',
            inline: 'otp',
            okMsg: 'OTP verified',
          ),
        ),
        const ToolStep(
          title: 'Security code',
          fields: <FieldDef>[_fSec, _fVerifier],
          action: ToolAction(
            api: '/api/email/create-bind',
            label: 'Create bind request',
            progress: 'Binding…',
          ),
          finalStep: true,
        ),
      ],
    ),

    ToolDef(
      id: 'unbind',
      num: '06',
      group: 'Bind actions',
      title: 'Unbind Email',
      small: 'Remove recovery email',
      desc: 'Remove the recovery email after identity verification.',
      icon: Icons.link_off,
      tone: 'magenta',
      keys: 'unbind remove email',
      steps: <ToolStep>[
        ToolStep(
          title: 'Account',
          fields: const <FieldDef>[_fToken],
          action: const ToolAction(
            api: '/api/bind-info',
            label: 'Load account',
            progress: 'Loading account…',
          ),
          next: (d) {
            if (d['ok'] != true) {
              return const NextResult.stop(
                  'Could not load', 'The account could not be resolved.');
            }
            final email = '${d['email'] ?? ''}';
            if (email.isEmpty) {
              return const NextResult.stop('No email',
                  'This account has no bound email to remove.');
            }
            return NextResult.nextOk(1, 'Email found: $email');
          },
        ),
        ToolStep(
          title: 'Method',
          fields: const <FieldDef>[_fMethod],
          action: ToolAction(
            api: (Map<String, dynamic> probe) =>
                '${probe['method'] ?? 'otp'}' == 'otp' ? '/api/email/send-otp' : null,
            label: 'Continue',
            progress: 'Sending OTP…',
          ),
          next: (d) => '${d['method'] ?? 'otp'}' == 'otp'
              ? const NextResult.next(2)
              : const NextResult.next(3),
        ),
        const ToolStep(
          title: 'Email OTP',
          fields: <FieldDef>[_fOtp],
          action: ToolAction(
            api: '/api/identity/verify',
            label: 'Verify identity',
            progress: 'Verifying…',
            inline: 'otp',
            okMsg: 'Identity verified',
          ),
        ),
        const ToolStep(
          title: 'Security code',
          fields: <FieldDef>[_fCode],
          action: ToolAction(
            api: '/api/identity/verify',
            label: 'Verify identity',
            progress: 'Verifying…',
            inline: 'code',
            okMsg: 'Identity verified',
          ),
        ),
        const ToolStep(
          title: 'Confirm',
          fields: <FieldDef>[],
          action: ToolAction(
            api: '/api/email/unbind',
            label: 'Confirm unbind',
            progress: 'Unbinding…',
          ),
          finalStep: true,
        ),
      ],
    ),

    ToolDef(
      id: 'change-email',
      num: '07',
      group: 'Bind actions',
      title: 'Change Bind Email',
      small: 'Rebind to a new address',
      desc: 'Rebind the account to a brand-new recovery address.',
      icon: Icons.swap_horiz,
      tone: 'ok',
      keys: 'change rebind swap email',
      steps: <ToolStep>[
        ToolStep(
          title: 'Account',
          fields: const <FieldDef>[_fToken],
          action: const ToolAction(
            api: '/api/bind-info',
            label: 'Load account',
            progress: 'Loading account…',
          ),
          next: (d) {
            if (d['ok'] != true) {
              return const NextResult.stop(
                  'Could not load', 'The account could not be resolved.');
            }
            final email = '${d['email'] ?? ''}';
            if (email.isEmpty) {
              return const NextResult.stop(
                  'Nothing to change', 'Bind an email first — nothing to change.');
            }
            return NextResult.nextOk(1, 'Current email: $email');
          },
        ),
        ToolStep(
          title: 'Method',
          fields: const <FieldDef>[_fMethod],
          action: ToolAction(
            api: (Map<String, dynamic> probe) =>
                '${probe['method'] ?? 'otp'}' == 'otp' ? '/api/email/send-otp' : null,
            label: 'Continue',
            progress: 'Sending OTP…',
          ),
          next: (d) => '${d['method'] ?? 'otp'}' == 'otp'
              ? const NextResult.next(2)
              : const NextResult.next(3),
        ),
        const ToolStep(
          title: 'Old email OTP',
          fields: <FieldDef>[_fOtp],
          action: ToolAction(
            api: '/api/identity/verify',
            label: 'Verify identity',
            progress: 'Verifying…',
            inline: 'otp',
            okMsg: 'Identity verified',
          ),
        ),
        const ToolStep(
          title: 'Security code',
          fields: <FieldDef>[_fCode],
          action: ToolAction(
            api: '/api/identity/verify',
            label: 'Verify identity',
            progress: 'Verifying…',
            inline: 'code',
            okMsg: 'Identity verified',
          ),
        ),
        const ToolStep(
          title: 'New email',
          fields: <FieldDef>[_fEmailFresh],
          action: ToolAction(
            api: '/api/email/send-otp',
            label: 'Send OTP',
            progress: 'Sending OTP…',
            inline: 'email',
            okMsg: 'OTP sent to the new address',
          ),
        ),
        const ToolStep(
          title: 'Confirm change',
          fields: <FieldDef>[_fOtp],
          action: ToolAction(
            api: '/api/email/rebind',
            label: 'Change email',
            progress: 'Rebinding…',
            inline: 'otp',
            okMsg: 'Rebind requested',
          ),
          finalStep: true,
        ),
      ],
    ),

    const ToolDef(
      id: 'cancel',
      num: '08',
      group: 'Bind actions',
      title: 'Cancel Bind Request',
      small: 'Drop a pending request',
      desc: 'Drop a pending bind / rebind request on the account.',
      icon: Icons.cancel_outlined,
      tone: 'cyan',
      keys: 'cancel bind request',
      steps: <ToolStep>[
        ToolStep(
          title: 'Account token',
          fields: <FieldDef>[_fToken],
          action: ToolAction(
            api: '/api/email/cancel',
            label: 'Cancel request',
            progress: 'Cancelling…',
          ),
          finalStep: true,
        ),
      ],
    ),

    /* ------------------------------------------------------------ tokens */
    const ToolDef(
      id: 'eat',
      num: '09',
      group: 'Tokens',
      title: 'EAT → Access Token',
      small: 'Resolve a callback link',
      desc: 'Resolve an EAT token or a full callback URL into a usable access token.',
      icon: Icons.confirmation_number_outlined,
      tone: 'violet',
      keys: 'eat to access token convert url',
      steps: <ToolStep>[
        ToolStep(
          title: 'EAT input',
          fields: <FieldDef>[
            FieldDef(
              name: 'input',
              label: 'EAT token or URL',
              required: true,
              ph: 'https://…/callback/?eat=…   or   just the token',
            ),
          ],
          action: ToolAction(
            api: '/api/eat',
            label: 'Convert',
            progress: 'Following redirects…',
          ),
          finalStep: true,
        ),
      ],
    ),

    const ToolDef(
      id: 'jwt',
      num: '10',
      group: 'Tokens',
      title: 'Access Token → JWT',
      small: 'Generate OB56 session',
      desc: 'Run MajorLogin and generate an OB56 game session token.',
      icon: Icons.shield_outlined,
      tone: 'violet',
      keys: 'access token to jwt majorlogin session',
      steps: <ToolStep>[
        ToolStep(
          title: 'Account token',
          fields: <FieldDef>[
            FieldDef(
              name: 'token',
              label: 'Account token',
              type: 'password',
              required: true,
              ph: 'Garena access token',
            ),
          ],
          action: ToolAction(
            api: '/api/jwt',
            label: 'Generate JWT',
            progress: 'Resolving Open ID → MajorLogin…',
          ),
          finalStep: true,
        ),
      ],
    ),

    const ToolDef(
      id: 'revoke',
      num: '11',
      group: 'Tokens',
      title: 'Revoke Access Token',
      small: 'Log the session out',
      desc: 'Validate a token and immediately log the session out.',
      icon: Icons.logout,
      tone: 'magenta',
      keys: 'revoke logout token',
      steps: <ToolStep>[
        ToolStep(
          title: 'Account token',
          fields: <FieldDef>[_fToken],
          action: ToolAction(
            api: '/api/revoke',
            label: 'Revoke token',
            progress: 'Revoking session…',
          ),
          finalStep: true,
        ),
      ],
    ),

    /* ---------------------------------------------------------- security */
    ToolDef(
      id: 'ban',
      num: '12',
      group: 'Security',
      title: 'Access → Ban',
      small: 'Ban an account by token',
      desc:
          'Send an access token to the ban service. Irreversible — double check the UID first.',
      icon: Icons.block,
      tone: 'warn',
      keys: 'ban account token',
      danger: true,
      steps: <ToolStep>[
        ToolStep(
          title: 'Account token',
          fields: const <FieldDef>[_fToken],
          action: const ToolAction(
            api: '/api/bind-info',
            label: 'Verify account',
            progress: 'Checking account…',
          ),
          next: (d) {
            if (d['ok'] != true) {
              return const NextResult.stop('Invalid token',
                  'Could not resolve this token.');
            }
            final p = d['player'] is Map
                ? Map<String, dynamic>.from(d['player'] as Map)
                : <String, dynamic>{};
            final nick = '${p['nickname'] ?? ''}';
            final uid = '${p['uid'] ?? ''}';
            return NextResult.nextOk(1,
                'Account resolved${nick.isNotEmpty ? ' · $nick' : ''}${uid.isNotEmpty ? ' · $uid' : ''}');
          },
        ),
        const ToolStep(
          title: 'Confirm ban',
          fields: <FieldDef>[_fAck],
          action: ToolAction(
            api: '/api/ban',
            label: 'BAN ACCOUNT',
            progress: 'Sending ban request…',
          ),
          finalStep: true,
        ),
      ],
    ),
  ];
}

/* --------------------------------------------------------------------- api */

List<ToolDef>? _cache;

List<ToolDef> get kTools => _cache ??= _buildTools();

ToolDef? toolById(String id) {
  for (final t in kTools) {
    if (t.id == id) return t;
  }
  return null;
}

/// groups in rail order (site's tool_groups())
List<List<ToolDef>> toolGroups() {
  final out = <List<ToolDef>>[];
  final seen = <String>{};
  for (final t in kTools) {
    if (!seen.contains(t.group)) {
      seen.add(t.group);
      out.add(<ToolDef>[]);
    }
    out.last.add(t);
  }
  return out;
}
