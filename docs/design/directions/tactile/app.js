(function () {
  'use strict';

  const params = new URLSearchParams(location.search);
  const STILL = params.get('still') === '1';
  const reducedQuery = window.matchMedia('(prefers-reduced-motion: reduce)');
  const darkQuery = window.matchMedia('(prefers-color-scheme: dark)');
  const wideQuery = window.matchMedia('(min-width: 900px)');
  const SCREENS = ['home', 'numbers', 'reveal', 'letters', 'daily', 'host', 'solve', 'rtl', 'icon'];

  let screen = SCREENS.includes(params.get('screen')) ? params.get('screen') : 'home';
  let theme = params.get('theme') === 'dark' || params.get('theme') === 'light' ? params.get('theme') : null;
  const reduced = () => reducedQuery.matches;
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const app = $('#app');

  /* ---------- strings (English, and Arabic for the right-to-left screen) ---------- */
  const STR = {
    en: {
      numbers: 'Numbers', round: 'Round 2', back: 'Back', theme: 'Switch light or dark', target: 'Target',
      sec: 'sec', undo: 'Undo', restart: 'Start over', lock: 'Lock in', working: 'Your working',
      hint: 'Tap a number, a sign, then another number.', pickOp: 'Now pick a sign.', pickNum: 'Pick a second number.',
      needNum: 'Pick a number first.', badSub: 'The answer must stay above zero.', badDiv: 'That doesn’t divide exactly.',
      away: n => n === 0 ? 'Spot on' : `${n} away`, paused: 'Paused – tap the run', pause: 'Pause or resume the clock',
      add: 'Add', sub: 'Subtract', mul: 'Multiply', div: 'Divide', timeup: 'Time!', secondsLeft: 'seconds left'
    },
    ar: {
      numbers: 'الأرقام', round: 'الجولة 2', back: 'رجوع', theme: 'تبديل المظهر', target: 'الهدف',
      sec: 'ثانية', undo: 'تراجع', restart: 'من جديد', lock: 'أرسل', working: 'خطواتك',
      hint: 'اختر رقمًا ثم علامة ثم رقمًا آخر.', pickOp: 'اختر علامة الآن.', pickNum: 'اختر رقمًا ثانيًا.',
      needNum: 'اختر رقمًا أولًا.', badSub: 'يجب أن يبقى الناتج أكبر من صفر.', badDiv: 'القسمة غير صحيحة.',
      away: n => n === 0 ? 'إصابة تامة' : `الفرق ${n}`, paused: 'متوقف – المس المسار', pause: 'إيقاف الساعة أو تشغيلها',
      add: 'جمع', sub: 'طرح', mul: 'ضرب', div: 'قسمة', timeup: 'انتهى الوقت', secondsLeft: 'ثانية متبقية'
    }
  };

  /* ---------- icons ---------- */
  const svg = (body, cls = 'ico', vb = '0 0 24 24') => `<svg class="${cls}" viewBox="${vb}" aria-hidden="true">${body}</svg>`;
  const I = {
    back: svg('<path d="M14.5 5.5 8 12l6.5 6.5" fill="none" stroke="currentColor" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/>', 'ico flip'),
    next: svg('<path d="M9.5 5.5 16 12l-6.5 6.5" fill="none" stroke="currentColor" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/>', 'ico flip'),
    sun: svg('<circle cx="12" cy="12" r="4.6" fill="currentColor"/><path d="M12 2.5v2.6M12 18.9v2.6M2.5 12h2.6M18.9 12h2.6M5.3 5.3l1.8 1.8M16.9 16.9l1.8 1.8M5.3 18.7l1.8-1.8M16.9 7.1l1.8-1.8" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/>'),
    moon: svg('<path d="M20 14.6A8.4 8.4 0 0 1 9.4 4a8.4 8.4 0 1 0 10.6 10.6Z" fill="currentColor"/>'),
    undo: svg('<path d="M9 5 4.5 9.5 9 14M5 9.5h8.5a5.5 5.5 0 0 1 0 11H10" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>', 'ico flip'),
    restart: svg('<path d="M5 12a7 7 0 1 0 2.2-5.1M7.5 2.8 7 7.3l4.5.6" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>'),
    clear: svg('<path d="M6 6l12 12M18 6 6 18" stroke="currentColor" stroke-width="3.2" stroke-linecap="round"/>'),
    shuffle: svg('<path d="M3 7h3.5c5 0 6 10 11 10H21M3 17h3.5c5 0 6-10 11-10H21M18 4l3 3-3 3M18 14l3 3-3 3" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>'),
    share: svg('<path d="M12 15V3.5M7.5 7.5 12 3l4.5 4.5M5 12v7.5h14V12" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>'),
    check: svg('<path d="m5 12.5 4.5 4.5L19 7.5" fill="none" stroke="currentColor" stroke-width="3.8" stroke-linecap="round" stroke-linejoin="round"/>'),
    play: svg('<path d="M8 5.5v13a1 1 0 0 0 1.5.86l10.4-6.5a1 1 0 0 0 0-1.72L9.5 4.64A1 1 0 0 0 8 5.5Z" fill="currentColor"/>', 'ico'),
    pin: svg('<circle cx="12" cy="10" r="7" fill="currentColor"/><circle cx="9.6" cy="7.6" r="2.2" fill="#fff" opacity=".6"/>'),
    '+': svg('<path d="M12 4.5v15M4.5 12h15" stroke="currentColor" stroke-width="4.2" stroke-linecap="round"/>', 'opi'),
    '−': svg('<path d="M4.5 12h15" stroke="currentColor" stroke-width="4.2" stroke-linecap="round"/>', 'opi'),
    '×': svg('<path d="m6.5 6.5 11 11M17.500 6.500l-11 11" stroke="currentColor" stroke-width="4.2" stroke-linecap="round"/>', 'opi'),
    '÷': svg('<path d="M4.5 12h15" stroke="currentColor" stroke-width="4" stroke-linecap="round"/><circle cx="12" cy="5.6" r="2.5" fill="currentColor"/><circle cx="12" cy="18.4" r="2.5" fill="currentColor"/>', 'opi')
  };
  const mark = (cls = 'brandmark') => `<img class="${cls}" src="icon.svg" alt="" width="44" height="44">`;

  /* ---------- shared pieces ---------- */
  function themeButton(t = STR.en) {
    return `<button class="round-btn theme-btn" data-act="theme" aria-label="${t.theme}"><span class="knob">${currentTheme() === 'dark' ? I.moon : I.sun}</span></button>`;
  }
  function topbar(title, sub, opts = {}) {
    const t = opts.t || STR.en;
    const nav = [['numbers', 'Play'], ['daily', 'Daily'], ['host', 'Host'], ['solve', 'Solve']];
    const on = { numbers: 'numbers', letters: 'numbers', reveal: 'numbers', daily: 'daily', host: 'host', solve: 'solve' }[screen];
    return `<header class="topbar">
      <div class="top-start">
        ${opts.home ? '' : `<button class="round-btn only-narrow" data-go="home" aria-label="${t.back}">${I.back}</button>`}
        <button class="brand ${opts.home ? '' : 'only-wide'}" data-go="home" aria-label="Countdown Solver, home">${mark()}<span class="wordmark"><b>Countdown</b><i>Solver</i></span></button>
      </div>
      ${title ? `<div class="top-title"><h1>${title}</h1>${sub ? `<p>${sub}</p>` : ''}</div>` : '<div></div>'}
      <div class="top-end">
        ${opts.t ? '' : `<nav class="modes only-wide" aria-label="Modes">${nav.map(([k, l]) => `<button data-go="${k}" class="${on === k ? 'on' : ''}" ${on === k ? 'aria-current="page"' : ''}>${l}</button>`).join('')}</nav>`}
        ${themeButton(t)}
      </div>
    </header>`;
  }
  const mini = (v, cls = '') => `<span class="mini ${cls}">${v}</span>`;
  const tileClass = v => (v >= 25 && v <= 100 && v % 25 === 0) ? 'large' : 'small';
  function equation(a, op, b, r, final) {
    return `<span class="eq" dir="ltr">${mini(a.v, a.c)}<span class="sign">${I[op]}<span class="sr">${op}</span></span>${mini(b.v, b.c)}<span class="sign equals">=</span>${mini(r, final ? 'goal' : 'made')}</span>`;
  }
  const n = (v) => ({ v, c: tileClass(v) });
  const m = (v) => ({ v, c: 'made' });
  function beads(score, max, label) {
    let s = '';
    for (let i = 0; i < max; i++) s += `<span class="bead ${i < score ? 'on' : ''}" style="--i:${i}"></span>`;
    return `<span class="beads" style="--n:${max}" role="img" aria-label="${label || `${score} of ${max}`}">${s}</span>`;
  }

  /* ---------- clock ---------- */
  const clock = { left: 17, running: false, runs: [], last: 0, started: false };
  function resetClock() {
    clock.left = STILL ? 17 : 24;
    clock.running = !STILL;
    clock.last = performance.now();
  }
  function paintClock() {
    const secs = Math.ceil(clock.left - 1e-6);
    clock.runs.forEach(r => r.update(clock.left, reduced()));
    const t = screen === 'rtl' ? STR.ar : STR.en;
    $$('.secs-num').forEach(e => { if (e.textContent !== String(secs)) e.textContent = secs; });
    $$('.counter').forEach(e => {
      e.classList.toggle('low', secs <= 5);
      e.classList.toggle('done', secs <= 0);
      const label = $('.secs-label', e);
      if (label) label.textContent = secs <= 0 ? t.timeup : t.sec;
    });
  }
  function frame(now) {
    const dt = Math.min(0.25, (now - clock.last) / 1000);
    clock.last = now;
    if (clock.running && clock.runs.length) {
      clock.left = Math.max(0, clock.left - dt);
      if (clock.left === 0) clock.running = false;
      paintClock();
    }
    requestAnimationFrame(frame);
  }
  function mountRuns() {
    clock.runs = [];
    $$('[data-run]').forEach(el => {
      const kind = el.dataset.run;
      const box = el.getBoundingClientRect();
      if (!box.width) return; // the other breakpoint's timer
      const w = Math.max(240, Math.round(box.width)), h = Math.max(100, Math.round(box.height));
      const cfg = {
        strip: { rows: 3, marble: h < 140 ? 10.5 : 12.5 },
        tall: { rows: h > 440 ? 5 : 3, marble: Math.min(21, h / 28) },
        tv: { rows: 3, marble: Math.min(20, h / 12) },
        hero: { rows: 3, marble: Math.min(18, h / 12), labels: false }
      }[kind];
      const run = MarbleRun.build(el, Object.assign({ w, h, mirror: screen === 'rtl' }, cfg));
      if (kind === 'hero') run.update(21, true); else clock.runs.push(run);
    });
    paintClock();
  }
  function runBlock(kind, t = STR.en) {
    return `<button class="runwrap ${kind}" data-act="pause" aria-label="${t.pause}"><span class="runbox" data-run="${kind}"></span><span class="paused-tag">${t.paused}</span></button>`;
  }
  const counter = (t = STR.en, cls = '') => `<div class="counter ${cls}" role="timer" aria-label="${t.secondsLeft}"><span class="secs-num">17</span><span class="secs-label">${t.sec}</span></div>`;

  /* ---------- HOME ---------- */
  function home() {
    const pegs = Array.from({ length: 14 }, (_, i) => `<span class="daypeg ${i < 12 ? 'on' : i === 12 ? 'today' : ''}"></span>`).join('');
    return `${topbar('', '', { home: true })}
    <main class="home">
      <section class="playbox enter" style="--d:0">
        <div class="playbox-art"><span class="runbox" data-run="hero"></span></div>
        <div class="playbox-copy">
          <h1>Play</h1>
          <p>Thirty seconds on the marble run, then your coach shows you the best answer.</p>
        </div>
        <div class="playbox-actions">
          <button class="btn go huge" data-go="numbers">${I.play}<span>Start a round</span></button>
          <div class="roundpick" role="group" aria-label="Choose a round">
            <button class="chip" data-go="numbers"><span class="chip-art"><b>75</b></span>Numbers</button>
            <button class="chip" data-go="letters"><span class="chip-art"><b>A</b></span>Letters</button>
            <button class="chip" data-act="conundrum"><span class="chip-art"><b>?</b></span>Conundrum</button>
          </div>
        </div>
      </section>

      <button class="card daily-card enter" style="--d:1" data-go="daily">
        <span class="calendar" aria-hidden="true"><span class="cal-top"><i></i><i></i></span><span class="cal-month">DEC</span><span class="cal-day">11</span></span>
        <span class="card-copy"><strong>Daily</strong><span>Same three rounds for everyone today.</span>
          <span class="streakline"><span class="daypegs">${pegs}</span><b>12-day streak</b></span></span>
        <span class="chev">${I.next}</span>
      </button>

      <button class="card host-card enter" style="--d:2" data-go="host">
        <span class="pawns" aria-hidden="true">${pawn(0)}${pawn(1)}${pawn(2)}</span>
        <span class="card-copy"><strong>Host</strong><span>Run a game night for 2–8 people.</span></span>
      </button>

      <button class="card solve-card enter" style="--d:3" data-go="solve">
        <span class="loupe" aria-hidden="true">
          <svg viewBox="0 0 80 70"><rect x="4" y="22" width="34" height="36" rx="8" fill="#a98245"/><rect x="4" y="16" width="34" height="36" rx="8" fill="#fff3da"/><text x="21" y="43" text-anchor="middle" font-size="22" fill="#2b1a0f">7</text><path d="m58 45 14 17" stroke="#5a3718" stroke-width="10" stroke-linecap="round"/><circle cx="47" cy="30" r="20" fill="rgba(255,255,255,.35)" stroke="#d6a43c" stroke-width="7"/><path d="M37 25a12 12 0 0 1 10-7" stroke="#fff" stroke-width="3.5" fill="none" stroke-linecap="round"/></svg>
        </span>
        <span class="card-copy"><strong>Solve</strong><span>Every answer, with the working.</span></span>
      </button>
    </main>`;
  }

  /* A wooden playing pawn; each player also gets a different emblem so colour is not the only cue. */
  const PAWNS = [
    ['#b8391f', '<circle cx="20" cy="38" r="5"/>'],
    ['#2f7a5c', '<path d="m20 32 6 11H14Z"/>'],
    ['#7a3558', '<rect x="15" y="33" width="10" height="10" rx="1.5"/>'],
    ['#a96d12', '<path d="m20 31 7 7-7 7-7-7Z"/>'],
    ['#6a5442', '<path d="M17.5 31.500h5v4h4v5h-4v4h-5v-4h-4v-5h4Z"/>']
  ];
  function pawn(i) {
    const [c, emblem] = PAWNS[i];
    return `<svg class="pawn" viewBox="0 0 40 56" aria-hidden="true"><ellipse cx="20" cy="52" rx="17" ry="3.5" fill="rgba(20,8,0,.3)"/><path d="M5 50c0-12 6-17 9-23h12c3 6 9 11 9 23 0 2-30 2-30 0Z" fill="${c}"/><circle cx="20" cy="17" r="12.500" fill="${c}"/><ellipse cx="15.500" cy="12" rx="4.500" ry="3.200" fill="#fff" opacity=".45" transform="rotate(-35 15.500 12)"/><g fill="#fff4de">${emblem}</g></svg>`;
  }

  /* ---------- NUMBERS ---------- */
  const START = [50, 7, 75, 9, 5, 7];
  const TARGET = 737;
  let nums;
  function resetNumbers(demo) {
    nums = { slots: START.map(v => ({ v, made: false })), sel: null, op: null, steps: [], history: [], msg: null, fresh: -1 };
    if (demo) { nums.sel = 2; nums.op = '×'; combine(3); nums.op = '+'; nums.fresh = -1; }
  }
  function snapshot() { return JSON.stringify({ slots: nums.slots, sel: nums.sel, op: nums.op, steps: nums.steps }); }
  function combine(j) {
    const i = nums.sel, a = nums.slots[i], b = nums.slots[j], op = nums.op;
    let r;
    if (op === '+') r = a.v + b.v;
    if (op === '×') r = a.v * b.v;
    if (op === '−') { r = a.v - b.v; if (r <= 0) return 'badSub'; }
    if (op === '÷') { if (a.v % b.v !== 0) return 'badDiv'; r = a.v / b.v; }
    nums.history.push(snapshot());
    nums.steps.push({ a: Object.assign({}, a), op, b: Object.assign({}, b), r });
    nums.slots[i] = { v: r, made: true };
    nums.slots[j] = null;
    nums.sel = i; nums.op = null; nums.fresh = i;
    return null;
  }
  const best = () => nums.slots.filter(Boolean).reduce((p, s) => Math.abs(s.v - TARGET) < Math.abs(p - TARGET) ? s.v : p, nums.slots.find(Boolean).v);

  function rackHTML(t) {
    return nums.slots.map((s, i) => {
      if (!s) return `<div class="socket" aria-hidden="true"></div>`;
      const kind = s.made ? 'made' : tileClass(s.v);
      const sel = nums.sel === i;
      return `<button class="tile ${kind} ${sel ? 'selected' : ''} ${nums.fresh === i ? 'snap' : ''}" data-tile="${i}" aria-pressed="${sel}"><span>${s.v}</span></button>`;
    }).join('');
  }
  function opsHTML(t) {
    const names = { '+': t.add, '−': t.sub, '×': t.mul, '÷': t.div };
    return ['+', '−', '×', '÷'].map(o => `<button class="puck ${nums.op === o ? 'latched' : ''}" data-op="${o}" aria-label="${names[o]}" aria-pressed="${nums.op === o}">${I[o]}</button>`).join('');
  }
  function padHTML(t) {
    const rows = nums.steps.map((s, i) => `<li class="${i === nums.steps.length - 1 && nums.fresh >= 0 ? 'drop' : ''}">${equation(s.a.made ? m(s.a.v) : n(s.a.v), s.op, s.b.made ? m(s.b.v) : n(s.b.v), s.r)}</li>`);
    let pending = '';
    if (nums.sel !== null && nums.op) {
      const a = nums.slots[nums.sel];
      pending = `<li class="pending"><span class="eq" dir="ltr">${mini(a.v, a.made ? 'made' : tileClass(a.v))}<span class="sign">${I[nums.op]}</span><span class="mini blank">?</span></span></li>`;
    }
    const msg = nums.msg ? t[nums.msg] : (nums.sel !== null && nums.op) ? t.pickNum : nums.sel !== null ? t.pickOp : t.hint;
    return `<div class="pad-head"><h2>${t.working}</h2><p class="padmsg ${nums.msg ? 'warn' : ''}" role="status">${msg}</p></div><ol class="steps">${rows.join('')}${pending}</ol>`;
  }
  function lockHTML(t) {
    const b = best();
    return `<span class="lock-main">${t.lock} <b dir="ltr">${b}</b></span><span class="lock-sub">${t.away(Math.abs(TARGET - b))}</span>`;
  }
  function refreshNumbers() {
    const t = screen === 'rtl' ? STR.ar : STR.en;
    $('.rack').innerHTML = rackHTML(t);
    $('.ops').innerHTML = opsHTML(t);
    $('.pad-body').innerHTML = padHTML(t);
    $('.lockbtn').innerHTML = lockHTML(t);
    $('[data-act="undo"]').disabled = !nums.history.length;
    const ol = $('.steps'); ol.scrollTop = ol.scrollHeight;
  }
  function numbers(t = STR.en) {
    return `${topbar(t.numbers, t.round, { t: t === STR.ar ? t : null })}
    <main class="round numbers">
      <div class="timer-col">${runBlock('strip', t).replace('runwrap strip', 'runwrap strip only-narrow')}${runBlock('tall', t).replace('runwrap tall', 'runwrap tall only-wide')}</div>
      <div class="play-col">
        <div class="targetrow">
          <div class="plate"><span class="plate-label">${t.target}</span><span class="plate-num" dir="ltr">${TARGET}</span></div>
          ${counter(t)}
        </div>
        <div class="felt">
          <div class="rack">${rackHTML(t)}</div>
          <div class="ops">${opsHTML(t)}</div>
        </div>
      </div>
      <div class="side-col">
        <section class="pad"><div class="pad-body">${padHTML(t)}</div></section>
        <div class="actions">
          <button class="btn plain square" data-act="undo" aria-label="${t.undo}" ${nums.history.length ? '' : 'disabled'}>${I.undo}<span>${t.undo}</span></button>
          <button class="btn plain square" data-act="restart" aria-label="${t.restart}">${I.restart}<span>${t.restart}</span></button>
          <button class="btn go lockbtn" data-go="reveal">${lockHTML(t)}</button>
        </div>
      </div>
    </main>`;
  }

  /* ---------- REVEAL ---------- */
  const BEST_STEPS = [
    { a: n(75), op: '×', b: n(9), r: 675, say: 'Get close in one move.' },
    { a: n(50), op: '+', b: n(7), r: 57, say: 'You need 62 more. Start building it.' },
    { a: n(5), op: '+', b: m(57), r: 62, say: 'There’s the gap.' },
    { a: m(675), op: '+', b: m(62), r: 737, say: 'Exactly on target.' }
  ];
  function reveal() {
    return `${topbar('The reveal', 'Numbers · Round 2')}
    <main class="reveal">
      <section class="verdict enter" style="--d:0">
        <div class="verdict-head">
          <div><h2>So close!</h2><p>You made <b>732</b>, just <b>5 away</b>.</p></div>
          <div class="medal" aria-label="7 points out of 10"><span class="medal-num">7</span><span class="medal-of">of 10</span></div>
        </div>
        <div class="ruler" role="img" aria-label="Your 732 is 5 below the target of 737">
          <div class="ruler-wood" dir="ltr">
            ${Array.from({ length: 13 }, (_, i) => { const v = 728 + i; return `<span class="tick ${v % 5 === 0 ? 'major' : ''}" style="left:${(i + 0.5) / 13 * 100}%"></span>`; }).join('')}
            <span class="gap" style="left:${4.5 / 13 * 100}%;width:${5 / 13 * 100}%"><b>5</b></span>
            <span class="marker you" style="left:${4.5 / 13 * 100}%"><span class="flag">You 732</span></span>
            <span class="marker goal" style="left:${9.5 / 13 * 100}%"><span class="flag">Target 737</span></span>
          </div>
        </div>
        ${beads(7, 10, '7 points out of 10')}
        <div class="yours only-wide">
          <h3>Your route</h3>
          <ol>
            <li>${equation(n(75), '×', n(9), 675)}</li>
            <li>${equation(m(675), '+', n(50), 725)}</li>
            <li>${equation(m(725), '+', n(7), 732)}</li>
          </ol>
        </div>
      </section>

      <section class="route">
        <div class="route-head"><h2>The exact way</h2><button class="btn plain small" data-act="replay">${I.restart}<span>Replay</span></button></div>
        <ol class="route-steps">
          ${BEST_STEPS.map((s, i) => `<li class="rstep ${i === 3 ? 'final' : ''}" style="--i:${i}"><span class="stepno">${i + 1}</span><span class="rbody">${equation(s.a, s.op, s.b, s.r, i === 3)}<span class="say">${s.say}</span></span></li>`).join('')}
        </ol>
      </section>

      <aside class="tip">
        <span class="tip-pin" aria-hidden="true">${I.pin}</span>
        <h3>Coach’s tip</h3>
        <p>737 is <b dir="ltr">675 + 62</b>. So after <b dir="ltr">75 × 9</b>, don’t add your numbers one at a time: build <b>62</b> from 50, 7 and 5.</p>
        <div class="tip-sum">${equation(m(675), '+', m(62), 737, true)}</div>
      </aside>

      <div class="actions reveal-actions">
        <button class="btn plain" data-go="solve">All solutions</button>
        <button class="btn go" data-go="letters"><span>Next: Letters</span>${I.next}</button>
      </div>
    </main>`;
  }

  /* ---------- LETTERS ---------- */
  const LETTERS = 'AOCGRDSIY'.split('');
  let let_;
  function resetLetters() { let_ = { word: [2, 0, 4, 3, 1], jot: ['DAIRY'], order: [0, 1, 2, 3, 4, 5, 6, 7, 8], fresh: -1 }; }
  const WORDS = new Set(['SARCOID', 'CARGOS', 'CARDIO', 'RADIOS', 'ARGOSY', 'CIGARS', 'CARGO', 'DAIRY']);
  const currentWord = () => let_.word.map(i => LETTERS[i]).join('');
  function railHTML() {
    let s = '';
    for (let k = 0; k < 9; k++) {
      const i = let_.word[k];
      s += i === undefined
        ? `<span class="groove" aria-hidden="true"></span>`
        : `<button class="tile letter inrail ${let_.fresh === k ? 'snap' : ''}" data-rail="${k}" aria-label="Remove ${LETTERS[i]}"><span>${LETTERS[i]}</span></button>`;
    }
    return s;
  }
  function letterRackHTML() {
    return let_.order.map(i => let_.word.includes(i)
      ? `<div class="socket" aria-hidden="true"></div>`
      : `<button class="tile letter" data-letter="${i}"><span>${LETTERS[i]}</span></button>`).join('');
  }
  function jotHTML() {
    return let_.jot.length ? let_.jot.map(w => `<li><span>${w}</span><b>${w.length}</b></li>`).join('') : '<li class="empty">Nothing kept yet</li>';
  }
  function refreshLetters() {
    $('.rail-tiles').innerHTML = railHTML();
    $('.letter-rack').innerHTML = letterRackHTML();
    $('.jotlist').innerHTML = jotHTML();
    const len = let_.word.length;
    $('.wordlen').innerHTML = len ? `<b>${len}</b> letter${len > 1 ? 's' : ''}` : 'Tap letters to spell';
    $('.lockbtn').innerHTML = `<span class="lock-main">Lock in <b>${len}</b></span><span class="lock-sub">${currentWord() || '—'}</span>`;
    $('.lockbtn').disabled = !len;
  }
  function letters() {
    const len = let_.word.length;
    return `${topbar('Letters', 'Round 3')}
    <main class="round letters">
      <div class="timer-col">${runBlock('strip').replace('runwrap strip', 'runwrap strip only-narrow')}${runBlock('tall').replace('runwrap tall', 'runwrap tall only-wide')}</div>
      <div class="play-col">
        <div class="wordhead"><p class="wordlen"><b>${len}</b> letters</p>${counter(STR.en, 'compact')}</div>
        <div class="rail"><div class="rail-tiles" aria-label="Your word" dir="ltr">${railHTML()}</div></div>
        <div class="felt">
          <div class="letter-rack">${letterRackHTML()}</div>
          <div class="letter-tools">
            <button class="btn plain" data-act="lundo">${I.undo}<span>Undo</span></button>
            <button class="btn plain" data-act="lclear">${I.clear}<span>Clear</span></button>
            <button class="btn plain" data-act="lshuffle">${I.shuffle}<span>Shuffle</span></button>
          </div>
        </div>
      </div>
      <div class="side-col">
        <section class="pad">
          <div class="pad-head"><h2>Kept words</h2><button class="btn plain small" data-act="keep">Keep this one</button></div>
          <ul class="jotlist">${jotHTML()}</ul>
        </section>
        <div class="actions">
          <button class="btn go lockbtn" data-act="llock"><span class="lock-main">Lock in <b>${len}</b></span><span class="lock-sub">${currentWord()}</span></button>
        </div>
      </div>
    </main>`;
  }

  /* ---------- DAILY ---------- */
  const DAILY = [['Numbers', 7, 10, '75'], ['Letters', 6, 9, 'A'], ['Conundrum', 10, 10, '?']];
  function shareCard() {
    return `<figure class="sharecard" aria-label="Share card: Daily 212, 23 of 29, 12 day streak. It shows scores only, no answers.">
      <div class="sc-head">${mark('sc-mark')}<span><b>Countdown Solver</b><i>Daily #212 · 11 Dec 2026</i></span></div>
      <div class="sc-body">
        <div class="sc-total"><b>23</b><span>of 29</span></div>
        <div class="sc-tracks">
          ${DAILY.map(([name, s, max]) => `<div class="sc-track"><span class="sc-name">${name}</span><span class="sc-groove">${Array.from({ length: max }, (_, i) => `<i class="${i < s ? 'on' : ''}"></i>`).join('')}</span></div>`).join('')}
        </div>
      </div>
      <figcaption><span>12-day streak</span><span>No spoilers inside</span></figcaption>
    </figure>`;
  }
  function daily() {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S', 'M', 'T', 'W', 'T', 'F'];
    // 12 played days ending Friday 11 December 2026 (30 November was a Monday).
    // Today's peg is red and ringed.
    return `${topbar('Daily #212', 'Friday 11 December 2026')}
    <main class="daily">
      <section class="streak panel enter" style="--d:0">
        <div class="streak-num"><b>12</b><span>day<br>streak</span></div>
        <div class="pegboard" role="img" aria-label="Played every day for the last 12 days">
          ${days.map((d, i) => `<span class="hole ${i === 11 ? 'today' : ''}" style="--i:${i}"><i></i><em>${d}</em></span>`).join('')}
        </div>
      </section>
      <section class="scores panel enter" style="--d:1">
        <h2>Today’s rounds</h2>
        <ul>
          ${DAILY.map(([name, s, max, glyph]) => `<li><span class="mini glyph">${glyph}</span><span class="sname">${name}</span>${beads(s, max)}<span class="sval"><b>${s}</b>/${max}</span></li>`).join('')}
        </ul>
        <p class="totalline"><span>Total</span><span><b>23</b> / 29</span></p>
      </section>
      <section class="share enter" style="--d:2">
        ${shareCard()}
        <div class="actions">
          <button class="btn go" data-act="share">${I.share}<span>Share card</span></button>
          <button class="btn plain" data-act="copy">Copy as text</button>
        </div>
        <p class="nextnote only-wide">Next daily arrives at midnight.</p>
      </section>
    </main>`;
  }

  /* ---------- HOST ---------- */
  const PLAYERS = [['Priya', 41, true], ['Sam', 38, false], ['Mateo', 33, true], ['Jo', 27, false], ['Aisha', 24, true]];
  let answered = PLAYERS.map(p => p[2]);
  function host() {
    const count = answered.filter(Boolean).length;
    return `${topbar('Game night', 'Round 4 of 8 · Numbers')}
    <main class="host">
      <section class="stage">
        <div class="stage-top">
          <div class="plate big"><span class="plate-label">Target</span><span class="plate-num">737</span></div>
          ${counter(STR.en, 'big')}
        </div>
        <div class="felt hostfelt">
          <div class="hostrack">${START.map(v => `<div class="tile ${tileClass(v)} static"><span>${v}</span></div>`).join('')}</div>
        </div>
        ${runBlock('tv')}
      </section>
      <section class="board panel" aria-label="Scoreboard">
        <div class="board-head"><h2>Scores</h2><span class="tally"><b>${count}</b> of 5 locked in</span></div>
        <ol>
          ${PLAYERS.map(([name, score], i) => `<li class="player ${i === 0 ? 'lead' : ''}">
              <span class="rank">${i + 1}</span>${pawn(i)}
              <span class="pname">${name}<span class="bar"><i style="width:${score / 41 * 100}%"></i></span></span>
              <span class="status ${answered[i] ? 'locked' : 'thinking'}" data-p="${i}">${answered[i] ? `${I.check}<span>Locked in</span>` : `<span class="dots"><i></i><i></i><i></i></span><span>Thinking</span>`}</span>
              <span class="pscore">${score}</span></li>`).join('')}
        </ol>
        <p class="joinline"><span>Pass the device round to lock in an answer.</span></p>
      </section>
    </main>`;
  }

  /* ---------- SOLVE ---------- */
  // Each route checked by script (see NOTES.md). [a, op, b, result]
  const SOLUTIONS = [
    { name: 'Times nine, then 62', expr: '75 × 9 + (50 + 7 + 5)', used: 5, tag: 'Quickest', key: '75 × 9 lands 62 short. Everything else just builds 62.', steps: [[75, '×', 9, 675], [50, '+', 7, 57], [5, '+', 57, 62], [675, '+', 62, 737]] },
    { name: 'Through 73 tens', expr: '(75 + 7 − 9) × (50 ÷ 5) + 7', used: 6, tag: 'Neat', key: 'Make 73, multiply by ten, and you are only 7 short.', steps: [[75, '+', 7, 82], [82, '−', 9, 73], [50, '÷', 5, 10], [73, '×', 10, 730], [730, '+', 7, 737]] },
    { name: 'Overshoot to 800', expr: '50 × (9 + 7) − (75 − 7 − 5)', used: 6, tag: 'Sneaky', key: 'Overshoot to 800 on purpose, then take 63 back off.', steps: [[9, '+', 7, 16], [50, '×', 16, 800], [75, '−', 7, 68], [68, '−', 5, 63], [800, '−', 63, 737]] },
    { name: 'Two big products', expr: '(75 + 50) × 5 + (9 + 7) × 7', used: 6, tag: '', key: 'The big pair gives 625. The rest make exactly the 112 left over.', steps: [[75, '+', 50, 125], [125, '×', 5, 625], [9, '+', 7, 16], [16, '×', 7, 112], [625, '+', 112, 737]] },
    { name: 'Times seven', expr: '75 × 7 + 7 + (50 − 9) × 5', used: 6, tag: '', key: '75 × 7 gets you to 525. The other four tiles supply the last 212.', steps: [[75, '×', 7, 525], [525, '+', 7, 532], [50, '−', 9, 41], [41, '×', 5, 205], [532, '+', 205, 737]] }
  ];
  let solveSel = 0;
  function stepsFor(sol) {
    const made = [];
    return sol.steps.map(([a, op, b, r], i) => {
      const side = v => { const k = made.indexOf(v); if (k >= 0) { made.splice(k, 1); return m(v); } return n(v); };
      const A = side(a), B = side(b);
      made.push(r);
      return `<li class="wstep" style="--i:${i}"><span class="stepno">${i + 1}</span>${equation(A, op, B, r, i === sol.steps.length - 1)}</li>`;
    }).join('');
  }
  const keymove = s => `<p class="keymove"><b>The key move</b>${s.key}</p>`;
  function solve() {
    const sol = SOLUTIONS[solveSel];
    return `${topbar('Solve', 'Every way to the target')}
    <main class="solve">
      <section class="given panel">
        <div class="given-row">
          <div class="given-tiles">${START.map(v => `<span class="mini big ${tileClass(v)}">${v}</span>`).join('')}</div>
          <div class="plate small"><span class="plate-label">Target</span><span class="plate-num">737</span></div>
        </div>
        <div class="difficulty">
          <span class="weights" aria-hidden="true">${[1, 2, 3, 4, 5].map(i => `<i class="${i <= 3 ? 'on' : ''}" style="--h:${i}"></i>`).join('')}</span>
          <span class="diff-copy"><b>Medium</b><span>3 of 5 · exact answer exists</span></span>
          <button class="btn plain small" data-go="numbers">Edit tiles</button>
        </div>
      </section>
      <section class="sols">
        <h2><b>5</b> ways to make 737</h2>
        <ol>
          ${SOLUTIONS.map((s, i) => `<li class="${i === solveSel ? 'open' : ''}"><button class="sol ${i === solveSel ? 'on' : ''}" data-sol="${i}" aria-pressed="${i === solveSel}">
            <span class="sol-pin">${i === solveSel ? I.check : i + 1}</span>
            <span class="sol-copy"><b>${s.name}${s.tag ? `<em>${s.tag}</em>` : ''}</b><span dir="ltr">${s.expr}</span></span>
            <span class="sol-meta"><b>${s.steps.length}</b> steps</span></button>${i === solveSel ? `<div class="inline-steps only-narrow"><ol class="wsteps">${stepsFor(s)}</ol>${keymove(s)}</div>` : ''}</li>`).join('')}
        </ol>
      </section>
      <section class="workings panel">
        <div class="route-head"><div><h2>Step by step</h2><p class="solname">${sol.name} · uses ${sol.used} of 6 tiles</p></div><button class="btn plain small" data-act="walk">${I.play}<span>Walk through</span></button></div>
        <ol class="wsteps">${stepsFor(sol)}</ol>
        ${keymove(sol)}
      </section>
    </main>`;
  }

  /* ---------- ICON ---------- */
  function iconScreen() {
    const apps = [['#7d8f6a', 'Notes'], ['#c9895a', 'Maps'], ['#8b6a8f', 'Music'], ['#5f8a8b', 'Weather'], ['#a8554a', 'Photos'], ['#6f6a62', 'Clock'], ['#b79a53', 'Books'], ['ours', 'Countdown Solver'], ['#546e5a', 'Phone'], ['#8d7766', 'Camera'], ['#93566b', 'Health']];
    return `${topbar('App icon', 'The marble and the zig-zag')}
    <main class="iconpage">
      <section class="icon-hero"><img src="icon.svg" alt="App icon: a red glass marble rolling down a pale wooden zig-zag track on green felt"></section>
      <section class="icon-sizes panel">
        <h2>Small sizes</h2>
        <div class="sizes">${[96, 64, 48, 32].map(s => `<figure><img src="icon.svg" width="${s}" height="${s}" alt=""><figcaption>${s}px</figcaption></figure>`).join('')}</div>
        <p>Three shapes survive at any size: a green square, a pale zig-zag and one red dot.</p>
      </section>
      <section class="homescreen" aria-label="Mock phone home screen">
        <div class="apps">${apps.map(([c, name]) => `<figure>${c === 'ours' ? '<img src="icon.svg" alt="">' : `<span class="fake" style="--c:${c}"></span>`}<figcaption>${name === 'Countdown Solver' ? 'Countdown' : name}</figcaption></figure>`).join('')}</div>
        <div class="dock" aria-hidden="true">${['#5d7f58', '#b8744c', '#6c6f93', '#8a5a52'].map(c => `<span class="fake" style="--c:${c}"></span>`).join('')}</div>
      </section>
    </main>`;
  }

  /* ---------- render ---------- */
  function currentTheme() { return theme || (darkQuery.matches ? 'dark' : 'light'); }
  function applyTheme() { document.documentElement.dataset.theme = currentTheme(); }

  function render(entering = true) {
    applyTheme();
    const rtl = screen === 'rtl';
    document.documentElement.dir = rtl ? 'rtl' : 'ltr';
    document.documentElement.lang = rtl ? 'ar' : 'en';
    document.body.dataset.screen = screen;
    document.body.classList.toggle('still', STILL);
    document.body.classList.toggle('anim', entering && !STILL && !reduced());
    clock.runs = [];
    const views = { home, numbers: () => numbers(STR.en), rtl: () => numbers(STR.ar), reveal, letters, daily, host, solve, icon: iconScreen };
    app.innerHTML = views[screen]();
    mountRuns();
    mockbar();
  }
  function go(name) {
    if (name === 'numbers' && screen === 'rtl') name = 'rtl';
    screen = name;
    if (['numbers', 'letters', 'host', 'rtl'].includes(name)) resetClock();
    if (name === 'host') answered = PLAYERS.map(p => p[2]);
    const q = new URLSearchParams(location.search);
    q.set('screen', name);
    try { history.replaceState(null, '', '?' + q.toString()); } catch (e) { /* file:// may refuse */ }
    window.scrollTo(0, 0);
    render();
    if (name === 'host') scheduleAnswers();
  }
  /* The two players still thinking lock in while you watch. */
  let answerTimers = [];
  function scheduleAnswers() {
    answerTimers.forEach(clearTimeout);
    if (STILL) return;
    answerTimers = [[1, 3500], [3, 8000]].map(([i, ms]) => setTimeout(() => {
      if (screen !== 'host') return;
      answered[i] = true;
      const s = $(`.status[data-p="${i}"]`);
      s.className = 'status locked snap';
      s.innerHTML = `${I.check}<span>Locked in</span>`;
      $('.tally b').textContent = answered.filter(Boolean).length;
    }, ms));
  }

  function mockbar() {
    const bar = $('#mockbar');
    if (STILL) { bar.hidden = true; return; }
    const open = bar.querySelector('details') && bar.querySelector('details').open;
    bar.innerHTML = `<details ${open ? 'open' : ''}><summary>Mock</summary><div>${SCREENS.map(s => `<button data-go="${s}" class="${s === screen ? 'on' : ''}">${s}</button>`).join('')}<button data-act="theme">theme</button></div></details>`;
  }

  let toastTimer;
  function toast(text) {
    const t = $('#toast');
    t.textContent = text;
    t.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.classList.remove('show'), 2600);
  }
  const buzz = ms => { if (navigator.vibrate && !reduced() && navigator.userActivation && navigator.userActivation.hasBeenActive) navigator.vibrate(ms); };

  function shake(el) {
    if (!el || reduced()) return;
    el.classList.remove('shake'); void el.offsetWidth; el.classList.add('shake');
  }

  document.addEventListener('click', e => {
    const b = e.target.closest('button');
    if (!b || b.disabled) return;
    const d = b.dataset;
    if (d.go) { go(d.go); return; }
    if (d.tile !== undefined) {
      const i = +d.tile;
      nums.msg = null; nums.fresh = -1;
      if (nums.sel === null || (!nums.op && nums.sel !== i)) nums.sel = i;
      else if (nums.sel === i) { nums.sel = null; nums.op = null; }
      else {
        const err = combine(i);
        if (err) { nums.msg = err; refreshNumbers(); shake($(`[data-tile="${i}"]`)); return; }
        buzz(18);
      }
      buzz(8);
      refreshNumbers();
      return;
    }
    if (d.op) {
      nums.fresh = -1;
      if (nums.sel === null) { nums.msg = 'needNum'; refreshNumbers(); shake($('.rack')); return; }
      nums.msg = null;
      nums.op = nums.op === d.op ? null : d.op;
      buzz(8);
      refreshNumbers();
      return;
    }
    if (d.letter !== undefined) { let_.fresh = let_.word.length; let_.word.push(+d.letter); buzz(8); refreshLetters(); return; }
    if (d.rail !== undefined) { let_.word.splice(+d.rail, 1); let_.fresh = -1; buzz(8); refreshLetters(); return; }
    if (d.sol !== undefined) {
      solveSel = +d.sol;
      render(false);
      if (!reduced() && !STILL) $$('.wsteps').forEach(w => w.classList.add('walking'));
      if (!wideQuery.matches) $('.sols li.open').scrollIntoView({ behavior: 'auto', block: 'nearest' });
      return;
    }
    switch (d.act) {
      case 'theme':
        theme = currentTheme() === 'dark' ? 'light' : 'dark';
        { const q = new URLSearchParams(location.search); q.set('theme', theme); try { history.replaceState(null, '', '?' + q); } catch (err) { /* ignore */ } }
        applyTheme();
        $$('.theme-btn .knob').forEach(k => { k.innerHTML = theme === 'dark' ? I.moon : I.sun; });
        break;
      case 'pause':
        if (STILL) break;
        if (clock.left <= 0) { resetClock(); clock.left = 30; } else clock.running = !clock.running;
        $$('.runwrap').forEach(r => r.classList.toggle('is-paused', !clock.running));
        paintClock(); buzz(12);
        break;
      case 'undo':
        if (nums.history.length) { Object.assign(nums, JSON.parse(nums.history.pop())); nums.sel = null; nums.op = null; nums.msg = null; nums.fresh = -1; refreshNumbers(); }
        break;
      case 'restart': resetNumbers(false); refreshNumbers(); break;
      case 'replay': render(true); break;
      case 'lundo': let_.word.pop(); let_.fresh = -1; refreshLetters(); break;
      case 'lclear': let_.word = []; let_.fresh = -1; refreshLetters(); break;
      case 'lshuffle':
        for (let i = 8; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [let_.order[i], let_.order[j]] = [let_.order[j], let_.order[i]]; }
        refreshLetters(); if (!reduced()) $$('.letter-rack .tile').forEach((t, i) => { t.style.animationDelay = i * 30 + 'ms'; t.classList.add('snap'); });
        break;
      case 'keep': {
        const w = currentWord();
        if (!WORDS.has(w)) { toast(w ? `${w} isn’t in the word list` : 'Spell a word first'); shake($('.rail')); }
        else if (!let_.jot.includes(w)) { let_.jot.push(w); refreshLetters(); }
        break;
      }
      case 'llock': {
        const w = currentWord();
        if (WORDS.has(w)) toast(`${w} scores ${w.length}. The longest was SARCOID, 7.`);
        else { toast(`${w} isn’t in the word list`); shake($('.rail')); }
        break;
      }
      case 'walk': { const w = $('.workings .wsteps'); w.classList.remove('walking'); void w.offsetWidth; if (!reduced()) w.classList.add('walking'); break; }
      case 'share': toast('Mock: the system share sheet opens here.'); break;
      case 'copy': toast('Mock: copied “Daily #212 · 23/29 · 12-day streak”.'); break;
      case 'conundrum': toast('The Conundrum round isn’t part of this mock.'); break;
      default: break;
    }
  });

  let lastSize = '';
  let resizeTimer;
  window.addEventListener('resize', () => {
    clearTimeout(resizeTimer);
    resizeTimer = setTimeout(() => {
      const size = window.innerWidth + 'x' + window.innerHeight;
      if (size !== lastSize) { lastSize = size; render(false); }
    }, 120);
  });
  darkQuery.addEventListener('change', () => { if (!theme) render(false); });
  reducedQuery.addEventListener('change', () => render(false));

  resetNumbers(true);
  resetLetters();
  resetClock();
  lastSize = window.innerWidth + 'x' + window.innerHeight;
  render();
  if (screen === 'host') scheduleAnswers();
  requestAnimationFrame(frame);
})();
