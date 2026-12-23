/* ==========================================================================
   DC BIND TOOL · admin.js
   console: tabs, live stats, config editing, theme preview, logs
   ========================================================================== */
(function () {
  'use strict';

  const qs = (s, r) => (r || document).querySelector(s);
  const qsa = (s, r) => Array.prototype.slice.call((r || document).querySelectorAll(s));
  const CFGURL = '/admin/api/config';

  let CSRF = '';
  let AUTHED = false;       /* true only on the signed-in dashboard */
  let DIRTY = false;
  let base = null;          /* snapshot of the last saved config */
  let statTimer = null;

  /* ---------------------------------------------------------------- util */
  function toast(kind, title, msg) {
    if (window.DC && window.DC.toast) return window.DC.toast(kind, title, msg);
    console.log('[' + kind + '] ' + title + ' — ' + msg);
  }

  async function post(url, payload) {
    const r = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'X-CSRF-Token': CSRF },
      body: JSON.stringify(payload || {})
    });
    let data = null;
    try { data = await r.json(); } catch (e) { data = { ok: false, error: 'Bad response (' + r.status + ')' }; }
    if (r.status === 401) {
      if (AUTHED) location.reload();
      throw new Error('Not signed in');
    }
    if (r.status === 403 && data && data.error && /csrf/i.test(data.error)) {
      try {
        const c = await (await fetch(CFGURL)).json();
        if (c.csrf) CSRF = c.csrf;
      } catch (e) {}
      throw new Error('CSRF refreshed — press save again');
    }
    if (!r.ok || !data.ok) throw new Error((data && data.error) || ('HTTP ' + r.status));
    return data;
  }

  async function get(url) {
    const r = await fetch(url, { headers: { 'Accept': 'application/json' } });
    const data = await r.json().catch(() => ({ ok: false }));
    /* 401 on the login screen is EXPECTED — never reload there, it would loop */
    if (r.status === 401) {
      if (AUTHED) location.reload();
      throw new Error('Not signed in');
    }
    return data;
  }

  /* ------------------------------------------------------------ save bar */
  function bar(mode, msg) {
    const el = qs('#saveBar');
    if (!el) return;
    el.classList.add('is-on');
    el.classList.toggle('is-dirty', mode === 'dirty');
    el.classList.toggle('is-saved', mode === 'saved');
    if (msg !== undefined) qs('#saveMsg').textContent = msg;
  }
  function hideBar() { const el = qs('#saveBar'); if (el) el.classList.remove('is-on'); }

  function markDirty() {
    DIRTY = true;
    bar('dirty', 'You have unsaved changes');
  }

  /* -------------------------------------------------------- config read */
  function collect() {
    const cfg = {};
    qsa('[data-cfg]').forEach(inp => {
      const k = inp.getAttribute('data-cfg');
      let v = inp.value;
      if (k === 'rate_limit_per_min') v = parseInt(v, 10) || 120;
      cfg[k] = v;
    });
    qsa('[data-cfg-join]').forEach(inp => {
      cfg[inp.getAttribute('data-cfg-join')] =
        inp.value.split(',').map(s => s.trim()).filter(Boolean);
    });

    /* theme */
    cfg.theme = {};
    qsa('[data-theme]').forEach(inp => {
      cfg.theme[inp.getAttribute('data-theme')] = inp.value;
    });
    if (base && base.theme) {
      Object.keys(base.theme).forEach(k => { if (!(k in cfg.theme)) cfg.theme[k] = base.theme[k]; });
    }

    /* tool switches */
    const disabled = [];
    qsa('[data-tool-toggle]').forEach(box => { if (!box.checked) disabled.push(box.getAttribute('data-tool-toggle')); });
    cfg.disabled_tools = disabled;

    /* toggles with explicit ids */
    const en = qs('#c_maint_enabled');
    cfg.maintenance = {
      enabled: !!(en && en.checked),
      message: (qs('#c_maint_msg') || {}).value || ''
    };
    /* App control tab owns the update channel (lock fields mirror the
       Maintenance tab live — see initLockMirror, so the values are equal) */
    const updEn = qs('#c_appupd_enabled');
    if (updEn) {
      cfg.app_update = {
        enabled: !!updEn.checked,
        version: (qs('#c_appupd_version') || {}).value || '',
        url: (qs('#c_appupd_url') || {}).value || '',
        message: (qs('#c_appupd_msg') || {}).value || '',
        force: !!(qs('#c_appupd_force') && qs('#c_appupd_force').checked)
      };
    }
    const so = qs('#c_show_owner'), ss = qs('#c_show_stats');
    if (so) cfg.show_owner = !!so.checked;
    if (ss) cfg.show_stats = !!ss.checked;

    /* carry over anything we never render (defensive merge) */
    if (base) {
      Object.keys(base).forEach(k => {
        if (!(k in cfg) && k !== 'theme') cfg[k] = base[k];
      });
      if (!cfg.theme) cfg.theme = base.theme;
    }
    return cfg;
  }

  function applyThemeCss(css) {
    if (!css) return;
    css.split(';').forEach(pair => {
      const i = pair.indexOf(':');
      if (i < 0) return;
      document.body.style.setProperty(pair.slice(0, i).trim(), pair.slice(i + 1).trim());
    });
  }

  /* ------------------------------------------------------------- actions */
  async function doSave() {
    const btn = qs('#btnSave');
    if (btn) { btn.disabled = true; btn.innerHTML = '<span class="spinner"></span> Saving…'; }
    try {
      const cfg = collect();
      const data = await post(CFGURL, { cfg: cfg, csrf: CSRF });
      base = data.cfg;
      CSRF = data.csrf || CSRF;
      applyThemeCss(data.theme_css);
      DIRTY = false;
      bar('saved', 'Saved · live on every page');
      toast('ok', 'Saved', 'Configuration applied successfully.');
      setTimeout(() => { if (!DIRTY) hideBar(); }, 2600);
      /* reload once so the server-rendered rail / branding matches */
      setTimeout(() => { if (!DIRTY) location.reload(); }, 900);
    } catch (e) {
      toast('err', 'Save failed', e.message || String(e));
      bar('dirty', 'Save failed — ' + (e.message || ''));
    } finally {
      if (btn) { btn.disabled = false; btn.innerHTML = '<svg class="ico"><use href="#ic-save"/></svg> Save changes'; }
    }
  }

  async function discard() {
    try {
      const d = await get(CFGURL);
      base = d.cfg;
      CSRF = d.csrf || CSRF;
      DIRTY = false;
      hideBar();
      location.reload();
    } catch (e) { location.reload(); }
  }

  async function resetAll() {
    if (!confirm('Reset every setting to factory defaults and clear the counters?')) return;
    try {
      const d = await post('/admin/api/reset', { csrf: CSRF });
      CSRF = d.csrf || CSRF;
      applyThemeCss(d.theme_css);
      toast('ok', 'Reset complete', 'Defaults restored.');
      setTimeout(() => location.reload(), 700);
    } catch (e) { toast('err', 'Reset failed', e.message || String(e)); }
  }

  async function changePassword() {
    const a = qs('#pw1'), b = qs('#pw2');
    if (!a || !b) return;
    if (a.value.length < 8) return toast('err', 'Too short', 'Password must be at least 8 characters.');
    if (a.value !== b.value) return toast('err', 'Mismatch', 'Both passwords must match.');
    try {
      await post('/admin/api/password', { password: a.value, confirm: b.value, csrf: CSRF });
      a.value = ''; b.value = '';
      toast('ok', 'Updated', 'Admin password changed. Use it next login.');
    } catch (e) { toast('err', 'Failed', e.message || String(e)); }
  }

  async function extendSession() {
    try {
      const d = await post('/admin/api/session', { csrf: CSRF });
      toast('ok', 'Session extended', 'Valid for another 12 hours (' + d.expires_in + 's).');
    } catch (e) { toast('err', 'Failed', e.message || String(e)); }
  }

  /* --------------------------------------------------------------- theme */
  function previewTheme() {
    qsa('[data-theme]').forEach(inp => {
      document.body.style.setProperty('--' + inp.getAttribute('data-theme'), inp.value);
      const code = inp.parentNode.querySelector('code');
      if (code) code.textContent = inp.value.toUpperCase();
    });
    const tp = qs('#themePreview');
    if (tp) { tp.style.animation = 'none'; void tp.offsetWidth; tp.style.animation = 'panelIn .4s ease'; }
  }
  function revertTheme() {
    if (!base) return;
    qsa('[data-theme]').forEach(inp => {
      const k = inp.getAttribute('data-theme');
      if (base.theme && base.theme[k]) {
        inp.value = base.theme[k];
        document.body.style.setProperty('--' + k, base.theme[k]);
        const code = inp.parentNode.querySelector('code');
        if (code) code.textContent = base.theme[k].toUpperCase();
      }
    });
    markDirty();
  }

  /* --------------------------------------------------------------- stats */
  function fmtDur(s) {
    const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600),
          m = Math.floor((s % 3600) / 60), sec = s % 60;
    if (d) return d + 'd ' + h + 'h';
    if (h) return h + 'h ' + m + 'm';
    if (m) return m + 'm ' + sec + 's';
    return sec + 's';
  }

  function paintStats(d) {
    const set = (id, v) => { const el = qs(id); if (el) el.textContent = v; };
    set('#stUptime', fmtDur(d.uptime || 0));
    set('#stReq', (d.counts && d.counts.requests || 0).toLocaleString());
    set('#stApi', (d.counts && d.counts.api || 0).toLocaleString());
    set('#stErr', (d.counts && d.counts.errors || 0).toLocaleString());

    const rc = qs('[data-req-count]');
    if (rc) rc.textContent = (d.counts && d.counts.requests || 0).toLocaleString();

    /* tool usage bars */
    const host = qs('#stTools');
    if (host) {
      const tools = d.tools || {};
      const keys = Object.keys(tools);
      if (!keys.length) {
        host.innerHTML = '<p class="muted">No tool calls recorded yet in this process.</p>';
      } else {
        const max = Math.max.apply(null, keys.map(k => tools[k]));
        host.innerHTML = keys.map(k => {
          const pct = Math.max(4, Math.round((tools[k] / max) * 100));
          return '<div class="urow"><b>' + k + '</b><span class="ubar"><i style="width:' + pct + '%"></i></span>' +
                 '<span>' + tools[k] + '</span></div>';
        }).join('');
      }
    }

    /* runtime summary */
    const sum = qs('#stSummary');
    if (sum) {
      const c = d.cfg_summary || {};
      const rows = [
        ['API mode', c.api_mode],
        ['Maintenance', c.maintenance ? 'ON' : 'off'],
        ['Disabled tools', (c.disabled_tools || []).length ? c.disabled_tools.join(', ') : 'none'],
        ['Rate limit', (c.rate_limit_per_min || 0) + ' / min / IP'],
        ['Allowed origins', (c.allowed_origins || []).length ? c.allowed_origins.join(', ') : 'this site only'],
        ['Uptime', fmtDur(d.uptime || 0)]
      ];
      sum.innerHTML = rows.map(r =>
        '<div class="kv"><small>' + r[0] + '</small><b>' + String(r[1] == null ? '—' : r[1]) + '</b></div>').join('');
    }

    /* log table */
    const body = qs('#logBody');
    if (body) {
      const log = d.log || [];
      const cnt = qs('#logCount');
      if (cnt) cnt.textContent = log.length ? (log.length + ' newest entries') : '';
      if (!log.length) {
        body.innerHTML = '<tr><td colspan="6" class="muted">No requests recorded yet.</td></tr>';
      } else {
        body.innerHTML = log.slice(0, 80).map(r => {
          const cls = r.status >= 500 ? 'st-5' : r.status >= 400 ? 'st-4' : 'st-2';
          const t = new Date(r.t);
          const hh = String(t.getHours()).padStart(2, '0') + ':' +
                     String(t.getMinutes()).padStart(2, '0') + ':' +
                     String(t.getSeconds()).padStart(2, '0');
          return '<tr><td>' + hh + '</td><td>' + r.path + '</td>' +
                 '<td class="' + cls + '">' + r.status + '</td>' +
                 '<td>' + r.ms + '</td><td>' + (r.tool || '—') + '</td><td>' + r.ip + '</td></tr>';
        }).join('');
      }
    }
  }

  async function refreshStats() {
    try { paintStats(await get('/admin/api/stats')); }
    catch (e) { /* ignore — next tick retries */ }
  }

  /* ---------------------------------------------------------------- tabs */
  function initTabs() {
    qsa('.atab').forEach(btn => {
      btn.addEventListener('click', () => {
        const id = btn.getAttribute('data-tab');
        qsa('.atab').forEach(b => b.classList.toggle('is-active', b === btn));
        qsa('.apanel').forEach(p => p.classList.toggle('is-active', p.getAttribute('data-panel') === id));
        btn.scrollIntoView({ behavior: 'smooth', block: 'nearest', inline: 'center' });
        if (id === 'logs' || id === 'overview') refreshStats();
      });
    });
  }

  /* ---------------------------------------------------------- init guards */
  function initDirtyTracking() {
    qsa('[data-cfg], [data-cfg-join], [data-theme], [data-tool-toggle]').forEach(inp => {
      inp.addEventListener('input', markDirty);
      inp.addEventListener('change', markDirty);
    });
    ['#c_maint_enabled', '#c_maint_msg', '#c_show_owner', '#c_show_stats',
     '#c_appupd_enabled', '#c_appupd_version', '#c_appupd_url', '#c_appupd_msg',
     '#c_appupd_force'].forEach(sel => {
      const el = qs(sel);
      if (el) { el.addEventListener('input', markDirty); el.addEventListener('change', markDirty); }
    });
    initLockMirror();
    qsa('[data-theme]').forEach(inp => {
      inp.addEventListener('input', () => {
        const code = inp.parentNode.querySelector('code');
        if (code) code.textContent = inp.value.toUpperCase();
      });
    });
  }

  function initReveal() {
    qsa('[data-reveal]').forEach(btn => {
      btn.addEventListener('click', () => {
        const inp = document.getElementById(btn.getAttribute('data-reveal'));
        if (inp) inp.type = inp.type === 'password' ? 'text' : 'password';
      });
    });
  }

  /* the lock lives in two tabs (Maintenance + App control) — keep both
     widgets showing the same value no matter which one you flip */
  function initLockMirror() {
    const a = qs('#c_maint_enabled'), b = qs('#c_app_lock');
    const ma = qs('#c_maint_msg'), mb = qs('#c_app_lock_msg');
    if (a && b) {
      a.addEventListener('change', () => { b.checked = a.checked; markDirty(); });
      b.addEventListener('change', () => { a.checked = b.checked; markDirty(); });
    }
    if (ma && mb) {
      ma.addEventListener('input', () => { mb.value = ma.value; });
      mb.addEventListener('input', () => { ma.value = mb.value; });
    }
  }

  function init() {
    const shell = qs('.admin-shell');
    if (!shell && !qs('.auth-card')) return;

    initReveal();
    initTabs();

    const cfgEl = qs('#csrfToken');
    if (cfgEl) { CSRF = cfgEl.value; AUTHED = true; }

    /* LOGIN SCREEN: nothing else to wire up — fetching /admin/api/config here
       would only return 401 and used to trigger a reload loop. */
    if (!shell) return;

    /* first load: pull the authoritative config (also gives us the csrf) */
    get(CFGURL).then(d => {
      CSRF = d.csrf || CSRF;
      base = d.cfg;
      refreshStats();
      initDirtyTracking();
    }).catch(() => {});

    const saveBtn = qs('#btnSave'); if (saveBtn) saveBtn.addEventListener('click', doSave);
    const disc = qs('#btnDiscard'); if (disc) disc.addEventListener('click', discard);
    const rst = qs('#btnReset'); if (rst) rst.addEventListener('click', resetAll);
    const pw = qs('#btnPassword'); if (pw) pw.addEventListener('click', changePassword);
    const ext = qs('#btnExtend'); if (ext) ext.addEventListener('click', extendSession);
    const lg = qs('#btnRefreshLog'); if (lg) lg.addEventListener('click', refreshStats);
    const pv = qs('#btnPreviewTheme'); if (pv) pv.addEventListener('click', previewTheme);
    const rv = qs('#btnRevertTheme'); if (rv) rv.addEventListener('click', revertTheme);

    /* keep stats fresh while the console is open */
    if (qs('.admin-shell')) {
      statTimer = setInterval(refreshStats, 6000);
      document.addEventListener('visibilitychange', () => {
        if (document.hidden) { clearInterval(statTimer); statTimer = null; }
        else if (!statTimer) { refreshStats(); statTimer = setInterval(refreshStats, 6000); }
      });
      window.addEventListener('beforeunload', e => {
        if (DIRTY) { e.preventDefault(); e.returnValue = ''; }
      });
    }
  }

  document.addEventListener('DOMContentLoaded', init);
})();
