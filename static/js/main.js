/* ==========================================================================
   JXE BIND TOOL · main.js
   shared: navigation, realtime widgets, 3D tilt, toasts, helpers
   ========================================================================== */
(function () {
  'use strict';

  const qs  = (s, r) => (r || document).querySelector(s);
  const qsa = (s, r) => Array.prototype.slice.call((r || document).querySelectorAll(s));

  /* ---------------------------------------------------------------- toasts */
  function toast(type, title, message) {
    const host = qs('#toasts');
    if (!host) return;
    const el = document.createElement('div');
    el.className = 'toast ' + (type || 'info');
    const icon = type === 'err' ? 'ic-xcircle' : type === 'ok' ? 'ic-check' : 'ic-info';
    el.innerHTML =
      '<svg class="ico"><use href="#' + icon + '"/></svg>' +
      '<div><b></b><p></p></div>';
    el.querySelector('b').textContent = title || '';
    el.querySelector('p').textContent = message || '';
    host.appendChild(el);
    setTimeout(() => {
      el.classList.add('out');
      setTimeout(() => el.remove(), 320);
    }, 4600);
    while (host.children.length > 4) host.firstChild.remove();
  }

  /* --------------------------------------------------------------- helpers */
  function fmtDur(sec) {
    sec = Math.max(0, Math.floor(sec));
    const d = Math.floor(sec / 86400);
    const h = Math.floor((sec % 86400) / 3600);
    const m = Math.floor((sec % 3600) / 60);
    const s = sec % 60;
    if (d > 0) return d + 'd ' + h + 'h ' + m + 'm';
    if (h > 0) return h + 'h ' + m + 'm ' + s + 's';
    if (m > 0) return m + 'm ' + s + 's';
    return s + 's';
  }

  function esc(str) {
    return String(str == null ? '' : str)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  }

  /* pretty printed, syntax highlighted JSON */
  function hl(value) {
    let json;
    try {
      json = typeof value === 'string' ? value : JSON.stringify(value, null, 2);
    } catch (e) { json = String(value); }
    if (json === undefined) json = 'null';
    json = esc(json);
    return json.replace(
      /("(?:\\u[a-zA-Z0-9]{4}|\\[^u]|[^\\"])*"(\s*:)?|\b(?:true|false)\b|\bnull\b|-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)/g,
      function (m) {
        let cls = 'j-num';
        if (m.charAt(0) === '"') cls = m.charAt(m.length - 1) === ':' || /:$/.test(m) ? 'j-key' : 'j-str';
        else if (/true|false/.test(m)) cls = 'j-bool';
        else if (/null/.test(m)) cls = 'j-null';
        return '<span class="' + cls + '">' + m + '</span>';
      }
    );
  }

  async function copyText(text, okMsg) {
    try {
      if (navigator.clipboard && window.isSecureContext) {
        await navigator.clipboard.writeText(text);
      } else {
        const ta = document.createElement('textarea');
        ta.value = text;
        ta.style.position = 'fixed';
        ta.style.opacity = '0';
        document.body.appendChild(ta);
        ta.select();
        document.execCommand('copy');
        ta.remove();
      }
      toast('ok', 'Copied', okMsg || 'Copied to clipboard');
      return true;
    } catch (e) {
      toast('err', 'Copy failed', String(e.message || e));
      return false;
    }
  }

  /* ------------------------------------------------------- network helper */
  async function api(path, payload) {
    const t0 = performance.now();
    let res;
    try {
      res = await fetch(path, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'Accept': 'application/json' },
        body: JSON.stringify(payload || {})
      });
    } catch (e) {
      return { ok: false, error: 'Network error — could not reach the server', __ms: 0 };
    }
    const ms = Math.round(performance.now() - t0);
    let data = null;
    try { data = await res.json(); } catch (e) { data = null; }
    if (!data || typeof data !== 'object') {
      data = { ok: false, error: 'Unrecognized response (HTTP ' + res.status + ')' };
    }
    if (!res.ok && !data.error) data.error = 'HTTP ' + res.status;
    data.__ms = ms;
    bumpRequests(ms);
    return data;
  }

  function bumpRequests(ms) {
    try {
      const n = parseInt(localStorage.getItem('jxe_req') || '0', 10) + 1;
      localStorage.setItem('jxe_req', String(n));
      localStorage.setItem('jxe_last_ms', String(ms));
      localStorage.setItem('jxe_last_at', String(Date.now()));
    } catch (e) {}
    paintRequestCount();
  }

  function paintRequestCount() {
    let n = 0;
    try { n = parseInt(localStorage.getItem('jxe_req') || '0', 10); } catch (e) {}
    qsa('[data-req-count]').forEach(el => { el.textContent = n; });
  }

  /* ------------------------------------------------------------- realtime */
  let lastPing = null;

  function paintClock() {
    const now = new Date();
    const s = now.toLocaleTimeString([], { hour12: false });
    qsa('[data-clock]').forEach(el => { el.textContent = s; });
    qsa('[data-year]').forEach(el => { el.textContent = now.getFullYear(); });
  }

  async function pollStatus() {
    const t0 = performance.now();
    let data = null;
    try {
      const r = await fetch('/api/ping', { cache: 'no-store' });
      data = await r.json();
    } catch (e) { data = null; }
    const ms = Math.round(performance.now() - t0);

    if (data && data.ok) {
      lastPing = ms;
      qsa('[data-live-status]').forEach(el => { el.textContent = data.status || 'operational'; });
      qsa('[data-live-ping]').forEach(el => { el.textContent = ms; });
      qsa('[data-uptime]').forEach(el => { el.textContent = fmtDur(data.uptime); });
      qsa('[data-protocol]').forEach(el => { el.textContent = data.protocol || 'OB56'; });
      qsa('.live-dot').forEach(el => el.classList.remove('bad'));
      streamLine('ok', 'ping', 'api responded in ' + ms + ' ms · uptime ' + fmtDur(data.uptime));
    } else {
      qsa('[data-live-status]').forEach(el => { el.textContent = 'unreachable'; });
      qsa('[data-live-ping]').forEach(el => { el.textContent = '—'; });
      qsa('.live-dot').forEach(el => el.classList.add('bad'));
      streamLine('err', 'ping', 'api unreachable');
    }
  }

  /* -------------------------------------------------------- live terminal */
  const streamLines = [];
  const SEED = [
    ['info', 'engine', 'bind engine ready · protocol OB56 / client 1.135.4'],
    ['dim',  'crypto', 'AES-128-CBC session cipher loaded'],
    ['ok',   'proto',  'MajorLoginRes descriptor parsed'],
    ['dim',  'net',    'tls verification enabled · tokens not persisted']
  ];
  let seedIdx = 0;

  function streamLine(kind, tag, text) {
    const pre = qs('#liveStream');
    if (!pre) return;
    const time = new Date().toLocaleTimeString([], { hour12: false });
    const cls = kind === 'ok' ? 't-ok' : kind === 'err' ? 't-err' : kind === 'info' ? 't-info' : 't-dim';
    const line = document.createElement('span');
    line.innerHTML =
      '<span class="t-dim">[' + time + ']</span> ' +
      '<span class="' + cls + '">[' + esc(tag) + ']</span> ' +
      esc(text);
    pre.appendChild(document.createTextNode('\n'));
    pre.appendChild(line);
    while (pre.childNodes.length > 40) pre.removeChild(pre.firstChild);
    pre.scrollTop = pre.scrollHeight;
    streamLines.push('[' + time + '] [' + tag + '] ' + text);
    if (streamLines.length > 60) streamLines.shift();
  }

  function seedStream() {
    if (!qs('#liveStream')) return;
    const push = () => {
      if (seedIdx < SEED.length) {
        const l = SEED[seedIdx++];
        streamLine(l[0], l[1], l[2]);
        setTimeout(push, 520);
      } else {
        setInterval(() => {
          const jobs = [
            ['dim', 'net', 'keep-alive pool healthy'],
            ['info', 'session', 'stateless request handling active'],
            ['ok', 'health', 'operational · latency ' + (lastPing == null ? '—' : lastPing) + ' ms'],
            ['dim', 'cache', 'no token material written to disk']
          ];
          const j = jobs[Math.floor(Math.random() * jobs.length)];
          streamLine(j[0], j[1], j[2]);
        }, 5200);
      }
    };
    setTimeout(push, 400);
  }

  /* ------------------------------------------------------------- count-up */
  function countUp(el) {
    const target = parseInt(el.getAttribute('data-count'), 10) || 0;
    const dur = 1300;
    const start = performance.now();
    function step(t) {
      const p = Math.min(1, (t - start) / dur);
      const eased = 1 - Math.pow(1 - p, 3);
      el.textContent = Math.round(target * eased);
      if (p < 1) requestAnimationFrame(step);
    }
    requestAnimationFrame(step);
  }

  /* -------------------------------------------------------------- reveal */
  function initReveal() {
    const items = qsa('.reveal');
    if (!('IntersectionObserver' in window)) {
      items.forEach(el => el.classList.add('in'));
      return;
    }
    const io = new IntersectionObserver((entries) => {
      entries.forEach(e => {
        if (e.isIntersecting) {
          e.target.classList.add('in');
          const counter = e.target.querySelector('[data-count]');
          if (counter && counter.textContent === '0') countUp(counter);
          io.unobserve(e.target);
        }
      });
    }, { threshold: 0.12, rootMargin: '0px 0px -40px 0px' });
    items.forEach(el => io.observe(el));
  }

  /* ------------------------------------------------------- 3D mouse tilt */
  function initTilt() {
    if (window.matchMedia('(hover: none)').matches) return;
    qsa('.tilt').forEach(card => {
      let raf = null;
      card.addEventListener('pointermove', e => {
        if (raf) return;
        raf = requestAnimationFrame(() => {
          const r = card.getBoundingClientRect();
          const px = (e.clientX - r.left) / r.width - 0.5;
          const py = (e.clientY - r.top) / r.height - 0.5;
          card.style.setProperty('--ry', (px * 11).toFixed(2) + 'deg');
          card.style.setProperty('--rx', (-py * 11).toFixed(2) + 'deg');
          raf = null;
        });
      });
      card.addEventListener('pointerleave', () => {
        card.style.setProperty('--ry', '0deg');
        card.style.setProperty('--rx', '0deg');
      });
    });
  }

  /* ------------------------------------------------------------ nav logic */
  function initNav() {
    const toggle = qs('#navToggle');
    if (toggle) {
      toggle.addEventListener('click', () => {
        const open = document.body.classList.toggle('nav-open');
        toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
      });
      document.addEventListener('click', e => {
        if (!e.target.closest('.topbar-inner')) {
          document.body.classList.remove('nav-open');
          toggle.setAttribute('aria-expanded', 'false');
        }
      });
    }

    const topbar = qs('.topbar');
    const onScroll = () => {
      if (topbar) topbar.classList.toggle('scrolled', window.scrollY > 16);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();

    const page = document.body.dataset.page || 'home';
    const navKey = location.hash === '#status' ? 'status'
                 : location.hash === '#about' ? 'about'
                 : location.hash === '#features' ? 'home'
                 : page;

    qsa('[data-nav]').forEach(a => a.classList.toggle('active', a.dataset.nav === navKey));
    qsa('[data-dock]').forEach(a => a.classList.toggle('active', a.dataset.dock === navKey));
    moveDockIndicator();
    window.addEventListener('hashchange', () => {
      const k = location.hash === '#status' ? 'status' : location.hash === '#about' ? 'about' : page;
      qsa('[data-nav]').forEach(a => a.classList.toggle('active', a.dataset.nav === k));
      qsa('[data-dock]').forEach(a => a.classList.toggle('active', a.dataset.dock === k));
      moveDockIndicator();
    });
  }

  function moveDockIndicator() {
    const dock = qs('.dock');
    if (!dock) return;
    const active = qs('.dock a.active', dock);
    const ind = qs('.dock-ind', dock);
    if (!active || !ind) return;
    const links = qsa('.dock a', dock);
    const idx = links.indexOf(active);
    if (idx < 0) return;
    const style = getComputedStyle(ind);
    const padLeft = parseFloat(getComputedStyle(dock).paddingLeft) || 8;
    const gap = parseFloat(getComputedStyle(dock).columnGap) || 4;
    const width = active.getBoundingClientRect().width;
    ind.classList.add('on');
    ind.style.width = width + 'px';
    let x = padLeft;
    for (let i = 0; i < idx; i++) x += links[i].getBoundingClientRect().width + gap;
    ind.style.transform = 'translateX(' + (x - padLeft) + 'px)';
    void style;
  }

  /* ------------------------------------------------------------- wiring */
  function init() {
    paintClock();
    setInterval(paintClock, 1000);
    paintRequestCount();

    initNav();
    initReveal();
    initTilt();
    seedStream();

    pollStatus();
    setInterval(pollStatus, 8000);

    window.addEventListener('resize', () => { moveDockIndicator(); });

    qsa('[data-copy-terminal]').forEach(btn => {
      btn.addEventListener('click', () => {
        const pre = qs('#liveStream');
        copyText(pre ? pre.innerText : '', 'Console output copied');
      });
    });

    document.addEventListener('click', e => {
      const link = e.target.closest('a[href^="/tools?t="]');
      if (link) try { sessionStorage.setItem('jxe_tool', link.href.split('?t=')[1]); } catch (err) {}
    });
  }

  window.JXE = { qs, qsa, toast, hl, esc, api, copyText, fmtDur, streamLine, bumpRequests };
  document.addEventListener('DOMContentLoaded', init);
})();
