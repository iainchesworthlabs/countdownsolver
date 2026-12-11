/* Countdown Solver: "Arcade" design mock. Classic script, no dependencies. */
(function () {
  'use strict';

  var q = new URLSearchParams(location.search);
  var STILL = q.get('still') === '1';
  var REDUCED = matchMedia('(prefers-reduced-motion: reduce)').matches;
  var SCREENS = ['home', 'numbers', 'reveal', 'letters', 'daily', 'host', 'solve', 'rtl', 'icon'];
  var screen = SCREENS.indexOf(q.get('screen')) >= 0 ? q.get('screen') : 'home';
  var app = document.getElementById('app');
  var fx = document.getElementById('fx');
  var live = document.getElementById('live');
  var TOTAL = 30;

  /* ---------- icons ---------- */
  var P = {
    back: '<path d="M14 4 5 12l9 8v-5h6V9h-6z"/>',
    sun: '<circle cx="12" cy="12" r="5.5"/><path d="M10.500 0h3v4.500h-3zM10.500 19.500h3V24h-3zM0 10.500h4.500v3H0zM19.500 10.500H24v3h-4.500zM2.500 4.600 4.600 2.500l3.200 3.200-2.100 2.100zM16.200 18.300l2.100-2.100 3.200 3.200-2.100 2.100zM19.400 2.500l2.100 2.100-3.200 3.200-2.100-2.100zM5.700 16.200l2.100 2.100-3.200 3.200-2.100-2.100z"/>',
    moon: '<path d="M10 2 3 7v10l7 5h8l3-3h-7l-4-4V8l4-4h5l-3-2z"/>',
    undo: '<path d="M9 3 2 9l7 6v-4h6l3 3-3 3H8v4h9l5-5v-4l-5-5H9z"/>',
    clear: '<path d="m5 2 7 7 7-7 3 3-7 7 7 7-3 3-7-7-7 7-3-3 7-7-7-7z"/>',
    check: '<path d="m2 12 4-4 4 4 8-9 4 4-12 13z"/>',
    arrow: '<path d="M10 4l9 8-9 8v-5H4V9h6z"/>',
    share: '<path d="M12 1 5 8h4v8h6V8h4zM3 13h3v7h12v-7h3v10H3z"/>',
    replay: '<path d="M12 3a9 9 0 1 0 9 9h-4a5 5 0 1 1-5-5v4l7-5.500L12 0z"/>',
    people: '<path d="M4 3h6v6H4zM14 3h6v6h-6zM2 12h10v9H2zM13 12h9v9h-9z"/>',
    search: '<path d="M2 2h14v14H2zm4 4v6h6V6zM14 17l3-3 6 6-3 3z" fill-rule="evenodd"/>',
    lock: '<path d="M7 10V6l3-3h4l3 3v4h3v11H4V10zm3 0h4V7h-4z" fill-rule="evenodd"/>'
  };
  function icon(n, cls) {
    return '<svg class="ic ' + (cls || '') + '" viewBox="0 0 24 24" aria-hidden="true" fill="currentColor">' + P[n] + '</svg>';
  }

  /* ---------- shared pieces ---------- */
  function themeBtn() {
    var dark = document.documentElement.dataset.theme === 'dark';
    return '<button class="sq theme" data-act="theme" aria-label="' + (dark ? 'Switch to light theme' : 'Switch to dark theme') + '">' +
      icon(dark ? 'sun' : 'moon') + '</button>';
  }

  function nav(current) {
    var items = [['numbers', 'Play'], ['daily', 'Daily'], ['host', 'Host'], ['solve', 'Solve']];
    return '<nav class="topnav" aria-label="Modes">' + items.map(function (i) {
      var on = i[0] === current;
      return '<button data-go="' + i[0] + '"' + (on ? ' aria-current="page" class="on"' : '') + '><span>' + i[1] + '</span></button>';
    }).join('') + '</nav>';
  }

  function bar(title, sub, current, backLabel) {
    return '<header class="bar">' +
      '<button class="sq" data-go="home" aria-label="' + (backLabel || 'Back to home') + '">' + icon('back', 'flip') + '</button>' +
      '<div class="bar-title"><h1><span>' + title + '</span></h1>' + (sub ? '<p>' + sub + '</p>' : '') + '</div>' +
      nav(current) + themeBtn() + '</header>';
  }

  function tower(secs, label, unit) {
    var blocks = '';
    for (var n = TOTAL; n >= 1; n--) {
      var zone = n > 20 ? 'z3' : n > 10 ? 'z2' : 'z1';
      blocks += '<i class="blk ' + zone + (n > secs ? ' gone' : '') + (n === secs ? ' top' : '') + '" data-n="' + n + '"></i>';
    }
    return '<div class="tower' + heat(secs) + '" role="timer" aria-label="' + (label || secs + ' seconds left') + '" data-act="restart">' +
      '<div class="t-num"><b>' + secs + '</b><small>' + (unit || 'sec') + '</small></div>' +
      '<div class="t-stack">' + blocks + '</div></div>';
  }
  function heat(s) { return s <= 5 ? ' hot hotter' : s <= 10 ? ' hot' : ''; }

  function pips(on, of, cls) {
    var h = '<span class="pips ' + (cls || '') + '" aria-hidden="true">';
    for (var i = 0; i < of; i++) h += '<i class="' + (i < on ? 'on' : '') + '" style="--i:' + i + '"></i>';
    return h + '</span>';
  }

  function eq(a, op, b, r) {
    return '<span class="eq" dir="ltr"><span>' + a + '</span><em>' + op + '</em><span>' + b + '</span><em>=</em><strong>' + r + '</strong></span>';
  }

  /* ---------- timer ---------- */
  var clock = { left: 0, id: null };
  function stopClock() { if (clock.id) clearInterval(clock.id); clock.id = null; }
  function startClock(from, onZero) {
    stopClock();
    clock.left = from;
    if (STILL) return;
    clock.id = setInterval(function () {
      if (clock.left <= 0) return;
      var gone = clock.left;
      clock.left--;
      var t = app.querySelector('.tower');
      if (!t) return;
      var b = t.querySelector('.blk[data-n="' + gone + '"]');
      if (b) {
        if (!REDUCED) knock(b);
        b.classList.add('gone'); b.classList.remove('top');
      }
      var nx = t.querySelector('.blk[data-n="' + clock.left + '"]');
      if (nx) nx.classList.add('top');
      t.querySelector('.t-num b').textContent = clock.left;
      t.className = 'tower' + heat(clock.left);
      t.setAttribute('aria-label', clock.left + ' seconds left');
      if (clock.left === 10 || clock.left === 5) live.textContent = clock.left + ' seconds left';
      if (clock.left === 0) { stopClock(); onZero(); }
    }, 1000);
  }
  /* the spent block gets kicked off the tower */
  function knock(el) {
    var r = el.getBoundingClientRect();
    var c = document.createElement('i');
    c.className = 'flying ' + el.className;
    c.style.cssText = 'left:' + r.left + 'px;top:' + r.top + 'px;width:' + r.width + 'px;height:' + r.height + 'px';
    fx.appendChild(c);
    var dir = r.left > innerWidth / 2 ? -1 : 1;
    c.animate([
      { transform: 'translate(0,0) rotate(0)', opacity: 1 },
      { transform: 'translate(' + dir * 46 + 'px,-22px) rotate(' + dir * 24 + 'deg)', opacity: 1, offset: .35 },
      { transform: 'translate(' + dir * 90 + 'px,120px) rotate(' + dir * 80 + 'deg)', opacity: 0 }
    ], { duration: 700, easing: 'cubic-bezier(.3,.6,.6,1)' }).onfinish = function () { c.remove(); };
  }

  function burst(el, n) {
    if (STILL || REDUCED || !el) return;
    var r = el.getBoundingClientRect(), x = r.left + r.width / 2, y = r.top + r.height / 2;
    var cols = ['var(--coral)', 'var(--lime)', 'var(--violet)', 'var(--pink)'];
    for (var i = 0; i < (n || 18); i++) {
      var c = document.createElement('i');
      c.className = 'chip';
      c.style.cssText = 'left:' + x + 'px;top:' + y + 'px;background:' + cols[i % 4];
      fx.appendChild(c);
      var a = (i / (n || 18)) * Math.PI * 2, d = 70 + Math.random() * 90;
      c.animate([
        { transform: 'translate(-50%,-50%) scale(.4)', opacity: 1 },
        { transform: 'translate(' + (Math.cos(a) * d) + 'px,' + (Math.sin(a) * d) + 'px) rotate(' + (Math.random() * 360) + 'deg) scale(1)', opacity: 1, offset: .7 },
        { transform: 'translate(' + (Math.cos(a) * d) + 'px,' + (Math.sin(a) * d + 40) + 'px) rotate(360deg) scale(0)', opacity: 0 }
      ], { duration: 800, easing: 'cubic-bezier(.1,.8,.3,1)' }).onfinish = function () { this.effect.target.remove(); };
    }
  }
  function shake() {
    if (STILL || REDUCED) return;
    app.animate([{ transform: 'translate(0)' }, { transform: 'translate(-5px,2px)' }, { transform: 'translate(4px,-2px)' },
      { transform: 'translate(-2px,1px)' }, { transform: 'translate(0)' }], { duration: 260 });
  }

  /* ---------- HOME ---------- */
  function home() {
    var deco = '';
    for (var k = 0; k < 30; k++) deco += '<i class="' + (k < 10 ? 'violet' : k < 20 ? 'paper' : 'lime') + '" style="--i:' + k + '"></i>';
    var week = ['S', 'S', 'M', 'T', 'W', 'T', 'F'].map(function (d, i) {
      return '<li class="' + (i < 6 ? 'done' : 'today') + '" style="--i:' + i + '"><i>' + (i < 6 ? icon('check') : '?') + '</i><span>' + d + '</span></li>';
    }).join('');
    return '<div class="screen home">' +
      '<header class="brandbar"><img src="icon.svg" alt="" width="48" height="48">' +
      '<h1 class="wordmark"><span>Countdown</span><span>Solver</span></h1>' + nav('') + themeBtn() + '</header>' +
      '<main class="home-grid">' +
      '<section class="mode play pop" style="--d:0" aria-labelledby="h-play">' +
        '<div class="deco" aria-hidden="true">' + deco + '</div>' +
        '<h2 id="h-play" class="mega">Play</h2>' +
        '<p>30 blocks. 30 seconds.<br>Then the solver coaches you.</p>' +
        '<div class="rounds">' +
          '<button class="btn paper" data-go="numbers"><b dir="ltr">75×9</b><span>Numbers</span></button>' +
          '<button class="btn paper" data-go="letters"><b>ABC</b><span>Letters</span></button>' +
          '<button class="btn paper" data-go="letters"><b>?!</b><span>Conundrum</span></button>' +
        '</div>' +
      '</section>' +
      '<button class="mode daily pop" style="--d:1" data-go="daily">' +
        '<span class="m-head"><span class="m-title">Daily</span><span class="tag">#212</span></span>' +
        '<span class="streak"><b>12</b><span>day<br>streak</span></span>' +
        '<ol class="week" aria-label="This week: six days done, today to play">' + week + '</ol>' +
        '<span class="m-sub">Same tiles for everyone. Today is waiting.</span>' +
      '</button>' +
      '<button class="mode host pop" style="--d:2" data-go="host">' +
        icon('people', 'm-icon') + '<span class="m-title">Host</span><span class="m-sub">Game night for 2 to 8</span>' +
      '</button>' +
      '<button class="mode solve pop" style="--d:3" data-go="solve">' +
        icon('search', 'm-icon') + '<span class="m-title">Solve</span><span class="m-sub">Every answer, step by step</span>' +
      '</button>' +
      '</main></div>';
  }

  /* ---------- NUMBERS ---------- */
  var T = {
    en: { title: 'Numbers', sub: 'Round 2 · up to 10 points', target: 'Target', closest: 'Your closest', away: function (n) { return n === 0 ? 'Exact!' : n + ' away'; },
      work: 'Your working', empty: 'Tap a number, a sign, then another number.', next: 'Now pick a second number', undo: 'Undo', reset: 'Reset', submit: 'Lock it in',
      unit: 'sec', secs: 'seconds left', tiles: 'Your numbers', ops: 'Operations', neg: 'Keep it above zero', frac: 'That does not divide evenly', back: 'Back to home', hint: 'Exact scores 10. Within 5 scores 7.' },
    ar: { title: 'الأرقام', sub: 'الجولة 2 · حتى 10 نقاط', target: 'الهدف', closest: 'أقرب نتيجة', away: function (n) { return n === 0 ? 'تمامًا!' : 'الفرق ' + n; },
      work: 'خطواتك', empty: 'اختر عددًا، ثم عملية، ثم عددًا آخر.', next: 'اختر الآن العدد الثاني', undo: 'تراجع', reset: 'من البداية', submit: 'ثبّت الإجابة',
      unit: 'ثانية', secs: 'ثانية متبقية', tiles: 'أعدادك', ops: 'العمليات', neg: 'يجب أن تبقى النتيجة أكبر من صفر', frac: 'القسمة ليست صحيحة', back: 'العودة إلى الرئيسية', hint: 'الإجابة الدقيقة بعشر نقاط.' }
  };
  var START = [50, 7, 75, 9, 5, 7], TARGET = 737;
  var num;
  function newNum(prefill) {
    num = { tiles: START.map(function (v) { return { v: v }; }), sel: null, op: null, steps: [], undo: [], fresh: -1, msg: '' };
    if (prefill) { combine(2, '×', 3); num.sel = 2; num.op = '+'; num.fresh = -1; }
  }
  function combine(i, op, j) {
    var a = num.tiles[i].v, b = num.tiles[j].v, r;
    if (op === '+') r = a + b;
    else if (op === '×') r = a * b;
    else if (op === '−') { r = a - b; if (r <= 0) return 'neg'; }
    else { if (a % b !== 0) return 'frac'; r = a / b; }
    num.undo.push({ tiles: num.tiles.slice(), steps: num.steps.slice() });
    num.tiles = num.tiles.slice();
    num.tiles[i] = { v: r, made: true };
    num.tiles[j] = null;
    num.steps.push([a, op, b, r]);
    num.sel = null; num.op = null; num.fresh = i;
    return null;
  }
  function closest() {
    var best = null;
    num.tiles.forEach(function (t) { if (t && (best === null || Math.abs(t.v - TARGET) < Math.abs(best - TARGET))) best = t.v; });
    return best;
  }
  function numbers(lang) {
    var s = T[lang];
    var tiles = num.tiles.map(function (t, i) {
      if (!t) return '<span class="slot" aria-hidden="true"></span>';
      var cls = 'tile' + (t.made ? ' made' : '') + (num.sel === i ? ' sel' : '') + (num.fresh === i ? ' fresh' : '') + (t.v > 999 ? ' long' : '');
      return '<button class="' + cls + '" data-tile="' + i + '" aria-pressed="' + (num.sel === i) + '"><span dir="ltr">' + t.v + '</span></button>';
    }).join('');
    var ops = ['+', '−', '×', '÷'].map(function (o) {
      return '<button class="op' + (num.op === o ? ' sel' : '') + '" data-op="' + o + '" aria-pressed="' + (num.op === o) + '" aria-label="' + o + '">' + o + '</button>';
    }).join('');
    var c = closest();
    var steps = num.steps.map(function (st, k) {
      return '<li class="' + (k === num.steps.length - 1 ? 'last' : '') + '"><span class="n">' + (k + 1) + '</span>' + eq(st[0], st[1], st[2], st[3]) + '</li>';
    }).join('');
    var pending = '';
    if (num.sel !== null && num.tiles[num.sel]) {
      pending = '<li class="pending"><span class="n">' + (num.steps.length + 1) + '</span><span class="eq" dir="ltr"><span>' + num.tiles[num.sel].v + '</span><em>' + (num.op || '·') + '</em><span class="q">?</span></span></li>';
    }
    return '<div class="screen play-screen numbers"' + (lang === 'ar' ? ' dir="rtl" lang="ar"' : '') + '>' +
      (lang === 'ar' ? bar(s.title, s.sub, '', s.back).replace(/<nav[\s\S]*<\/nav>/, '<span class="topnav"></span>') : bar(s.title, s.sub, 'numbers')) +
      '<main class="play-grid">' +
      tower(clock.left, clock.left + ' ' + s.secs, s.unit) +
      '<section class="target pop" style="--d:0"><span class="label">' + s.target + '</span><b dir="ltr">' + TARGET + '</b>' +
        '<div class="near"><span>' + s.closest + '</span><strong dir="ltr">' + c + '</strong><span class="gap">' + s.away(Math.abs(c - TARGET)) + '</span></div></section>' +
      '<section class="working" aria-label="' + s.work + '"><h2 class="label">' + s.work + '</h2>' +
        '<ol>' + steps + pending + '</ol>' +
        (!steps && !pending ? '<p class="empty">' + s.empty + '</p>' : '') +
        '<p class="msg" role="status">' + (num.msg ? s[num.msg] : '') + '</p>' +
        '<p class="hint">' + s.hint + '</p></section>' +
      '<section class="tiles" aria-label="' + s.tiles + '">' + tiles + '</section>' +
      '<section class="ops" aria-label="' + s.ops + '">' + ops + '</section>' +
      '<section class="actions">' +
        '<button class="btn paper small" data-act="undo"' + (num.undo.length || num.sel !== null ? '' : ' disabled') + '>' + icon('undo', 'flip') + '<span>' + s.undo + '</span></button>' +
        '<button class="btn paper small reset" data-act="reset">' + icon('clear') + '<span>' + s.reset + '</span></button>' +
        '<button class="btn coral go" data-act="submit"><span>' + s.submit + '</span>' + icon('arrow', 'flip') + '</button>' +
      '</section></main></div>';
  }

  /* ---------- REVEAL ---------- */
  var BEST = [[75, '×', 9, 675], [50, '+', 7, 57], [5, '+', 57, 62], [675, '+', 62, 737]];
  function reveal() {
    var steps = BEST.map(function (s, i) {
      return '<li class="slam' + (i === 3 ? ' final' : '') + '" style="--d:' + i + '"><span class="n">' + (i + 1) + '</span>' + eq(s[0], s[1], s[2], s[3]) +
        (i === 3 ? '<span class="hit">' + icon('check') + 'Bang on</span>' : '') + '</li>';
    }).join('');
    return '<div class="screen reveal">' + bar('The reveal', 'Numbers · target 737', 'numbers') +
      '<main class="reveal-grid">' +
      '<section class="verdict pop" style="--d:0">' +
        '<div class="rays" aria-hidden="true"></div>' +
        '<p class="v-kicker">So close!</p>' +
        '<h2><b>5</b> <span>away</span></h2>' +
        '<div class="score" aria-label="7 points out of 10"><span class="s-num"><b data-count="7">' + (STILL ? 7 : 0) + '</b><small>/10</small></span>' + pips(7, 10, 'big') + '</div>' +
        '<dl class="versus">' +
          '<div class="you"><dt>You</dt><dd>732</dd><dd class="how" dir="ltr">75×9, +50, +7</dd></div>' +
          '<div class="best"><dt>Best</dt><dd>737</dd><dd class="how">Exact</dd></div>' +
        '</dl>' +
      '</section>' +
      '<section class="story"><h2 class="label">How to hit 737</h2><ol class="steps">' + steps + '</ol></section>' +
      '<aside class="coach pop" style="--d:5"><span class="tag">Coach</span>' +
        '<p><strong dir="ltr">737 is 675 + 62.</strong> So after <bdi dir="ltr">75×9</bdi>, build 62 from 50, 7 and 5.</p>' +
        '<p class="extra">You also had a 5 spare. <bdi dir="ltr">732 + 5</bdi> was right there.</p></aside>' +
      '<div class="actions">' +
        '<button class="btn paper small" data-act="replay">' + icon('replay') + '<span>Replay</span></button>' +
        '<button class="btn coral go" data-go="letters"><span>Next: letters</span>' + icon('arrow') + '</button>' +
      '</div></main></div>';
  }

  /* ---------- LETTERS ---------- */
  var LETTERS = ['A', 'O', 'C', 'G', 'R', 'D', 'S', 'I', 'Y'];
  var word = [], locked = '', letterMsg = '';
  /* a mock word list, not the app's dictionary */
  var WORDS = 'SARCOID CARGOS CARDIO RADIOS ARGOSY CIGARS CARGO DAIRY ACID AGO AID AIR ARC CAD CAR CARD CARDS CIGAR COG COY CRAG CRY DAIS DAY DIG DOG GAS GOAD GRAY GRID RADIO RAGS RAID RAG ROAD ROADS SAD SAGO SAID SCAR SCARY SOAR SODA STAY'.split(' ');
  function letters() {
    var tiles = LETTERS.map(function (l, i) {
      var used = word.indexOf(i) >= 0;
      return '<button class="tile letter' + (used ? ' used' : '') + '" data-letter="' + i + '" aria-pressed="' + used + '" aria-label="' + l + (used ? ', used' : '') + '"><span>' + l + '</span></button>';
    }).join('');
    var slots = '';
    for (var i = 0; i < 9; i++) {
      var f = word[i] !== undefined;
      slots += '<i class="' + (f ? 'full' : '') + (i === word.length - 1 && !STILL ? ' fresh' : '') + '">' + (f ? LETTERS[word[i]] : '') + '</i>';
    }
    var n = word.length;
    return '<div class="screen play-screen letters">' + bar('Letters', 'Round 3 · longest word wins', 'numbers') +
      '<main class="play-grid">' + tower(clock.left) +
      '<section class="wordbox pop" style="--d:0"><div class="slots" aria-label="Your word: ' + word.map(function (i) { return LETTERS[i]; }).join('') + '">' + slots + '</div>' +
        '<div class="worth"><b>' + n + '</b><span>letter' + (n === 1 ? '' : 's') + '<br>worth ' + n + (n === 1 ? ' point' : ' points') + '</span>' + pips(n, 9) + '</div></section>' +
      '<section class="working" aria-label="Words you have banked"><h2 class="label">Banked words</h2><ul class="banked">' +
        (locked ? '<li class="best"><b>' + locked + '</b><span>' + locked.length + '</span></li>' : '') +
        '<li><b>RAGS</b><span>4</span></li><li><b>CAD</b><span>3</span></li></ul>' +
        '<p class="msg" role="status">' + letterMsg + '</p><p class="hint">Bank as many as you like. Your longest counts.</p></section>' +
      '<section class="tiles nine" aria-label="Your letters">' + tiles + '</section>' +
      '<section class="actions">' +
        '<button class="btn paper small" data-act="lundo"' + (n ? '' : ' disabled') + '>' + icon('undo') + '<span>Undo</span></button>' +
        '<button class="btn paper small" data-act="lclear"' + (n ? '' : ' disabled') + '>' + icon('clear') + '<span>Clear</span></button>' +
        '<button class="btn coral go" data-act="bank"' + (n > 1 ? '' : ' disabled') + '><span>Bank word</span>' + icon('arrow') + '</button>' +
      '</section></main></div>';
  }

  /* ---------- DAILY ---------- */
  function daily() {
    var rounds = [['Numbers', 7, 10, 'coral', '5 away'], ['Letters', 6, 9, 'pink', '6 letters'], ['Conundrum', 10, 10, 'lime', 'Solved']];
    var rows = rounds.map(function (r, i) {
      return '<li class="slam ' + r[3] + '" style="--d:' + i + '"><span class="r-name"><b>' + r[0] + '</b><small>' + r[4] + '</small></span>' + pips(r[1], r[2]) +
        '<span class="r-score"><b>' + r[1] + '</b>/' + r[2] + '</span></li>';
    }).join('');
    var sky = rounds.map(function (r) {
      var h = '<div class="sk ' + r[3] + '"><span class="sk-stack">';
      for (var i = r[2]; i >= 1; i--) h += '<i class="' + (i <= r[1] ? 'on' : '') + '" style="--i:' + i + '"></i>';
      return h + '</span><b>' + r[1] + '</b><small>' + r[0] + '</small></div>';
    }).join('');
    var streak = '';
    for (var i = 1; i <= 14; i++) streak += '<i class="' + (i <= 12 ? 'on' : '') + (i === 12 ? ' now' : '') + (i === 14 ? ' goal' : '') + '" style="--i:' + i + '"></i>';
    return '<div class="screen daily-screen">' + bar('Daily #212', 'Friday 11 December 2026', 'daily') +
      '<main class="daily-grid">' +
      '<section class="streakbox pop" style="--d:0"><div class="streak"><b data-count="12">' + (STILL ? 12 : 0) + '</b><span>day<br>streak</span></div>' +
        '<div class="ladder"><div class="ladder-row" aria-hidden="true">' + streak + '</div><p>2 more days to a fortnight</p></div></section>' +
      '<section class="results"><h2 class="label">Today</h2><ol>' + rows + '</ol>' +
        '<p class="total"><span>Total</span><span><b data-count="23">' + (STILL ? 23 : 0) + '</b>/29</span></p></section>' +
      '<section class="cardwrap"><figure class="sharecard pop" style="--d:3" aria-label="Share card: Daily 212, 23 out of 29, 12 day streak. No answers shown.">' +
        '<div class="sc-top"><span class="sc-brand">Countdown<br>Solver</span><span class="sc-no">#212<small>11 Dec 2026</small></span></div>' +
        '<div class="sc-mid"><div class="sky" aria-hidden="true">' + sky + '</div>' +
        '<div class="sc-total"><b>23</b><span>out of 29</span></div></div>' +
        '<figcaption><span>12-day streak</span><span>Beat my stack?</span></figcaption></figure></section>' +
      '<div class="actions"><button class="btn paper small" data-act="copy">Copy</button>' +
        '<button class="btn coral go" data-act="share"><span>Share my stack</span>' + icon('share') + '</button></div>' +
      '</main></div>';
  }

  /* ---------- HOST ---------- */
  function host() {
    var players = [['Priya', 41, true, 'coral'], ['Sam', 38, false, 'lime'], ['Mateo', 33, true, 'violet'], ['Jo', 27, false, 'pink'], ['Aisha', 24, true, 'paper']];
    var board = players.map(function (p, i) {
      return '<li class="slam" style="--d:' + i + '"><span class="rank ' + p[3] + '">' + (i + 1) + '</span>' +
        '<span class="p-name">' + p[0] + '<span class="p-bar" aria-hidden="true"><i class="' + p[3] + '" style="width:' + Math.round(p[1] / 41 * 100) + '%"></i></span></span>' +
        '<span class="status ' + (p[2] ? 'in' : 'wait') + '">' + (p[2] ? icon('lock') + 'Locked in' : '<span class="dots" aria-hidden="true"><i></i><i></i><i></i></span>Thinking') + '</span>' +
        '<span class="p-score">' + p[1] + '</span></li>';
    }).join('');
    var tiles = START.map(function (v, i) { return '<span class="tile pop" style="--d:' + i + '"><span>' + v + '</span></span>'; }).join('');
    return '<div class="screen host-screen">' +
      '<header class="hostbar"><button class="sq" data-go="home" aria-label="Back to home">' + icon('back') + '</button>' +
      '<h1><span>Game night</span></h1>' +
      '<div class="roundmeter"><span>Round <b>4</b> of 8</span>' + pips(4, 8) + '</div>' +
      '<span class="kind">Numbers</span>' + themeBtn() + '</header>' +
      '<main class="host-grid">' +
      '<section class="stage"><div class="target pop" style="--d:0"><span class="label">Target</span><b>737</b></div>' +
        '<div class="host-tiles" aria-label="Current numbers">' + tiles + '</div>' +
        '<div class="host-actions"><button class="btn paper small" data-act="restart">' + icon('replay') + '<span>Restart clock</span></button>' +
        '<button class="btn coral go" data-go="reveal"><span>Reveal answers</span>' + icon('arrow') + '</button></div></section>' +
      tower(clock.left) +
      '<section class="board" aria-label="Scoreboard"><h2 class="label"><span>Scores</span><span>3 of 5 locked in</span></h2><ol>' + board + '</ol></section>' +
      '</main></div>';
  }

  /* ---------- SOLVE ---------- */
  /* every line of every route checked by script */
  var ROUTES = [
    { name: 'Build the 62', note: '4 steps', tag: 'Easiest', steps: BEST, why: 'Get near with the big multiply, then make the gap from the small numbers.' },
    { name: 'Tens trick', note: '5 steps', tag: 'All six', steps: [[75, '+', 7, 82], [82, '−', 9, 73], [50, '÷', 5, 10], [73, '×', 10, 730], [730, '+', 7, 737]], why: 'Turn 50 and 5 into a ten, so you only need to build 73.' },
    { name: 'Overshoot', note: '5 steps', tag: 'All six', steps: [[9, '+', 7, 16], [7, '+', 5, 12], [50, '×', 16, 800], [75, '−', 12, 63], [800, '−', 63, 737]], why: 'Go past the target to a round 800, then take 63 away.' },
    { name: 'Two halves', note: '5 steps', tag: 'No 50 × big', steps: [[75, '×', 7, 525], [50, '−', 9, 41], [41, '×', 5, 205], [525, '+', 205, 730], [730, '+', 7, 737]], why: 'Two medium products that add up to 730, plus the last 7.' },
    { name: 'Sum then scale', note: '5 steps', tag: 'Sneaky', steps: [[9, '+', 7, 16], [16, '×', 7, 112], [75, '+', 50, 125], [125, '×', 5, 625], [625, '+', 112, 737]], why: '125 × 5 gives 625, leaving exactly 112 to find.' }
  ];
  var route = 0, step = null;
  function solve() {
    var r = ROUTES[route];
    var upto = step === null ? r.steps.length : step;
    var list = ROUTES.map(function (x, i) {
      var last = x.steps[x.steps.length - 1];
      return '<li><button class="route' + (i === route ? ' on' : '') + '" data-route="' + i + '" aria-pressed="' + (i === route) + '">' +
        '<span class="rn">' + (i + 1) + '</span><span class="rt"><b>' + x.name + '</b><small>' + x.note + ' · ' + x.tag + '</small></span>' +
        '<span class="rlast" dir="ltr">' + last[0] + ' ' + last[1] + ' ' + last[2] + '</span></button></li>';
    }).join('');
    var steps = r.steps.map(function (s, i) {
      return '<li class="slam' + (i >= upto ? ' hidden' : '') + (i === r.steps.length - 1 ? ' final' : '') + '" style="--d:' + i + '"><span class="n">' + (i + 1) + '</span>' + eq(s[0], s[1], s[2], s[3]) + '</li>';
    }).join('');
    return '<div class="screen solve-screen">' + bar('Solve', 'Every route to the target', 'solve') +
      '<main class="solve-grid">' +
      '<section class="input pop" style="--d:0"><div class="in-tiles" aria-label="Numbers entered">' +
        START.map(function (v) { return '<span class="tile mini"><span>' + v + '</span></span>'; }).join('') + '</div>' +
        '<div class="in-target"><span class="label">Target</span><b>737</b></div>' +
        '<button class="btn paper small edit" data-go="numbers">Edit</button></section>' +
      '<section class="difficulty pop" style="--d:1"><div><span class="label">Difficulty</span><b>Medium</b></div>' + pips(3, 5, 'stairs') +
        '<p>Exact, but it needs a two-part build.</p></section>' +
      '<section class="routes"><h2 class="label">5 distinct routes</h2><ol>' + list + '</ol></section>' +
      '<section class="walk"><div class="walk-head"><h2>' + r.name + '</h2><p>' + r.why + '</p></div><ol class="steps">' + steps + '</ol>' +
        '<div class="stepper"><button class="btn paper small" data-act="prev"' + (upto <= 1 ? ' disabled' : '') + '>' + icon('back') + '<span>Back</span></button>' +
        '<span>Step ' + upto + ' of ' + r.steps.length + '</span>' +
        '<button class="btn coral small" data-act="next"><span>' + (upto >= r.steps.length ? 'Play steps' : 'Next step') + '</span>' + icon('arrow') + '</button></div>' +
      '</section></main></div>';
  }

  /* ---------- ICON ---------- */
  function iconScreen() {
    var fake = [['Mail', 'a'], ['Maps', 'b'], ['Photos', 'c'], ['Notes', 'd'], ['Music', 'e'], ['Weather', 'f'], ['Bank', 'g']];
    var apps = fake.map(function (f) { return '<li><span class="fake ' + f[1] + '"></span><small>' + f[0] + '</small></li>'; });
    apps.splice(5, 0, '<li class="ours"><img src="icon.svg" alt="Countdown Solver icon"><small>Countdown</small></li>');
    return '<div class="screen icon-screen">' + bar('App icon', 'The knocked-off second', '') +
      '<main class="icon-grid">' +
      '<figure class="hero pop" style="--d:0"><img src="icon.svg" alt="App icon: a stack of blocks with the top one knocked flying"></figure>' +
      '<section class="sizes"><h2 class="label">Small sizes</h2><div>' +
        [128, 80, 48, 32].map(function (s) { return '<figure><img src="icon.svg" width="' + s + '" height="' + s + '" alt=""><figcaption>' + s + ' px</figcaption></figure>'; }).join('') +
        '</div><p>Three bars and one tilt. It still reads when the outlines disappear.</p></section>' +
      '<section class="phone" aria-label="On a home screen"><div class="ph-clock">9:41</div><ul>' + apps.join('') + '</ul><div class="dock" aria-hidden="true"><i></i><i></i><i></i><i></i></div></section>' +
      '</main></div>';
  }

  /* ---------- router ---------- */
  var RENDER = {
    home: home, numbers: function () { return numbers('en'); }, rtl: function () { return numbers('ar'); },
    reveal: reveal, letters: letters, daily: daily, host: host, solve: solve, icon: iconScreen
  };
  function render(animate) {
    var focus = document.activeElement && app.contains(document.activeElement) ? selectorFor(document.activeElement) : null;
    app.className = animate && !STILL ? 'enter' : '';
    app.innerHTML = RENDER[screen]();
    if (focus) { var f = app.querySelector(focus); if (f) f.focus({ preventScroll: true }); }
  }
  function selectorFor(el) {
    var a = ['data-tile', 'data-op', 'data-letter', 'data-route', 'data-act', 'data-go'];
    for (var i = 0; i < a.length; i++) if (el.hasAttribute(a[i])) return '[' + a[i] + '="' + el.getAttribute(a[i]) + '"]';
    return null;
  }
  function timeUp() {
    shake();
    var t = app.querySelector('.tower');
    burst(t, 24);
    var b = document.createElement('div');
    b.className = 'timeup'; b.innerHTML = '<span>Time!</span>';
    fx.appendChild(b);
    live.textContent = 'Time is up';
    var was = screen;
    setTimeout(function () { b.remove(); if (screen === was && was !== 'host') go('reveal'); }, 1300);
  }
  function go(name) {
    screen = name;
    stopClock();
    fx.innerHTML = '';
    var left = STILL ? 17 : 21;
    clock.left = left;
    if (name === 'numbers' || name === 'rtl') newNum(true);
    if (name === 'letters') { word = [2, 0, 4, 3, 1]; locked = ''; letterMsg = ''; }
    if (name === 'solve') { route = 0; step = null; }
    var u = new URLSearchParams(location.search);
    u.set('screen', name);
    try { history.replaceState(null, '', '?' + u.toString()); } catch (e) { /* file:// in some browsers */ }
    if (name === 'numbers' || name === 'rtl' || name === 'letters' || name === 'host') startClock(left, timeUp);
    render(true);
    scrollTo(0, 0);
    var sw = document.querySelector('.switcher select');
    if (sw) sw.value = name;
    if (name === 'reveal' && !STILL) {
      countUp(1300);
      setTimeout(function () { if (screen === 'reveal') { shake(); burst(app.querySelector('.steps .final'), 22); } }, 1750);
    }
    if (name === 'daily' && !STILL) countUp(200);
  }
  function countUp(delay) {
    app.querySelectorAll('[data-count]').forEach(function (el) {
      var end = +el.dataset.count, i = 0;
      if (REDUCED) { el.textContent = end; return; }
      setTimeout(function tick() {
        i++; el.textContent = i;
        if (i < end) setTimeout(tick, Math.max(28, 600 / end));
        else if (el.closest('.score')) burst(el, 12);
      }, delay);
    });
  }

  document.addEventListener('click', function (e) {
    var el = e.target.closest('button, [data-act]');
    if (!el || el.disabled) return;
    var d = el.dataset;
    if (d.go) return go(d.go);
    if (d.tile !== undefined) {
      var i = +d.tile;
      num.msg = ''; num.fresh = -1;
      if (num.sel === i) { num.sel = null; num.op = null; }
      else if (num.sel === null || !num.op) num.sel = i;
      else {
        var err = combine(num.sel, num.op, i);
        if (err) { num.msg = err; num.sel = null; num.op = null; shake(); }
      }
      render();
      if (num.fresh >= 0) {
        var made = app.querySelector('[data-tile="' + num.fresh + '"]');
        burst(made, num.tiles[num.fresh].v === TARGET ? 28 : 8);
        if (num.tiles[num.fresh].v === TARGET) shake();
      }
      return;
    }
    if (d.op) {
      if (num.sel === null) return;
      num.op = d.op; num.msg = ''; num.fresh = -1; return render();
    }
    if (d.letter !== undefined) {
      var l = +d.letter, at = word.indexOf(l);
      letterMsg = '';
      if (at >= 0) word.splice(at, 1); else word.push(l);
      return render();
    }
    if (d.route !== undefined) { route = +d.route; step = null; render(true); return; }
    switch (d.act) {
      case 'theme':
        var t = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
        document.documentElement.dataset.theme = t;
        var u = new URLSearchParams(location.search); u.set('theme', t);
        try { history.replaceState(null, '', '?' + u.toString()); } catch (x) {}
        render(); break;
      case 'undo':
        num.msg = ''; num.fresh = -1;
        if (num.sel !== null) { num.sel = null; num.op = null; }
        else { var prev = num.undo.pop(); if (prev) { num.tiles = prev.tiles; num.steps = prev.steps; } }
        render(); break;
      case 'reset': newNum(false); render(); break;
      case 'submit': burst(el, 20); shake(); stopClock(); setTimeout(function () { go('reveal'); }, STILL || REDUCED ? 0 : 450); break;
      case 'lundo': word.pop(); render(); break;
      case 'lclear': word = []; render(); break;
      case 'bank':
        var w = word.map(function (i) { return LETTERS[i]; }).join('');
        if (WORDS.indexOf(w) < 0) { letterMsg = w + ' is not in the word list'; render(); shake(); break; }
        burst(el, 20); letterMsg = '';
        if (w.length > locked.length) locked = w;
        word = []; render(); break;
      case 'replay': go('reveal'); break;
      case 'restart': clock.left = 30; startClock(30, timeUp); render(); break;
      case 'prev': step = (step === null ? ROUTES[route].steps.length : step) - 1; render(); break;
      case 'next':
        step = step === null || step >= ROUTES[route].steps.length ? 1 : step + 1; render(); break;
      case 'share': case 'copy':
        burst(el, 20);
        el.innerHTML = '<span>' + (d.act === 'copy' ? 'Copied' : 'Ready to send') + '</span>';
        live.textContent = 'Share card ready'; break;
    }
  });

  /* reviewer-only screen switcher, not part of the design */
  if (!STILL) {
    var sw = document.createElement('label');
    sw.className = 'switcher';
    sw.innerHTML = '<span>mock</span><select aria-label="Mock screen">' + SCREENS.map(function (s) { return '<option>' + s + '</option>'; }).join('') + '</select>';
    document.body.appendChild(sw);
    sw.querySelector('select').addEventListener('change', function () { go(this.value); });
  }

  go(screen);
})();
