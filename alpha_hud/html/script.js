(() => {
  const $ = (s) => document.querySelector(s);
  const NS = 'http://www.w3.org/2000/svg';
  const hud = $('#hud');
  const frame = $('#mapFrame');
  const north = $('#north');
  const speedo = $('#speedo');
  const fuel = $('#fuel');

  let cfg = { show: {}, hideEmpty: {}, hideFull: {}, low: 20, units: 'mph', scale: 1, rpmMax: 4, redline: 3.4 };
  let northAngle = 0;
  let parts = {};
  let fuelParts = {};
  let stats = {};

  const S = (tag, attrs, parent) => {
    const e = document.createElementNS(NS, tag);
    Object.entries(attrs || {}).forEach(([k, v]) => e.setAttribute(k, v));
    if (parent) parent.appendChild(e);
    return e;
  };
  const rad = (a) => (a * Math.PI) / 180;
  const pt = (cx, cy, r, a) => [cx + r * Math.sin(rad(a)), cy - r * Math.cos(rad(a))];
  const arc = (cx, cy, r, a0, a1) => {
    const [x0, y0] = pt(cx, cy, r, a0);
    const [x1, y1] = pt(cx, cy, r, a1);
    return `M${x0.toFixed(2)} ${y0.toFixed(2)}A${r} ${r} 0 ${a1 - a0 > 180 ? 1 : 0} 1 ${x1.toFixed(2)} ${y1.toFixed(2)}`;
  };

  const ICONS = {
    warn: 'M1 21h22L12 2 1 21zm12-3h-2v-2h2v2zm0-4h-2v-4h2v4z',
    lock: 'M18 8h-1V6c0-2.76-2.24-5-5-5S7 3.24 7 6v2H6c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V10c0-1.1-.9-2-2-2zm-6 9c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm3.1-9H8.9V6c0-1.71 1.39-3.1 3.1-3.1 1.71 0 3.1 1.39 3.1 3.1v2z',
    pump: 'M19.77 7.23l.01-.01-3.72-3.72L15 4.56l2.11 2.11c-.94.36-1.61 1.26-1.61 2.33 0 1.38 1.12 2.5 2.5 2.5.36 0 .69-.08 1-.21v7.21c0 .55-.45 1-1 1s-1-.45-1-1V14c0-1.1-.9-2-2-2h-1V5c0-1.1-.9-2-2-2H6c-1.1 0-2 .9-2 2v16h10v-7.5h1.5v5c0 1.38 1.12 2.5 2.5 2.5s2.5-1.12 2.5-2.5V9c0-.69-.28-1.32-.73-1.77zM12 10H6V5h6v5zm6 0c-.55 0-1-.45-1-1s.45-1 1-1 1 .45 1 1-.45 1-1 1z',
  };

  // ── Speedometer ───────────────────────────────────────────────────────
  function buildSpeedo() {
    speedo.innerHTML = '';
    const CX = 110, CY = 110, A0 = -135, SWEEP = 270;
    const max = cfg.rpmMax || 4;
    const ang = (v) => A0 + (v / max) * SWEEP;

    S('circle', { cx: CX, cy: CY, r: 108, fill: '#0b0b0d' }, speedo);
    S('circle', { cx: CX, cy: CY, r: 107, fill: 'none', stroke: '#050506', 'stroke-width': 3 }, speedo);
    S('circle', { cx: CX, cy: CY, r: 102, fill: 'none', stroke: 'rgba(255,255,255,0.16)', 'stroke-width': 1.5 }, speedo);

    // Redline arc
    S('path', { d: arc(CX, CY, 99, ang(cfg.redline), ang(max)), fill: 'none', stroke: '#ff4b4b', 'stroke-width': 6, opacity: 0.75 }, speedo);

    // Ticks + numbers
    for (let i = 0; i <= max * 4; i++) {
      const v = i / 4;
      const major = i % 4 === 0;
      const [x1, y1] = pt(CX, CY, 96, ang(v));
      const [x2, y2] = pt(CX, CY, major ? 84 : 90, ang(v));
      S('line', { x1, y1, x2, y2, stroke: v >= cfg.redline ? '#ff4b4b' : '#d9dadf', 'stroke-width': major ? 2.4 : 1.2, 'stroke-linecap': 'round' }, speedo);
      if (major) {
        const [tx, ty] = pt(CX, CY, 71, ang(v));
        const t = S('text', { x: tx, y: ty, 'text-anchor': 'middle', 'dominant-baseline': 'central', 'font-size': 14, 'font-weight': 800 }, speedo);
        t.textContent = v;
        if (v >= cfg.redline) t.setAttribute('fill', '#ff4b4b');
      }
    }

    // Needle (white inner, red tip)
    const needle = S('g', { class: 'needle' }, speedo);
    S('line', { x1: CX, y1: CY - 62, x2: CX, y2: CY - 78, stroke: '#fff', 'stroke-width': 3, 'stroke-linecap': 'round' }, needle);
    S('line', { x1: CX, y1: CY - 78, x2: CX, y2: CY - 94, stroke: '#ff4b4b', 'stroke-width': 3, 'stroke-linecap': 'round' }, needle);

    // Inner dial
    S('circle', { cx: CX, cy: CY, r: 50, fill: '#0c0c0e', stroke: '#fff', 'stroke-width': 2.5 }, speedo);
    const unit = S('text', { x: CX, y: CY - 26, 'text-anchor': 'middle', 'font-size': 12, 'font-weight': 700, opacity: 0.85 }, speedo);
    unit.textContent = cfg.units;
    const speed = S('text', { x: CX, y: CY + 2, 'text-anchor': 'middle', 'dominant-baseline': 'central', 'font-size': 44, 'font-weight': 800 }, speedo);
    speed.textContent = '0';

    // Gear badge on the inner dial's bottom edge
    S('circle', { cx: CX, cy: CY + 50, r: 12, fill: '#0c0c0e', stroke: '#fff', 'stroke-width': 2 }, speedo);
    const gear = S('text', { x: CX, y: CY + 50.5, 'text-anchor': 'middle', 'dominant-baseline': 'central', 'font-size': 12, 'font-weight': 800 }, speedo);
    gear.textContent = 'N';

    // Indicator icons (fill = lit when .on)
    const icon = (d, x, y, cls) => {
      const g = S('g', { transform: `translate(${x - 8} ${y - 8}) scale(0.667)` }, speedo);
      return S('path', { d, class: cls }, g);
    };
    const IY = 190;
    parts.warn = icon(ICONS.warn, 76, IY, 'ind warn');

    // Seatbelt (strokes)
    const belt = S('g', { transform: `translate(${98 - 8} ${IY - 8}) scale(0.667)` }, speedo);
    parts.beltHead = S('circle', { cx: 12, cy: 4.5, r: 2.8, class: 'ind' }, belt);
    parts.beltBody = S('path', { d: 'M7 22V12a5 5 0 0 1 10 0v10M7 11l10 8', class: 'indline' }, belt);

    // Headlights
    const lt = S('g', { transform: `translate(${122 - 8} ${IY - 8}) scale(0.667)` }, speedo);
    parts.lightsBody = S('path', { d: 'M10 4c5 0 9 3.6 9 8s-4 8-9 8V4z', class: 'ind' }, lt);
    parts.lightsBeams = S('path', { d: 'M1 7h5M1 12h5M1 17h5', class: 'indline' }, lt);

    parts.lock = icon(ICONS.lock, 146, IY, 'ind');

    parts.needle = needle;
    parts.speed = speed;
    parts.gear = gear;
    parts.max = max;
  }

  // ── Fuel gauge ────────────────────────────────────────────────────────
  function buildFuel() {
    fuel.innerHTML = '';
    const C = 40, A0 = -125, A1 = 125;
    S('circle', { cx: C, cy: C, r: 38, fill: '#0b0b0d' }, fuel);
    S('circle', { cx: C, cy: C, r: 37, fill: 'none', stroke: '#050506', 'stroke-width': 2.5 }, fuel);
    S('path', { d: arc(C, C, 31, A0, A1), fill: 'none', stroke: 'rgba(255,255,255,0.22)', 'stroke-width': 3, 'stroke-linecap': 'round' }, fuel);
    S('path', { d: arc(C, C, 31, A0, A0 + 40), fill: 'none', stroke: '#ff4b4b', 'stroke-width': 3, 'stroke-linecap': 'round' }, fuel);
    const g = S('g', { transform: 'translate(31 25) scale(0.75)' }, fuel);
    S('path', { d: ICONS.pump, fill: '#f4f3f4' }, g);
    const needle = S('g', { class: 'fneedle' }, fuel);
    S('line', { x1: C, y1: C - 20, x2: C, y2: C - 31, stroke: '#fff', 'stroke-width': 2.4, 'stroke-linecap': 'round' }, needle);
    const label = S('text', { x: C, y: 68, 'text-anchor': 'middle', 'font-size': 10, 'font-weight': 800 }, fuel);
    label.textContent = '100%';
    fuelParts = { needle, label, A0, A1 };
  }

  // ── Rings ─────────────────────────────────────────────────────────────
  function setRing(key, value, extra) {
    const ring = document.querySelector(`.ring[data-key="${key}"]`);
    if (!ring) return;
    const pct = Math.max(0, Math.min(100, value));
    ring.querySelector('.bar').style.strokeDasharray = `${pct} ${100 - pct}`;
    const hidden =
      cfg.show[key] === false ||
      (cfg.hideEmpty[key] && pct <= 0) ||
      (cfg.hideFull[key] && pct >= 100);
    ring.classList.toggle('hide', hidden);
    ring.classList.toggle('low', key !== 'voice' && pct <= cfg.low);
    if (key === 'voice') ring.classList.toggle('talking', !!(extra && extra.talking));
  }

  function renderStats() {
    ['voice', 'health', 'armor', 'hunger', 'thirst'].forEach((k) =>
      setRing(k, stats[k] === undefined ? 100 : stats[k], { talking: stats.talking })
    );
  }

  // ── North marker on the frame border ──────────────────────────────────
  function placeNorth() {
    const w = frame.offsetWidth, h = frame.offsetHeight;
    if (!w || !h) return;
    const dx = Math.sin(rad(northAngle)), dy = -Math.cos(rad(northAngle));
    const t = Math.min(Math.abs(dx) > 1e-6 ? w / 2 / Math.abs(dx) : Infinity, Math.abs(dy) > 1e-6 ? h / 2 / Math.abs(dy) : Infinity);
    // child coordinates start inside the 8px border
    north.style.left = `${w / 2 + dx * t - 8}px`;
    north.style.top = `${h / 2 + dy * t - 8}px`;
  }

  // ── Messages from the game ────────────────────────────────────────────
  window.addEventListener('message', (e) => {
    const d = e.data || {};
    switch (d.action) {
      case 'config':
        cfg = Object.assign(cfg, d);
        document.documentElement.style.setProperty('--s', cfg.scale);
        frame.classList.toggle('hide', cfg.show.minimap === false);
        north.classList.toggle('hide', cfg.show.minimap === false);
        buildSpeedo();
        buildFuel();
        renderStats();
        break;
      case 'layout': {
        const r = document.documentElement.style;
        r.setProperty('--fx', `${d.x * 100}vw`);
        r.setProperty('--fy', `${d.y * 100}vh`);
        r.setProperty('--fw', `${d.w * 100}vw`);
        r.setProperty('--fh', `${d.h * 100}vh`);
        placeNorth();
        break;
      }
      case 'visible':
        hud.classList.toggle('off', !d.state);
        break;
      case 'stats':
        stats = d;
        renderStats();
        break;
      case 'north':
        northAngle = d.angle;
        placeNorth();
        break;
      case 'vehicle': {
        if (cfg.show.speedometer !== false) speedo.classList.remove('off');
        if (cfg.show.fuel !== false) fuel.classList.remove('off');
        parts.speed.textContent = d.speed;
        const a = -135 + Math.min(d.rpm / parts.max, 1.05) * 270;
        parts.needle.style.transform = `rotate(${a}deg)`;
        parts.gear.textContent = d.gear;
        parts.warn.classList.toggle('on', !!d.engine);
        parts.lock.classList.toggle('on', !!d.locked);
        parts.lightsBody.classList.toggle('on', !!d.lights);
        parts.lightsBeams.classList.toggle('on', !!d.lights);
        parts.beltHead.classList.toggle('on', !!d.belt);
        parts.beltBody.classList.toggle('on', !!d.belt);
        const fa = fuelParts.A0 + (d.fuel / 100) * (fuelParts.A1 - fuelParts.A0);
        fuelParts.needle.style.transform = `rotate(${fa}deg)`;
        fuelParts.label.textContent = `${d.fuel}%`;
        break;
      }
      case 'vehicleHide':
        speedo.classList.add('off');
        fuel.classList.add('off');
        break;
      case 'debug':
        frame.classList.toggle('debug', !!d.state);
        break;
    }
  });

  buildSpeedo();
  buildFuel();
  renderStats();
  fetch(`https://${GetParentResourceName()}/ready`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: '{}',
  }).catch(() => {});
})();
