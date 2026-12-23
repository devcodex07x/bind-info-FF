/* ==========================================================================
   JXE BIND TOOL · tools.js
   workspace: tool definitions, guided multi-step runner, result console
   ========================================================================== */
(function () {
  'use strict';

  const J = window.JXE || {};
  const qs = J.qs, qsa = J.qsa, toast = J.toast, hl = J.hl, esc = J.esc;
  const api = J.api, copyText = J.copyText;

  /* carried between steps of one tool */
  const CARRY = ['token', 'email', 'otp', 'code', 'sec_code', 'method',
                 'verifier_token', 'identity_token', 'input', 'region', 'new_email'];

  /* ------------------------------------------------------------------ ui */
  const el = {
    rail:      () => qs('#railList'),
    stage:     () => qs('#stage'),
    ico:       () => qs('#stageIco'),
    title:     () => qs('#stageTitle'),
    desc:      () => qs('#stageDesc'),
    tag:       () => qs('#stageTag'),
    stepper:   () => qs('#stepper'),
    body:      () => qs('#stageBody'),
    result:    () => qs('#stageResult'),
    rTitle:    () => qs('#resultTitle'),
    rMeta:     () => qs('#resultMeta'),
    rBody:     () => qs('#resultBody'),
    rDot:      () => qs('.result-dot')
  };

  /* ------------------------------------------------------------- renderers */
  function kv(label, value, cls) {
    const v = (value === undefined || value === null || value === '') ? '—' : value;
    return '<div class="kv"><small>' + esc(label) + '</small><b class="' + (cls || '') + '">' +
           esc(v) + '</b></div>';
  }

  function tokenBox(label, value) {
    if (!value) return '';
    return '<div class="token-box"><code>' + esc(value) + '</code>' +
           '<button class="btn btn-ghost btn-sm" data-copy="' + esc(value) + '">' +
           '<svg class="ico"><use href="#ic-copy"/></svg> Copy</button></div>' +
           '<div class="field-hint" style="margin:-8px 0 16px">' + esc(label) + '</div>';
  }

  function jsonDetails(data) {
    return '<details class="raw-details"><summary>Raw response</summary>' +
           '<pre class="json-view">' + hl(data) + '</pre></details>';
  }

  function alertBox(kind, title, msg) {
    const icon = kind === 'err' ? 'ic-xcircle' : kind === 'ok' ? 'ic-check' : 'ic-info';
    return '<div class="alert alert-' + kind + '"><svg class="ico"><use href="#' + icon + '"/></svg>' +
           '<div><b>' + esc(title) + '</b>' + esc(msg || '') + '</div></div>';
  }

  const R = {
    bindInfo(d) {
      const p = d.player || {};
      let html = '';
      html += '<div class="kv-grid">';
      html += kv('UID', p.uid, 'hl');
      html += kv('Nickname', p.nickname);
      html += kv('Region', p.region);
      html += kv('Token', d.token_valid ? 'valid ✓' : 'invalid ✗', d.token_valid ? 'ok' : 'warn');
      html += kv('Current email', d.email);
      html += kv('Pending email', d.email_to_be);
      if (d.countdown) html += kv('Confirms in', d.countdown_human);
      html += '</div>';
      html += alertBox(d.ok ? 'ok' : 'err', d.ok ? 'Bind status' : 'Failed',
                       d.ok ? (d.summary || '') : (d.error || d.summary || ''));
      html += jsonDetails(d);
      return html;
    },

    jwt(d) {
      const m = d.meta || {};
      let html = tokenBox('Game JWT token · copy it anywhere a session token is required', d.jwt);
      html += '<div class="kv-grid">';
      html += kv('UID', m.uid, 'hl');
      html += kv('Name', m.name);
      html += kv('Region', d.region || m.region);
      html += kv('Platform', m.platform || d.platform);
      html += kv('Server', d.server_url);
      html += '</div>';
      html += jsonDetails({ ok: d.ok, region: d.region, platform: d.platform, server_url: d.server_url, meta: m });
      return html;
    },

    eat(d) {
      let html = tokenBox('Access token resolved from the EAT callback', d.access_token);
      const p = d.player || {};
      html += '<div class="kv-grid">';
      html += kv('UID', p.uid, 'hl');
      html += kv('Nickname', p.nickname);
      html += kv('Region', p.region);
      html += '</div>';
      html += jsonDetails(d);
      return html;
    },

    revoke(d) {
      const p = d.player || {};
      let html = alertBox('ok', 'Session revoked', 'The access token was logged out successfully.');
      html += '<div class="kv-grid">';
      html += kv('UID', p.uid, 'hl');
      html += kv('Nickname', p.nickname);
      html += kv('Region', p.region);
      html += kv('Status', 'revoked', 'ok');
      html += '</div>';
      html += jsonDetails(d);
      return html;
    },

    history(d) {
      const p = d.player || {};
      let html = '<div class="kv-grid">';
      html += kv('Player', p.name, 'hl');
      html += kv('UID', p.uid);
      html += kv('Region', d.region);
      html += kv('Endpoint', d.host);
      html += kv('Records', d.count, 'ok');
      html += '</div>';

      if (!d.records || !d.records.length) {
        html += alertBox('info', 'No records', 'No login history was returned for this account.');
      } else {
        html += '<div style="overflow:auto;border-radius:14px;border:1px solid rgba(255,255,255,.09)">' +
                '<table class="tbl"><thead><tr>' +
                '<th>#</th><th>Last login</th><th>Device</th><th>Architecture</th><th>RAM</th>' +
                '</tr></thead><tbody>';
        d.records.forEach(r => {
          html += '<tr><td class="mono">' + r.n + '</td>' +
                  '<td class="mono"><span class="ok-dot"></span>' + esc(r.when) + '</td>' +
                  '<td>' + esc(r.device) + '</td><td>' + esc(r.arch) + '</td>' +
                  '<td class="mono">' + esc(r.ram) + ' MB</td></tr>';
        });
        html += '</tbody></table></div>';
      }
      return html;
    },

    platforms(d) {
      let html = '<div class="field-label" style="margin-bottom:10px">Bound accounts</div>';
      if (d.bound && d.bound.length) {
        html += '<div class="chips-row">' + d.bound.map(n =>
          '<span class="tag-chip"><svg class="ico"><use href="#ic-check"/></svg>' + esc(n) + '</span>').join('') + '</div>';
      } else {
        html += '<div class="chips-row"><span class="tag-chip muted">No third-party platforms bound</span></div>';
      }
      html += '<div class="field-label" style="margin:18px 0 10px">Available to link</div>';
      if (d.available && d.available.length) {
        html += '<div class="chips-row">' + d.available.map(n =>
          '<span class="tag-chip muted"><svg class="ico"><use href="#ic-plus"/></svg>' + esc(n) + '</span>').join('') + '</div>';
      } else {
        html += '<div class="chips-row"><span class="tag-chip muted">None reported</span></div>';
      }
      html += jsonDetails(d);
      return html;
    },

    owner(d) {
      const o = d.owner || {};
      let html = '<div class="kv-grid">';
      html += kv('Developer', o.developer, 'hl');
      html += kv('Telegram', o.telegram);
      html += kv('Tool', o.tool);
      html += kv('Version', o.version, 'ok');
      html += '</div>';
      html += alertBox('info', 'Special note', o.note || '');
      html += '<div class="form-actions"><a class="btn btn-ghost btn-sm" href="https://t.me/Jahid_x_Empire" target="_blank" rel="noopener">' +
              '<svg class="ico"><use href="#ic-send"/></svg> Open channel</a></div>';
      return html;
    },

    ban(d) {
      let html = alertBox(d.ok ? 'ok' : 'err',
                          d.ok ? 'Ban request sent' : 'Ban failed',
                          d.message || d.error || '');
      const dt = d.data || {};
      let rows = Object.keys(dt).filter(k => k.charAt(0) !== '_').slice(0, 8);
      if (rows.length) {
        html += '<div class="kv-grid">';
        rows.forEach(k => {
          const v = dt[k];
          if (v !== null && typeof v === 'object') return;
          html += kv(k.replace(/_/g, ' '), String(v), k === 'ok' ? 'ok' : '');
        });
        html += '</div>';
      }
      html += jsonDetails(d);
      return html;
    },

    generic(d) {
      const rows = Object.keys(d).filter(k => k.charAt(0) !== '_');
      let html = '<div class="kv-grid">';
      rows.slice(0, 8).forEach(k => {
        const v = d[k];
        if (v !== null && typeof v === 'object') return;
        html += kv(k.replace(/_/g, ' '), String(v), k === 'ok' ? 'ok' : '');
      });
      html += '</div>';
      html += alertBox(d.ok ? 'ok' : 'err', d.ok ? 'Completed' : 'Failed',
                       d.error || (d.summary || ''));
      html += jsonDetails(d);
      return html;
    }
  };

  /* --------------------------------------------------------- tool recipes */
  const F = {
    token: { name: 'token', label: 'Access Token', type: 'password', required: true,
             ph: 'Paste the Garena access token', hint: 'Also accepts an EAT link in utilities.' },
    email: { name: 'email', label: 'Email address', type: 'text', required: true,
             ph: 'name@example.com' },
    otp:   { name: 'otp', label: 'OTP code', type: 'text', required: true,
             ph: '6-digit code from the email' },
    code:  { name: 'code', label: 'Security code', type: 'password', required: true,
             ph: '6-digit secondary password' },
    sec:   { name: 'sec_code', label: 'New security code', type: 'password', required: true,
             ph: 'exactly 6 digits', hint: 'This becomes the account secondary password.' },
    method: { name: 'method', label: 'Verification method', type: 'select', value: 'otp',
              options: [['otp', 'Email OTP (code sent to the bound address)'],
                        ['code', '6-digit security code']] }
  };

  const TOOLS = {
    'bind-info': {
      title: 'Check Bind Info', tag: 'Account', icon: 'ic-search',
      desc: 'UID, nickname, region and the recovery-email status of an account.',
      steps: [{
        title: 'Account token',
        fields: [F.token],
        action: { api: '/api/bind-info', label: 'Check status', progress: 'Fetching bind info…' },
        final: true, render: R.bindInfo
      }]
    },

    'bind-email': {
      title: 'Bind Email', tag: 'Recovery', icon: 'ic-mail',
      desc: 'Attach a recovery email using the OTP + security-code flow.',
      steps: [
        { title: 'Account', fields: [F.token],
          action: { api: '/api/bind-info', label: 'Load account', progress: 'Loading account…' },
          next: d => { if (!d.ok) return null; toast('ok', 'Account loaded', d.summary || 'Ready.'); return 1; } },
        { title: 'New email', fields: [{ ...F.email, noCarry: true }],
          action: { api: '/api/email/send-otp', label: 'Send OTP', progress: 'Sending OTP…',
                    inline: 'email', okMsg: 'OTP sent — check the inbox' } },
        { title: 'Verify OTP', fields: [F.otp],
          action: { api: '/api/email/verify-otp', label: 'Verify OTP', progress: 'Verifying code…',
                    inline: 'otp', okMsg: 'OTP verified' } },
        { title: 'Security code', fields: [F.sec,
            { name: 'verifier_token', label: 'Verifier token', type: 'text', optional: true,
              valueFrom: 'verifier_token', ph: 'auto-filled from the previous step' }],
          action: { api: '/api/email/create-bind', label: 'Create bind request', progress: 'Binding…' },
          final: true, render: R.generic }
      ]
    },

    'unbind': {
      title: 'Unbind Email', tag: 'Recovery', icon: 'ic-unlink',
      desc: 'Remove the recovery email after identity verification.',
      steps: [
        { title: 'Account', fields: [F.token],
          action: { api: '/api/bind-info', label: 'Load account', progress: 'Loading account…' },
          next: d => {
            if (!d.ok) return null;
            if (!d.email) { toast('err', 'No email', 'This account has no bound email to remove.'); return null; }
            toast('ok', 'Email found', d.email);
            return 1;
          } },
        { title: 'Method', fields: [F.method],
          action: { api: s => s.method === 'otp' ? '/api/email/send-otp' : null,
                    label: 'Continue', progress: 'Sending OTP…' },
          next: s => (s.method === 'otp' ? 2 : 3) },
        { title: 'Email OTP', fields: [F.otp],
          action: { api: '/api/identity/verify', label: 'Verify identity', progress: 'Verifying…',
                    inline: 'otp', okMsg: 'Identity verified' } },
        { title: 'Security code', fields: [F.code],
          action: { api: '/api/identity/verify', label: 'Verify identity', progress: 'Verifying…',
                    inline: 'code', okMsg: 'Identity verified' } },
        { title: 'Confirm', fields: [],
          action: { api: '/api/email/unbind', label: 'Confirm unbind', progress: 'Unbinding…' },
          final: true, render: R.generic }
      ]
    },

    'change-email': {
      title: 'Change Bind Email', tag: 'Recovery', icon: 'ic-swap',
      desc: 'Rebind the account to a brand-new recovery address.',
      steps: [
        { title: 'Account', fields: [F.token],
          action: { api: '/api/bind-info', label: 'Load account', progress: 'Loading account…' },
          next: d => {
            if (!d.ok) return null;
            if (!d.email) { toast('err', 'No email', 'Bind an email first — nothing to change.'); return null; }
            toast('ok', 'Current email', d.email);
            return 1;
          } },
        { title: 'Method', fields: [F.method],
          action: { api: s => s.method === 'otp' ? '/api/email/send-otp' : null,
                    label: 'Continue', progress: 'Sending OTP…' },
          next: s => (s.method === 'otp' ? 2 : 3) },
        { title: 'Old email OTP', fields: [F.otp],
          action: { api: '/api/identity/verify', label: 'Verify identity', progress: 'Verifying…',
                    inline: 'otp', okMsg: 'Identity verified' } },
        { title: 'Security code', fields: [F.code],
          action: { api: '/api/identity/verify', label: 'Verify identity', progress: 'Verifying…',
                    inline: 'code', okMsg: 'Identity verified' } },
        { title: 'New email', fields: [{ ...F.email, noCarry: true }],
          action: { api: '/api/email/send-otp', label: 'Send OTP', progress: 'Sending OTP…',
                    inline: 'email', okMsg: 'OTP sent to the new address' } },
        { title: 'Confirm change', fields: [F.otp],
          action: { api: '/api/email/rebind', label: 'Change email', progress: 'Rebinding…',
                    inline: 'otp', okMsg: 'Rebind requested' },
          final: true, render: R.generic }
      ]
    },

    'cancel': {
      title: 'Cancel Bind Request', tag: 'Recovery', icon: 'ic-xcircle',
      desc: 'Drop a pending bind / rebind request on the account.',
      steps: [{
        title: 'Account token', fields: [F.token],
        action: { api: '/api/email/cancel', label: 'Cancel request', progress: 'Cancelling…' },
        final: true, render: R.generic
      }]
    },

    'eat': {
      title: 'EAT → Access Token', tag: 'Tokens', icon: 'ic-ticket',
      desc: 'Resolve an EAT token or a full callback URL into a usable access token.',
      steps: [{
        title: 'EAT input', fields: [{
          name: 'input', label: 'EAT token or URL', type: 'text', required: true,
          ph: 'https://…/callback/?eat=…   or   just the token', full: true
        }],
        action: { api: '/api/eat', label: 'Convert', progress: 'Following redirects…' },
        final: true, render: R.eat
      }]
    },

    'revoke': {
      title: 'Revoke Access Token', tag: 'Tokens', icon: 'ic-logout',
      desc: 'Validate a token and immediately log the session out.',
      steps: [{
        title: 'Account token', fields: [F.token],
        action: { api: '/api/revoke', label: 'Revoke token', progress: 'Revoking session…' },
        final: true, render: R.revoke
      }]
    },

    'history': {
      title: 'Get Login History', tag: 'Insights', icon: 'ic-clock',
      desc: 'Past sessions with device, architecture and memory details.',
      steps: [{
        title: 'Token', fields: [{ ...F.token, ph: 'Access token or a game JWT (ey…)' }],
        action: { api: '/api/history', label: 'Fetch history', progress: 'Resolving session & fetching records…' },
        final: true, render: R.history
      }]
    },

    'platforms': {
      title: 'Platform Binds', tag: 'Insights', icon: 'ic-users',
      desc: 'Which third-party platforms are linked, and which can still be linked.',
      steps: [{
        title: 'Account token', fields: [F.token],
        action: { api: '/api/platforms', label: 'Fetch platforms', progress: 'Reading platform info…' },
        final: true, render: R.platforms
      }]
    },

    'jwt': {
      title: 'Access Token → JWT', tag: 'Session', icon: 'ic-shield',
      desc: 'Run MajorLogin and generate an OB56 game session token.',
      steps: [{
        title: 'Account token', fields: [{ ...F.token, ph: 'Garena access token' }],
        action: { api: '/api/jwt', label: 'Generate JWT', progress: 'Resolving Open ID → MajorLogin…' },
        final: true, render: R.jwt
      }]
    },

    'owner': {
      title: 'Owner Details', tag: 'Info', icon: 'ic-star',
      desc: 'Developer, channel and version information for this build.',
      steps: [{
        title: 'About', fields: [],
        action: { api: '/api/owner', label: 'Show details', progress: 'Loading…' },
        final: true, render: R.owner
      }]
    },

    'ban': {
      title: 'Access → Ban', tag: 'Danger', icon: 'ic-ban',
      desc: 'Send an access token to the ban service. Irreversible — double check the UID first.',
      danger: true,
      steps: [
        { title: 'Account token', fields: [F.token],
          action: { api: '/api/bind-info', label: 'Verify account', progress: 'Checking account…' },
          next: d => {
            if (!d.ok) { toast('err', 'Invalid token', d.error || 'Could not resolve this token.'); return null; }
            toast('ok', 'Account resolved', (d.player && d.player.nickname ? d.player.nickname + ' · ' : '') + (d.player && d.player.uid ? d.player.uid : ''));
            return 1;
          } },
        { title: 'Confirm ban', fields: [
            { name: 'ack', label: 'I understand this action is irreversible and I own this account',
              type: 'checkbox', required: true,
              ph: 'Tick to enable the ban button', hint: 'The request will not be sent until this is confirmed.' }],
          action: { api: '/api/ban', label: 'BAN ACCOUNT', progress: 'Sending ban request…' },
          final: true, render: R.ban }
      ]
    }
  };

  /* ------------------------------------------------------------ state */
  let currentId = null;
  let S = { step: 0, data: {}, tool: null, stepValues: {} };

  function tool() { return TOOLS[currentId]; }

  /* ------------------------------------------------------------ fields */
  function fieldHtml(f, value) {
    const id = 'f_' + f.name;
    const val = value === undefined || value === null ? (f.value || '') : value;
    const req = f.required ? '<span class="req">*</span>' : (f.optional ? '<span class="opt">optional</span>' : '');
    let control = '';

    if (f.type === 'select') {
      control = '<select class="input" id="' + id + '" name="' + f.name + '">' +
        (f.options || []).map(o =>
          '<option value="' + esc(o[0]) + '"' + (String(val) === String(o[0]) ? ' selected' : '') + '>' +
          esc(o[1]) + '</option>').join('') + '</select>';
    } else if (f.type === 'checkbox') {
      const on = val === true || val === '1' || val === 1 || f.value === true;
      control = '<label class="trow big ack-row">' +
        '<span class="ti-body"><b>' + esc(f.label) + '</b><small>' + esc(f.ph || '') + '</small></span>' +
        '<input type="checkbox" class="switch" id="' + id + '" name="' + f.name + '" value="1"' +
        (on ? ' checked' : '') + '>' +
        '<span class="sw-track"><span class="sw-knob"></span></span></label>';
      return '<div class="field full" data-field="' + f.name + '">' + control +
             (f.hint ? '<span class="field-hint">' + esc(f.hint) + '</span>' : '') + '</div>';
    } else {
      const type = f.type === 'password' ? 'password' : 'text';
      let cls = 'input';
      let side = '';
      if (f.type === 'password') {
        cls += ' has-side';
        side = '<span class="input-side"><button type="button" class="icon-btn" data-reveal="' + id + '" title="Show / hide">' +
               '<svg class="ico"><use href="#ic-eye"/></svg></button></span>';
      }
      control = '<span class="input-wrap" style="display:flex">' +
                '<input class="' + cls + '" id="' + id + '" name="' + f.name + '" type="' + type + '"' +
                ' value="' + esc(val) + '" placeholder="' + esc(f.ph || '') + '"' +
                ' autocomplete="off" spellcheck="false">' + side + '</span>';
    }

    return '<div class="field' + (f.full ? ' full' : '') + '" data-field="' + f.name + '">' +
           '<label class="field-label" for="' + id + '">' + esc(f.label) + ' ' + req + '</label>' +
           control +
           (f.hint ? '<span class="field-hint">' + esc(f.hint) + '</span>' : '') +
           '</div>';
  }

  function stepFields(step) {
    const saved = S.stepValues[S.step] || {};
    return (step.fields || []).map(f => {
      let v = undefined;
      if (f.valueFrom && S.data[f.valueFrom] !== undefined && saved[f.name] === undefined) v = S.data[f.valueFrom];
      else if (f.name && saved[f.name] !== undefined) v = saved[f.name];
      else if (f.name && !f.noCarry && S.data[f.name] !== undefined && !f.valueFrom) v = S.data[f.name];
      else if (f.value !== undefined) v = f.value;
      return fieldHtml(f, v);
    }).join('');
  }

  /* --------------------------------------------------------- stepper */
  function paintStepper() {
    const t = tool();
    const box = el.stepper();
    if (!t || t.steps.length < 2) { box.hidden = true; box.innerHTML = ''; return; }
    box.hidden = false;
    box.innerHTML = t.steps.map((s, i) => {
      const cls = i < S.step ? 'done' : i === S.step ? 'now' : '';
      const n = i < S.step
        ? '<svg class="ico" style="width:11px;height:11px"><use href="#ic-check"/></svg>'
        : String(i + 1);
      return '<li class="' + cls + '"><span class="st-n">' + n + '</span>' + esc(s.title) + '</li>';
    }).join('');
  }

  /* ------------------------------------------------------- stage render */
  function renderStep() {
    const t = tool();
    if (!t) return;
    const step = t.steps[S.step];
    paintStepper();
    el.tag().textContent = t.steps.length < 2
      ? 'single step'
      : (step.final ? 'final step' : 'step ' + (S.step + 1));

    const inlineName = step.action && step.action.inline;
    const inlineField = inlineName ? (step.fields || []).find(f => f.name === inlineName) : null;

    let html = '<div id="stageAlert"></div><form class="form" id="stageForm" novalidate>';
    html += '<div class="form-grid">' + stepFields(step) + '</div>';

    if (inlineField) {
      /* move the action button into the input wrap of that field */
      const wrap = document.createElement('div');
      wrap.innerHTML = html;
      const target = wrap.querySelector('[data-field="' + inlineName + '"] .input-wrap');
      if (target) {
        target.classList.add('has-action-wrap');
        target.insertAdjacentHTML('beforeend',
          '<button type="submit" class="inline-action" data-run>' +
          '<svg class="ico"><use href="#ic-send"/></svg>' + esc(step.action.label) + '</button>');
        const inp = target.querySelector('.input');
        if (inp) { inp.classList.add('has-action'); inp.style.paddingRight = '150px'; }
      }
      html = wrap.innerHTML;
    }

    html += '<div class="form-actions">';
    if (!inlineField) {
      html += '<button type="submit" class="btn btn-primary" data-run>' +
              '<svg class="ico"><use href="#ic-arrow"/></svg>' + esc(step.action.label) + '</button>';
    }
    if (S.step > 0) {
      html += '<button type="button" class="btn btn-ghost" data-back>' +
              '<svg class="ico" style="transform:rotate(180deg)"><use href="#ic-arrow"/></svg> Back</button>';
    }
    html += '<span class="form-note">' + esc(t.title) + ' · step ' + (S.step + 1) + '/' + t.steps.length + '</span>';
    html += '</div></form>';

    el.body().innerHTML = html;

    const form = qs('#stageForm');
    form.addEventListener('submit', e => { e.preventDefault(); runAction(); });
    const back = qs('[data-back]', form);
    if (back) back.addEventListener('click', () => {
      S.stepValues[S.step] = collect(step);
      S.step = Math.max(0, S.step - 1);
      renderStep();
    });
    qsa('[data-reveal]', form).forEach(btn => {
      btn.addEventListener('click', () => {
        const inp = document.getElementById(btn.dataset.reveal);
        if (inp) inp.type = inp.type === 'password' ? 'text' : 'password';
      });
    });

    const first = form.querySelector('input:not([type=hidden]), select');
    if (first && !first.readOnly) setTimeout(() => first.focus(), 60);
  }

  /* -------------------------------------------------------- alert area */
  function showStageAlert(kind, title, msg) {
    const host = qs('#stageAlert');
    if (host) host.innerHTML = alertBox(kind, title, msg);
  }
  function clearStageAlert() {
    const host = qs('#stageAlert');
    if (host) host.innerHTML = '';
  }

  /* -------------------------------------------------------------- run */
  function collect(step) {
    const form = qs('#stageForm');
    const out = {};
    const names = {};
    if (form) {
      qsa('input, select', form).forEach(inp => {
        if (!inp.name) return;
        if (inp.type === 'checkbox') { out[inp.name] = inp.checked ? '1' : ''; names[inp.name] = true; return; }
        out[inp.name] = String(inp.value || '').trim();
        names[inp.name] = true;
      });
    }
    /* fields explicitly bound to a previous response */
    ((step && step.fields) || []).forEach(f => {
      if (f.valueFrom && !out[f.name] && S.data[f.valueFrom]) out[f.name] = S.data[f.valueFrom];
    });
    /* everything else needed downstream that the form does not collect */
    CARRY.forEach(k => {
      if (!names[k] && out[k] === undefined && S.data[k] !== undefined) out[k] = S.data[k];
    });
    return out;
  }

  function validate(values, step) {
    let ok = true;
    const scope = qs('#stageForm') || document;
    let firstMsg = '';
    (step.fields || []).forEach(f => {
      const inp = scope.querySelector('[name="' + f.name + '"]');
      if (!inp) return;
      inp.classList.remove('bad');
      const row = inp.closest ? inp.closest('.trow') : null;
      if (row) row.classList.remove('is-req');

      if (f.type === 'checkbox') {
        if (f.required && !values[f.name]) {
          if (row) row.classList.add('is-req');
          ok = false;
          firstMsg = firstMsg || ('Please confirm: ' + f.label);
        }
        return;
      }
      if (f.required && !values[f.name]) {
        inp.classList.add('bad');
        ok = false;
        firstMsg = firstMsg || (f.label + ' is required.');
        return;
      }
      if (f.name === 'sec_code' && values[f.name] && !/^\d{6}$/.test(values[f.name])) {
        inp.classList.add('bad');
        ok = false;
        firstMsg = firstMsg || 'Security code must be exactly 6 digits.';
        return;
      }
      if (f.name === 'code' && values[f.name] && !/^\d{6}$/.test(values[f.name])) {
        inp.classList.add('bad');
        ok = false;
        firstMsg = firstMsg || 'Security code must be exactly 6 digits.';
      }
    });
    if (!ok) toast('err', 'Check the form', firstMsg || 'Please fill the highlighted field(s).');
    return ok;
  }

  async function runAction() {
    const t = tool();
    if (!t) return;
    const step = t.steps[S.step];
    const values = collect(step);
    if (!validate(values, step)) return;
    S.stepValues[S.step] = values;

    const btn = qs('[data-run]');
    const original = btn ? btn.innerHTML : '';
    if (btn) {
      btn.disabled = true;
      btn.innerHTML = '<span class="spinner"></span> ' + esc(step.action.progress || 'Working…');
    }
    clearStageAlert();

    let data = null;
    /* route the request from a *copy* of the state so a failed attempt never
       corrupts what previous steps established */
    const probe = Object.assign({}, S.data, values);
    const apiPath = typeof step.action.api === 'function' ? step.action.api(probe) : step.action.api;

    try {
      if (apiPath) {
        data = await api(apiPath, values);
      } else {
        data = { ok: true, ...values };
      }
    } finally {
      if (btn) { btn.disabled = false; btn.innerHTML = original; }
    }

    if (!data || data.ok === false) {
      const msg = (data && data.error) || 'The request failed.';
      showStageAlert('err', 'Request failed', msg);
      toast('err', t.title, msg);
      J.streamLine && J.streamLine('err', currentId, msg);
      if (data && (data.raw || data.data)) {
        showResult('Raw response', data, false, data.__ms, hl(data));
        bindResultActions();
      }
      return;
    }

    /* success — commit values + response tokens into the shared step state */
    Object.assign(S.data, values);
    if (data && typeof data === 'object') {
      CARRY.forEach(k => { if (data[k] !== undefined && data[k] !== null && data[k] !== '') S.data[k] = data[k]; });
      if (data.verifier_token) S.data.verifier_token = data.verifier_token;
      if (data.identity_token) S.data.identity_token = data.identity_token;
      if (data.access_token) S.data.access_token = data.access_token;
    }

    J.streamLine && J.streamLine('ok', currentId, (step.action.label || 'done') + ' · ' + (data.__ms || 0) + ' ms');
    if (step.action.okMsg) toast('ok', t.title, step.action.okMsg);

    /* advance or finish */
    if (step.final) {
      const html = step.render ? step.render(data) : R.generic(data);
      showResult(t.title, data, true, data.__ms, html);
      bindResultActions();
      toast('ok', 'Completed', t.title + ' finished successfully.');
      return;
    }

    let next = step.next ? step.next(data, S) : S.step + 1;
    if (next === null || next === undefined) {
      if (typeof step.next === 'function') showStageAlert('info', 'Stopped', 'The flow stopped here.');
      return;
    }
    S.step = next;
    renderStep();

    if (typeof step.next === 'function' && data.summary) {
      showStageAlert('ok', 'Loaded', data.summary);
    }
  }

  /* ------------------------------------------------------------ result */
  function showResult(title, data, ok, ms, html) {
    const box = el.result();
    box.hidden = false;
    el.rTitle().textContent = title || 'Result';
    el.rMeta().textContent = (ok ? 'success' : 'error') + (ms ? ' · ' + ms + ' ms' : '');
    el.rDot().classList.toggle('bad', !ok);
    S.lastResult = typeof data === 'string' ? data : JSON.stringify(data, null, 2);
    el.rBody().innerHTML = html || hl(data);
    box.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
  }

  function bindResultActions() {
    const copyBtn = qs('#btnCopyResult');
    if (copyBtn && !copyBtn.dataset.bound) {
      copyBtn.dataset.bound = '1';
      copyBtn.addEventListener('click', () => copyText(S.lastResult || '', 'Result copied'));
    }
    const clearBtn = qs('#btnClearResult');
    if (clearBtn && !clearBtn.dataset.bound) {
      clearBtn.dataset.bound = '1';
      clearBtn.addEventListener('click', () => {
        el.result().hidden = true;
        el.rBody().innerHTML = '';
        S.lastResult = '';
      });
    }
    qsa('[data-copy]', el.rBody()).forEach(b => {
      b.addEventListener('click', () => copyText(b.dataset.copy, 'Token copied'));
    });
  }

  /* ------------------------------------------------------- select tool */
  function selectTool(id) {
    if (!TOOLS[id]) {
      toast('info', 'Unavailable', 'That function is currently disabled.');
      return;
    }
    /* the server marks disabled tools on the rail — honour that everywhere */
    const railBtn = document.querySelector('.tool-item[data-tool="' + id + '"]');
    if (railBtn && railBtn.disabled) {
      toast('info', 'Disabled', 'This function has been disabled by the administrator.');
      return;
    }
    currentId = id;
    S = { step: 0, data: {}, tool: id, stepValues: {} };

    const t = TOOLS[id];
    el.ico().innerHTML = '<svg class="ico"><use href="#' + t.icon + '"/></svg>';
    el.title().textContent = t.title;
    el.desc().textContent = t.desc;
    el.tag().textContent = 'step 1';
    el.result().hidden = true;
    el.rBody().innerHTML = '';

    qsa('.tool-item').forEach(b => b.classList.toggle('active', b.dataset.tool === id));
    renderStep();

    /* keep the active chip visible inside its horizontal rail (phones) */
    if (railBtn && window.innerWidth < 900) {
      try { railBtn.scrollIntoView({ behavior: 'smooth', inline: 'center', block: 'nearest' }); } catch (e) {}
    }

    try { history.replaceState(null, '', '/tools?t=' + id); } catch (e) {}
    if (window.innerWidth < 900) {
      el.stage().scrollIntoView({ behavior: 'smooth', block: 'start' });
    }
  }

  /* hide a whole group when the search filtered out every tool inside it */
  function syncGroups() {
    qsa('.rail-group').forEach(g => {
      const any = !!g.querySelector('.tool-item:not(.is-hidden)');
      g.classList.toggle('is-empty', !any);
    });
  }

  /* -------------------------------------------------------------- init */
  function init() {
    const rail = el.rail();
    if (!rail) return;

    rail.addEventListener('click', e => {
      const btn = e.target.closest('.tool-item');
      if (!btn || btn.disabled) return;
      selectTool(btn.dataset.tool);
    });

    qsa('[data-quick]').forEach(b => b.addEventListener('click', () => selectTool(b.dataset.quick)));

    const search = qs('#toolSearch');
    if (search) {
      search.addEventListener('input', () => {
        const q = search.value.trim().toLowerCase();
        qsa('.tool-item').forEach(item => {
          const hay = ((item.dataset.keys || '') + ' ' + item.textContent).toLowerCase();
          item.classList.toggle('is-hidden', !!q && hay.indexOf(q) === -1);
        });
        syncGroups();
      });
    }

    bindResultActions();

    let preset = null;
    try {
      const url = new URL(location.href);
      preset = url.searchParams.get('t');
      if (!preset) preset = sessionStorage.getItem('jxe_tool');
      sessionStorage.removeItem('jxe_tool');
    } catch (e) {}

    if (preset && TOOLS[preset]) selectTool(preset);
    else {
      /* idle state already in the markup */
      el.ico().innerHTML = '<svg class="ico"><use href="#ic-layers"/></svg>';
    }
  }

  document.addEventListener('DOMContentLoaded', init);
})();
