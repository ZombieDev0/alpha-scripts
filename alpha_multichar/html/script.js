(() => {
  const $ = (s) => document.querySelector(s);
  const app = $('#app');
  const namesEl = $('#names');
  const activeIndicator = $('#activeIndicator');
  const actionsEl = $('#actions');
  const playBtn = $('#play');
  const playText = $('#playText');
  const iconPlay = $('#iconPlay');
  const iconCreate = $('#iconCreate');
  const metaRow = $('#metaRow');
  const lastEl = $('#last');
  const delBtn = $('#delete');
  const hintDelete = $('#hintDelete');
  const hintPadAction = $('#hintPadAction');
  const hintKbdAction = $('#hintKbdAction');
  const creator = $('#creator');
  const form = $('#creatorForm');
  const confirmEl = $('#confirm');
  const toastEl = $('#toast');

  const state = {
    chars: [],
    max: 3,
    canDelete: true,
    index: 0,
    mode: 'closed', // closed | select | creator | confirm
    busy: false,
    confirmFocus: 0, // 0 = cancel, 1 = delete
    gender: 0,
    lastKeyAt: 0,
  };

  const ERRORS = {
    busy: 'Please wait a moment and try again.',
    invalid: 'That character could not be loaded.',
    failed: 'Something went wrong. Try again.',
    limit: 'You have reached your character limit.',
    invalid_name: 'Names must be 2–20 letters. Spaces, hyphens and apostrophes are allowed.',
    invalid_dob: 'Enter a valid date of birth.',
    invalid_gender: 'Choose a gender.',
    invalid_nationality: 'Choose a nationality.',
  };

  // Safe fetch helper with mock for browser preview
  const post = (name, data = {}) => {
    if (typeof GetParentResourceName === 'undefined') {
      console.log(`[Browser Mock] POST -> /${name}`, data);
      return Promise.resolve({ ok: true });
    }
    return fetch(`https://${GetParentResourceName()}/${name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(data),
    })
      .then((r) => r.json())
      .catch(() => ({}));
  };

  // Web Audio subtle tactile feedback for browser testing
  let audioCtx = null;
  function playClickSound(freq = 600, duration = 0.035) {
    try {
      if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
      if (audioCtx.state === 'suspended') audioCtx.resume();
      const osc = audioCtx.createOscillator();
      const gain = audioCtx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(freq, audioCtx.currentTime);
      gain.gain.setValueAtTime(0.04, audioCtx.currentTime);
      gain.gain.exponentialRampToValueAtTime(0.0001, audioCtx.currentTime + duration);
      osc.connect(gain);
      gain.connect(audioCtx.destination);
      osc.start();
      osc.stop(audioCtx.currentTime + duration);
    } catch (_) {}
  }

  // ── Helpers ───────────────────────────────────────────────────────────
  const items = () => (state.chars.length < state.max ? [...state.chars, null] : state.chars);
  const current = () => items()[state.index] || null;

  function setMode(mode) {
    state.mode = mode;
    app.dataset.mode = mode;
    $('#select').classList.toggle('hidden', mode === 'creator' || mode === 'confirm');
    creator.classList.toggle('hidden', mode !== 'creator');
    confirmEl.classList.toggle('hidden', mode !== 'confirm');
  }

  function setInput(kind) {
    if (app.dataset.input !== kind) app.dataset.input = kind;
  }

  let toastTimer;
  function toast(message) {
    toastEl.textContent = message;
    toastEl.classList.remove('hidden');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toastEl.classList.add('hidden'), 3400);
  }

  function formatAgo(seconds) {
    if (seconds === null || seconds === undefined || Number.isNaN(seconds)) return 'LAST PLAYED JUST NOW';
    if (seconds < 60) return 'LAST PLAYED JUST NOW';
    const m = Math.floor(seconds / 60);
    if (m < 60) return `LAST PLAYED ${m} MINUTE${m === 1 ? '' : 'S'} AGO`;
    const h = Math.floor(m / 60);
    if (h < 24) return `LAST PLAYED ${h} HOUR${h === 1 ? '' : 'S'} AGO`;
    const d = Math.floor(h / 24);
    if (d < 30) return `LAST PLAYED ${d} DAY${d === 1 ? '' : 'S'} AGO`;
    const mo = Math.floor(d / 30);
    if (mo < 12) return `LAST PLAYED ${mo} MONTH${mo === 1 ? '' : 'S'} AGO`;
    return 'LAST PLAYED OVER A YEAR AGO';
  }

  // ── Render ────────────────────────────────────────────────────────────
  function updateIndicator() {
    const activeLi = namesEl.children[state.index];
    if (!activeLi) {
      activeIndicator.style.opacity = '0';
      return;
    }
    const btn = activeLi.querySelector('button');
    if (!btn) return;

    activeIndicator.style.left = `${btn.offsetLeft}px`;
    activeIndicator.style.width = `${btn.offsetWidth}px`;
    activeIndicator.style.opacity = '1';
  }

  function renderNames() {
    namesEl.innerHTML = '';
    const all = items();
    all.forEach((c, i) => {
      const li = document.createElement('li');
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = i === state.index ? 'active' : '';
      if (c) {
        btn.textContent = c.name;
      } else {
        btn.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M11 4h2v7h7v2h-7v7h-2v-7H4v-2h7V4z"/></svg>+ NEW';
      }
      btn.addEventListener('click', () => {
        setInput('kbd');
        playClickSound(750);
        if (!c) {
          select(i);
          openCreator();
        } else {
          select(i);
        }
      });
      li.appendChild(btn);
      namesEl.appendChild(li);
    });

    requestAnimationFrame(updateIndicator);
  }

  function renderActions() {
    const c = current();

    // Reset and trigger entrance animation
    actionsEl.style.animation = 'none';
    void actionsEl.offsetWidth; // trigger reflow
    actionsEl.style.animation = 'actionSlideIn 0.24s cubic-bezier(0.16, 1, 0.3, 1) both';

    if (c) {
      // Existing character
      playText.textContent = 'PLAY';
      iconPlay.classList.remove('hidden');
      iconCreate.classList.add('hidden');

      lastEl.textContent = formatAgo(c.ago);
      metaRow.classList.remove('hidden-meta');
      delBtn.classList.toggle('hidden', !state.canDelete);
      hintDelete.classList.toggle('hidden', !state.canDelete);

      hintPadAction.textContent = 'Play';
      hintKbdAction.textContent = 'Play';
    } else {
      // "+ NEW" slot
      playText.textContent = 'CREATE CHARACTER';
      iconPlay.classList.add('hidden');
      iconCreate.classList.remove('hidden');

      metaRow.classList.add('hidden-meta');
      hintDelete.classList.add('hidden');

      hintPadAction.textContent = 'Create';
      hintKbdAction.textContent = 'Create';
    }

    playBtn.disabled = state.busy;
  }

  function select(i, notify = true) {
    const list = items();
    const prevIndex = state.index;
    state.index = Math.max(0, Math.min(i, list.length - 1));

    // Update active class on buttons
    const lis = namesEl.children;
    for (let k = 0; k < lis.length; k++) {
      const b = lis[k].querySelector('button');
      if (b) b.classList.toggle('active', k === state.index);
    }

    updateIndicator();
    if (prevIndex !== state.index || !notify) {
      renderActions();
    }

    if (notify) post('select', { index: state.index + 1 });
  }

  // ── Actions ───────────────────────────────────────────────────────────
  function move(step) {
    const n = items().length;
    if (n < 2) return;
    playClickSound(650);
    select((state.index + step + n) % n);
  }

  function play() {
    const c = current();
    if (!c) {
      openCreator();
      return;
    }
    if (state.busy) return;
    state.busy = true;
    playClickSound(880, 0.06);
    renderActions();
    post('play', { index: state.index + 1 }).then((res) => {
      if (!res.ok) {
        state.busy = false;
        renderActions();
        toast(ERRORS[res.error] || ERRORS.failed);
      }
    });
  }

  function accept() {
    const c = current();
    if (!c) openCreator();
    else play();
  }

  function openCreator() {
    playClickSound(720);
    form.reset();
    setGender(0);
    $('#creatorError').textContent = '';
    setMode('creator');
    $('#firstname').focus();
  }

  function closeCreator() {
    playClickSound(500);
    setMode('select');
    if (document.activeElement) document.activeElement.blur();
  }

  function askDelete() {
    const c = current();
    if (!c || !state.canDelete || state.busy) return;
    playClickSound(450, 0.05);
    $('#confirmText').textContent = `${c.name} will be permanently deleted. This action cannot be reversed.`;
    state.confirmFocus = 0;
    renderConfirmFocus();
    setMode('confirm');
  }

  function renderConfirmFocus() {
    $('#confirmCancel').classList.toggle('on', state.confirmFocus === 0);
    $('#confirmDelete').classList.toggle('on', state.confirmFocus === 1);
  }

  function runConfirm() {
    if (state.confirmFocus === 0) {
      playClickSound(500);
      return setMode('select');
    }
    playClickSound(400, 0.08);
    post('delete', { index: state.index + 1 }).then((res) => {
      setMode('select');
      if (!res.ok) return toast(ERRORS.failed);
      state.chars = res.characters || [];
      renderNames();
      select(Math.min(state.index, items().length - 1), false);
    });
  }

  function setGender(value) {
    state.gender = value;
    document.querySelectorAll('#gender button').forEach((b) =>
      b.classList.toggle('on', Number(b.dataset.value) === value)
    );
  }

  // ── Creator form ──────────────────────────────────────────────────────
  document.querySelectorAll('#gender button').forEach((b) =>
    b.addEventListener('click', () => {
      playClickSound(600);
      setGender(Number(b.dataset.value));
    })
  );
  $('#creatorBack').addEventListener('click', closeCreator);

  form.addEventListener('submit', (e) => {
    e.preventDefault();
    if (state.busy) return;
    const data = {
      firstname: $('#firstname').value.trim(),
      lastname: $('#lastname').value.trim(),
      birthdate: $('#birthdate').value,
      nationality: $('#nationality').value,
      gender: state.gender,
    };
    if (!data.firstname || !data.lastname) {
      $('#creatorError').textContent = ERRORS.invalid_name;
      return;
    }
    if (!data.birthdate) {
      $('#creatorError').textContent = ERRORS.invalid_dob;
      return;
    }

    state.busy = true;
    playClickSound(880, 0.06);
    $('#creatorSubmit').disabled = true;
    post('create', data).then((res) => {
      if (!res.ok) {
        state.busy = false;
        $('#creatorSubmit').disabled = false;
        $('#creatorError').textContent = ERRORS[res.error] || ERRORS.failed;
      }
    });
  });

  // ── Buttons ───────────────────────────────────────────────────────────
  playBtn.addEventListener('click', play);
  delBtn.addEventListener('click', askDelete);
  $('#confirmCancel').addEventListener('click', () => {
    playClickSound(500);
    setMode('select');
  });
  $('#confirmDelete').addEventListener('click', () => {
    state.confirmFocus = 1;
    runConfirm();
  });

  // ── Keyboard ──────────────────────────────────────────────────────────
  window.addEventListener('keydown', (e) => {
    if (state.mode === 'closed') return;
    state.lastKeyAt = Date.now();
    setInput('kbd');

    if (state.mode === 'select') {
      if (e.key === 'ArrowLeft') move(-1);
      else if (e.key === 'ArrowRight') move(1);
      else if (e.key === 'Enter') accept();
      else if (e.key === 'Delete') askDelete();
    } else if (state.mode === 'confirm') {
      if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
        playClickSound(650);
        state.confirmFocus = state.confirmFocus ? 0 : 1;
        renderConfirmFocus();
      } else if (e.key === 'Enter') {
        runConfirm();
      } else if (e.key === 'Escape') {
        playClickSound(500);
        setMode('select');
      }
    } else if (state.mode === 'creator') {
      if (e.key === 'Escape') closeCreator();
    }
  });

  window.addEventListener('mousemove', () => {
    if (state.mode !== 'closed') setInput('kbd');
  });

  window.addEventListener('resize', () => {
    if (state.mode === 'select') updateIndicator();
  });

  // ── Controller (relayed from the game) ────────────────────────────────
  function pad(key) {
    if (state.mode === 'closed') return;
    if (Date.now() - state.lastKeyAt < 150) return;
    setInput('pad');

    if (state.mode === 'select') {
      if (key === 'left') move(-1);
      else if (key === 'right') move(1);
      else if (key === 'accept') accept();
      else if (key === 'delete') askDelete();
    } else if (state.mode === 'confirm') {
      if (key === 'left' || key === 'right') {
        state.confirmFocus = state.confirmFocus ? 0 : 1;
        renderConfirmFocus();
      } else if (key === 'accept') {
        runConfirm();
      } else if (key === 'back') {
        setMode('select');
      }
    } else if (state.mode === 'creator') {
      if (key === 'back') closeCreator();
    }
  }

  // ── Messages from FiveM Game ──────────────────────────────────────────
  window.addEventListener('message', (e) => {
    const d = e.data || {};
    if (d.action === 'open') {
      state.chars = d.characters || [];
      state.max = d.max || 3;
      state.canDelete = d.canDelete !== false;
      state.busy = false;

      const nat = $('#nationality');
      nat.innerHTML = '';
      (d.nationalities || []).forEach((n) => {
        const o = document.createElement('option');
        o.value = o.textContent = n;
        nat.appendChild(o);
      });

      const now = new Date();
      const c = d.creator || { minAge: 18, maxAge: 90 };
      const stamp = (age) => {
        const t = new Date(now.getFullYear() - age, now.getMonth(), now.getDate());
        return t.toISOString().slice(0, 10);
      };
      $('#birthdate').max = stamp(c.minAge);
      $('#birthdate').min = stamp(c.maxAge);
      $('#birthdate').value = stamp(24);

      app.classList.remove('hidden');
      setMode('select');
      renderNames();
      select(0, false);
    } else if (d.action === 'close') {
      state.mode = 'closed';
      app.dataset.mode = 'closed';
      app.classList.add('hidden');
    } else if (d.action === 'pad') {
      pad(d.key);
    }
  });

  // ── Standalone Browser Preview Mode ───────────────────────────────────
  if (typeof GetParentResourceName === 'undefined') {
    console.log('[alpha_multichar] Running in browser preview mode');
    window.addEventListener('DOMContentLoaded', () => {
      window.postMessage({
        action: 'open',
        characters: [
          { name: 'Michael Townley', ago: 10 },
          { name: 'Franklin Clinton', ago: 7200 },
          { name: 'Trevor Philips', ago: 86400 * 3 },
        ],
        max: 4,
        canDelete: true,
        nationalities: [
          'American', 'British', 'Canadian', 'French', 'German',
          'Italian', 'Spanish', 'Mexican', 'Japanese', 'Australian'
        ],
        creator: { minAge: 18, maxAge: 90 },
      }, '*');
    });
  }
})();
