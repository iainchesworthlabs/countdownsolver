/* Countdown Solver: "Editorial" mock. Classic script, no network, no modules. */
(function () {
  'use strict';

  var params = new URLSearchParams(location.search);
  var STILL = params.get('still') === '1';
  var REDUCED = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  var SCREENS = ['home', 'numbers', 'reveal', 'letters', 'daily', 'host', 'solve', 'rtl', 'icon'];
  var screen = SCREENS.indexOf(params.get('screen')) >= 0 ? params.get('screen') : 'home';
  var app = document.getElementById('app');
  var timers = [];

  /* ---------- strings (only the RTL screen is translated in this mock) ---------- */
  var EN = {
    front: 'Front page', numbers: 'Numbers', round: 'Round 1 of 3', target: 'The target', make: 'Make',
    left: ' seconds left', one: ' second left', hide: 'Hide count', show: 'Show count',
    tiles: 'Your six numbers', working: 'Your working', pick: 'Pick a number to start.',
    thenop: 'now a sign', thennum: 'now a number', undo: 'Undo', submit: 'Hand it in',
    closest: 'Closest so far', short: ' short', over: ' over', exact: 'Spot on',
    night: 'Night', day: 'Day', time: 'Time.',
    badDiv: 'That does not divide evenly.', badSub: 'The result must stay above zero.',
    play: 'Play', daily: 'Daily', host: 'Host', solve: 'Solve'
  };
  var AR = {
    front: 'الرئيسية', numbers: 'الأرقام', round: 'الجولة 1 من 3', target: 'الهدف', make: 'كوِّن',
    left: ' ثانية متبقية', one: ' ثانية متبقية', hide: 'أخفِ العدّ', show: 'أظهر العدّ',
    tiles: 'أرقامك الستة', working: 'حساباتك', pick: 'اختر رقمًا لتبدأ.',
    thenop: 'اختر عملية', thennum: 'اختر رقمًا', undo: 'تراجع', submit: 'أرسل الإجابة',
    closest: 'أقرب نتيجة حتى الآن', short: ' أقل من الهدف', over: ' فوق الهدف', exact: 'إصابة تامة',
    night: 'ليلي', day: 'نهاري', time: 'انتهى الوقت.',
    badDiv: 'القسمة ليست صحيحة.', badSub: 'يجب أن يبقى الناتج أكبر من صفر.',
    play: 'العب', daily: 'اليومي', host: 'استضف', solve: 'حُلّ'
  };
  var T = EN;

  /* ---------- small helpers ---------- */
  function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;'); }
  function $(sel, root) { return (root || document).querySelector(sel); }
  function $$(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }
  function say(msg) { document.getElementById('live').textContent = msg; }
  function ltr(s) { return '<bdi dir="ltr">' + s + '</bdi>'; }
  function isDark() {
    var t = document.documentElement.dataset.theme;
    if (t) return t === 'dark';
    return window.matchMedia('(prefers-color-scheme: dark)').matches;
  }

  /* The editor's pencil: every red mark in the app comes from these three strokes. */
  function underline(cls, delay) {
    return '<svg class="pencil under ' + (cls || '') + '" style="--d:' + (delay || 0) + 'ms" viewBox="0 0 200 14" preserveAspectRatio="none" aria-hidden="true">' +
      '<path d="M3 8.5C38 5.2 92 7.8 131 6.1S181 3.6 197 5.2"/><path class="second" d="M24 11.6C70 9.4 120 11 172 8.8"/></svg>';
  }
  function ring(cls, delay) {
    return '<svg class="pencil ring ' + (cls || '') + '" style="--d:' + (delay || 0) + 'ms" viewBox="0 0 200 80" preserveAspectRatio="none" aria-hidden="true">' +
      '<path d="M128 7C70-1 8 12 6 39s52 37 104 35 87-17 84-39S150 5 82 12"/></svg>';
  }
  function tick(cls) {
    return '<svg class="pencil tick ' + (cls || '') + '" viewBox="0 0 32 28" aria-hidden="true"><path d="M3 16.5c3.6 2.4 6 5.4 8 8.5C15.500 15.500 21 8 30 2.5"/></svg>';
  }

  /* A static run of tally strokes (streaks, scores). n filled out of total. */
  function strokes(n, total, label) {
    var out = '', g = 0;
    while (g * 5 < total) {
      var count = Math.min(5, total - g * 5), w = count * 9 + 4;
      out += '<svg viewBox="0 0 ' + w + ' 32" width="' + w + '" height="32" aria-hidden="true">';
      for (var i = 0; i < count; i++) {
        var x = 6 + i * 9, tilt = [0.9, -0.5, 0.4, -0.8, 0.6][(i + g) % 5], on = g * 5 + i < n;
        out += '<path class="' + (on ? 'on' : 'off') + '" d="M' + (x + tilt) + ' 4L' + (x - tilt) + ' 28"/>';
      }
      if (count === 5 && n >= g * 5 + 5) out += '<path class="gate" d="M1 24C15 19 31 13 48 6"/>';
      out += '</svg>';
      g++;
    }
    return '<span class="strokes" role="img" aria-label="' + (label || (n + ' of ' + total)) + '">' + out + '</span>';
  }

  /* The clock as a still illustration. */
  function tallyArt(elapsed) {
    var out = '<span class="art-row">';
    for (var g = 0; g < 6; g++) {
      out += '<svg viewBox="-3 0 58 44" aria-hidden="true">';
      for (var i = 0; i < 5; i++) {
        var x = 8 + i * 9, tilt = [1.1, -0.7, 0.5, -1, 0.8][(i + g * 2) % 5];
        out += '<path class="' + (g * 5 + i < elapsed ? 'off' : 'on') + '" d="M' + (x + tilt) + ' 6L' + (x - tilt) + ' 38"/>';
      }
      if (elapsed >= (g + 1) * 5) out += '<path class="gate" d="M1.5 34C16 28 33 18 50.5 10"/>';
      out += '</svg>';
    }
    return out + '</span>';
  }

  /* ---------- the timer: thirty strokes of ink, struck out one a second ---------- */
  function tallyHTML(extra) {
    var out = '<div class="tally ' + (extra || '') + '"><div class="tally-row" aria-hidden="true">';
    for (var g = 0; g < 6; g++) {
      out += '<svg class="gate-svg" viewBox="-4 0 60 44" preserveAspectRatio="xMidYMid meet">';
      for (var i = 0; i < 5; i++) {
        var x = 8 + i * 9, tilt = [1.1, -0.7, 0.5, -1, 0.8][(i + g * 2) % 5];
        out += '<path class="up" data-s="' + (g * 5 + i) + '" d="M' + (x + tilt) + ' 6L' + (x - tilt) + ' 38"/>';
        out += '<path class="nick" data-n="' + (g * 5 + i) + '" pathLength="1" d="M' + (x - 3.6) + ' ' + (26 + tilt) + 'L' + (x + 3.6) + ' ' + (18 - tilt) + '"/>';
      }
      out += '<path class="bar" data-g="' + g + '" pathLength="1" d="M1.5 ' + (33 + (g % 3)) + 'C16 28 33 18 50.500 ' + (9 + (g % 2) * 2) + '"/></svg>';
    }
    out += '</div><div class="tally-foot"><span class="tally-count" role="timer"></span>' +
      '<button class="textbtn quiet" type="button" data-quiet>' + T.hide + '</button></div></div>';
    return out;
  }

  function runTimer(root, opts) {
    var el = $('.tally', root);
    if (!el) return;
    var ups = $$('.up', el), nicks = $$('.nick', el), bars = $$('.bar', el), count = $('.tally-count', el);
    var elapsed = 13.45, start = null, raf = 0, lastSec = -1;
    function paint(e) {
      var done = Math.floor(e);
      ups.forEach(function (u, i) { u.classList.toggle('spent', i < done); });
      nicks.forEach(function (n, i) {
        var g = Math.floor(i / 5), gateDone = done >= (g + 1) * 5;
        var p = gateDone ? 0 : i < done ? 1 : (i === done && !REDUCED) ? e - done : 0;
        n.style.strokeDashoffset = 1 - p;
        n.style.opacity = p > 0.02 ? 1 : 0;
      });
      bars.forEach(function (b, g) { b.classList.toggle('drawn', done >= (g + 1) * 5); });
      var left = Math.max(0, Math.ceil(30 - e));
      if (left !== lastSec) {
        lastSec = left;
        count.innerHTML = left === 0 ? T.time : '<b>' + left + '</b>' + (left === 1 ? T.one : T.left);
        el.classList.toggle('last', left <= 5);
        el.setAttribute('aria-label', left + T.left);
        if (left === 10 || left === 5) say(left + T.left);
      }
    }
    paint(elapsed);
    if (STILL) return;
    function frame(now) {
      if (start === null) start = now - elapsed * 1000;
      var e = (now - start) / 1000;
      if (e >= 30) {
        paint(30);
        if (opts && opts.onEnd) timers.push(setTimeout(opts.onEnd, 1600));
        else if (opts && opts.loop) { start = null; elapsed = 0; raf = requestAnimationFrame(frame); }
        return;
      }
      paint(REDUCED ? Math.floor(e) : e);
      raf = requestAnimationFrame(frame);
    }
    raf = requestAnimationFrame(frame);
    timers.push({ cancel: function () { cancelAnimationFrame(raf); } });
  }

  /* ---------- chrome ---------- */
  function themeButton() {
    return '<button class="themebtn" type="button" data-theme-toggle aria-label="Switch between the day and night edition">' +
      '<svg viewBox="0 0 20 20" width="18" height="18" aria-hidden="true"><circle cx="10" cy="10" r="7.5" fill="none" stroke="currentColor" stroke-width="1.5"/><path d="M10 2.500a7.500 7.500 0 0 1 0 15z" fill="currentColor"/></svg>' +
      '<span class="themeword">' + (isDark() ? T.day : T.night) + '</span></button>';
  }
  function header(section, folio) {
    var nav = [['home', T.front], ['numbers', T.play], ['daily', T.daily], ['host', T.host], ['solve', T.solve]];
    var active = { numbers: 'numbers', letters: 'numbers', reveal: 'numbers', rtl: 'numbers' }[screen] || screen;
    return '<header class="bar-top">' +
      '<a class="back" href="#" data-go="' + (screen === 'rtl' ? 'rtl' : 'home') + '"><svg class="chev" viewBox="0 0 10 16" width="9" height="15" aria-hidden="true"><path d="M8 1.500L2 8l6 6.500" fill="none" stroke="currentColor" stroke-width="1.8"/></svg><span>' + T.front + '</span></a>' +
      '<a class="mini-mast" href="#" data-go="home" lang="en" dir="ltr">Countdown <i>Solver</i></a>' +
      '<div class="section"><strong>' + section + '</strong><span>' + folio + '</span></div>' +
      '<nav class="desk-nav" aria-label="Sections">' + nav.map(function (n) {
        return '<a href="#" data-go="' + (screen === 'rtl' ? 'rtl' : n[0]) + '"' + (n[0] === active ? ' aria-current="page"' : '') + '>' + n[1] + '</a>';
      }).join('') + '</nav>' +
      themeButton() + '</header>';
  }

  /* ---------- home ---------- */
  function home() {
    return '<main class="page home">' +
      '<header class="mast">' +
        '<div class="mast-top"><span class="date">Friday 11 December 2026</span>' + themeButton() + '</div>' +
        '<div class="ear ear-l"><span class="label">Your streak</span>' + strokes(12, 12, '12 days') + '<span class="ear-note">12 days running</span></div>' +
        '<h1><span class="w1">Countdown</span><span class="w2"><span>Solver</span></span></h1>' +
        '<div class="ear ear-r"><span class="label">Today’s puzzle</span><span class="ear-big">No. 212</span><span class="ear-note">Three rounds, one try</span></div>' +
        '<div class="dateline"><span>Daily No. 212</span><span class="dl-mid">Numbers · Letters · Conundrum</span><span>Free to play</span></div>' +
      '</header>' +
      '<div class="front">' +
        '<section class="lead">' +
          '<div class="lead-copy"><p class="label">Play</p>' +
          '<h2>Thirty seconds.<br>Then we mark<br class="wide-br"> your work.</h2>' +
          '<p class="standfirst">Race the clock, then the solver shows you the line you missed.</p>' +
          '<div class="clock-art"><span class="label">The clock: one stroke a second</span>' + tallyArt(10) + '</div></div>' +
          '<div class="specimen" aria-hidden="true"><div class="spec-target">737' + ring('', 500) + '</div>' +
            '<div class="spec-row"><span>50</span><span>7</span><span>75</span><span>9</span><span>5</span><span>7</span></div></div>' +
          '<button class="primary big" type="button" data-go="numbers" data-ink><span>Play a round</span><svg class="arrow" viewBox="0 0 48 16" width="48" height="16" aria-hidden="true"><path d="M0 8h45M38 1.500L45.500 8 38 14.500" fill="none" stroke="currentColor" stroke-width="1.6"/></svg></button>' +
          '<div class="kinds" role="group" aria-label="Choose a kind of round">' +
            '<button type="button" data-go="numbers" data-ink><b>74</b><span>Numbers</span></button>' +
            '<button type="button" data-go="letters" data-ink><b>Aa</b><span>Letters</span></button>' +
            '<button type="button" data-go="letters" data-ink><b><i>?</i></b><span>Conundrum</span></button>' +
          '</div>' +
        '</section>' +
        '<button class="story daily-story" type="button" data-go="daily" data-ink>' +
          '<span class="bignum">212</span>' +
          '<span class="story-copy"><span class="label">Daily</span><span class="head">The same puzzle for everyone</span>' +
          '<span class="deck">Three rounds. One try. A card to share.</span>' +
          '<span class="contents"><span><i>I</i><b>Numbers</b><em>six tiles, one target</em></span><span><i>II</i><b>Letters</b><em>nine letters</em></span><span><i>III</i><b>Conundrum</b><em>one anagram</em></span></span>' +
          '<span class="streakline">' + strokes(12, 12, '12 days') + '<span>12-day streak</span></span></span></button>' +
        '<div class="pair">' +
          '<button class="story host-story" type="button" data-go="host" data-ink><span class="label">Host</span><span class="head">Run a games night</span><span class="deck">2 to 8 players. We deal, time and score.</span>' +
            '<span class="mini-table" aria-hidden="true"><span><i>Priya</i><i>41</i></span><span><i>Sam</i><i>38</i></span><span><i>Mateo</i><i>33</i></span><span><i>Jo</i><i>27</i></span><span><i>Aisha</i><i>24</i></span></span></button>' +
          '<button class="story solve-story" type="button" data-go="solve" data-ink><span class="label">Solve</span><span class="head">Every answer, worked</span><span class="deck">Any puzzle: all solutions, difficulty, steps.</span>' +
            '<span class="mini-sum" aria-hidden="true"><span>75 × 9 = 675</span><span>50 + 7 = 57</span><span>57 + 5 = 62</span><span class="last">675 + 62 = <b>737' + underline('', 700) + '</b></span></span></button>' +
        '</div>' +
      '</div></main>';
  }

  /* ---------- numbers ---------- */
  var num;
  function freshNumbers() {
    num = {
      slots: [50, 7, 75, 9, 5, 7].map(function (v) { return { v: v, used: false, made: false }; }),
      lines: [], history: [], sel: null, op: null, note: ''
    };
    // Mid-round: one step done, the next half made.
    pickTile(2); pickOp('×'); pickTile(3); pickTile(3); pickOp('+');
  }
  function snapshot() { return JSON.stringify({ slots: num.slots, lines: num.lines, sel: num.sel, op: num.op }); }
  function pickTile(i) {
    var s = num.slots[i];
    if (s.used) return;
    num.note = '';
    if (num.sel === null || (num.op === null && num.sel !== i)) { num.history.push(snapshot()); num.sel = i; return; }
    if (num.sel === i) { num.history.push(snapshot()); num.sel = null; num.op = null; return; }
    var a = num.slots[num.sel].v, b = s.v, r;
    if (num.op === '+') r = a + b;
    if (num.op === '×') r = a * b;
    if (num.op === '−') { r = a - b; if (r <= 0) { num.note = T.badSub; return; } }
    if (num.op === '÷') { if (a % b !== 0) { num.note = T.badDiv; return; } r = a / b; }
    num.history.push(snapshot());
    num.lines.push({ a: a, op: num.op, b: b, r: r });
    num.slots[num.sel].used = true;
    num.slots[i] = { v: r, used: false, made: true };
    num.sel = null; num.op = null; num.fresh = i;
  }
  function pickOp(o) {
    if (num.sel === null) { num.note = T.pick; return; }
    num.history.push(snapshot()); num.op = o; num.note = '';
  }
  function undo() {
    var h = num.history.pop();
    if (!h) return;
    var s = JSON.parse(h);
    num.slots = s.slots; num.lines = s.lines; num.sel = s.sel; num.op = s.op; num.note = ''; num.fresh = null;
  }
  function numbers() {
    return header(T.numbers, T.round) +
      '<main class="page play numbers">' +
        '<section class="col-target">' +
          '<div class="target"><span class="label">' + T.make + '</span><span class="target-n">' + ltr('737') + '</span></div>' +
          tallyHTML() +
        '</section>' +
        '<section class="col-tiles">' +
          '<h2 class="label colhead">' + T.tiles + '</h2>' +
          '<div class="tiles six" dir="ltr"></div>' +
          '<div class="ops" dir="ltr" role="group" aria-label="Operators">' +
            [['+', 'Add'], ['−', 'Subtract'], ['×', 'Multiply'], ['÷', 'Divide']].map(function (o) {
              return '<button type="button" class="op" data-op="' + o[0] + '" aria-label="' + o[1] + '" data-ink>' + o[0] + '</button>';
            }).join('') +
          '</div>' +
        '</section>' +
        '<section class="col-working">' +
          '<h2 class="label colhead">' + T.working + '</h2>' +
          '<ol class="sums"></ol>' +
          '<p class="status"></p>' +
          '<div class="actions">' +
            '<button type="button" class="secondary" data-undo data-ink><svg viewBox="0 0 20 16" width="20" height="16" aria-hidden="true" class="flip"><path d="M7 1L2 5.500 7 10M2.500 5.500H13a5 5 0 0 1 0 10H9" fill="none" stroke="currentColor" stroke-width="1.700"/></svg><span>' + T.undo + '</span></button>' +
            '<button type="button" class="primary" data-go="reveal" data-ink><span>' + T.submit + '</span></button>' +
          '</div>' +
        '</section>' +
      '</main>';
  }
  function paintNumbers() {
    var tiles = $('.tiles', app);
    tiles.innerHTML = num.slots.map(function (s, i) {
      var cls = 'tile' + (s.used ? ' used' : '') + (s.made ? ' made' : '') + (num.sel === i ? ' sel' : '') + (num.fresh === i && !STILL ? ' fresh' : '') + (String(s.v).length > 3 ? ' long' : '');
      return '<button type="button" class="' + cls + '" data-tile="' + i + '"' + (s.used ? ' disabled' : '') +
        ' aria-pressed="' + (num.sel === i) + '" data-ink><span>' + s.v + '</span>' + (s.made && !s.used ? '<small>new</small>' : '') + '</button>';
    }).join('');
    $$('.op', app).forEach(function (b) { b.setAttribute('aria-pressed', b.dataset.op === num.op); b.classList.toggle('sel', b.dataset.op === num.op); });
    var items = num.lines.map(function (l, k) {
      var last = k === num.lines.length - 1;
      return '<li><span class="sum" dir="ltr">' + l.a + ' ' + l.op + ' ' + l.b + ' = <b>' + l.r + (last ? underline('', 100) : '') + '</b></span></li>';
    });
    if (num.sel !== null) {
      items.push('<li class="pending"><span class="sum" dir="ltr">' + num.slots[num.sel].v + (num.op ? ' ' + num.op : '') + ' <span class="blank"></span></span><span class="hint">' + (num.op ? T.thennum : T.thenop) + '</span></li>');
    } else if (!num.lines.length) {
      items.push('<li class="pending"><span class="hint">' + T.pick + '</span></li>');
    }
    while (items.length < 5) items.push('<li class="rule" aria-hidden="true"></li>');
    $('.sums', app).innerHTML = items.join('');
    var made = num.lines.length ? num.lines[num.lines.length - 1].r : null, status = '';
    if (num.note) status = '<span class="warn">' + num.note + '</span>';
    else if (made !== null) {
      var d = 737 - made;
      status = '<span>' + T.closest + '</span> <strong>' + ltr(made) + '</strong> <em>' + (d === 0 ? T.exact : ltr(Math.abs(d)) + (d > 0 ? T.short : T.over)) + '</em>';
    }
    $('.status', app).innerHTML = status;
    $('[data-undo]', app).disabled = !num.history.length;
  }

  /* ---------- reveal ---------- */
  function reveal() {
    var steps = [
      ['75 × 9', '675', 'Start big. 62 to find.'],
      ['50 + 7', '57', 'Now build the 62…'],
      ['5 + 57', '62', '…there it is.'],
      ['675 + 62', '737', 'Exactly.']
    ];
    return header('The verdict', 'Numbers, round 1') +
      '<main class="page reveal">' +
        '<section class="verdict">' +
          '<h1 class="headline anim" style="--d:0ms">So close.<br><em>Five away.</em></h1>' +
          '<figure class="howclose anim" style="--d:100ms" aria-label="A scale: you reached 732, the target was 737">' +
            '<figcaption class="label">How close</figcaption>' +
            '<div class="scale" dir="ltr">' + [727, 728, 729, 730, 731, 732, 733, 734, 735, 736, 737, 738].map(function (v) {
              return '<span class="' + (v === 732 ? 'you' : v === 737 ? 'goal' : '') + '"><i></i>' + (v === 732 ? '<b>you</b>' : v === 737 ? '<b>737</b>' : '') + '</span>';
            }).join('') + '</div></figure>' +
          '<div class="scoreline anim" style="--d:150ms">' +
            '<div class="yours"><span class="label">You made</span><span class="n">732</span></div>' +
            '<div class="miss" aria-label="5 short of 737"><span>5 short</span>' + ring('', 700) + '</div>' +
            '<div class="pts"><span class="label">Points</span><span class="n">7<small>/10</small></span></div>' +
          '</div>' +
          '<ol class="yoursums anim" style="--d:250ms" dir="ltr"><li>75 × 9 = 675</li><li>675 + 50 = 725</li><li>725 + 7 = 732</li></ol>' +
        '</section>' +
        '<section class="best">' +
          '<div class="besthead"><h2 class="label">The best answer</h2><button type="button" class="textbtn" data-replay>Replay</button></div>' +
          '<ol class="worked">' + steps.map(function (s, i) {
            var d = 450 + i * 650;
            return '<li class="anim' + (i === 3 ? ' final' : '') + '" style="--d:' + d + 'ms"><span class="stepno">' + (i + 1) + '</span>' +
              '<span class="sum" dir="ltr">' + s[0] + ' = <b>' + s[1] + (i === 3 ? underline('double', d + 300) : '') + '</b></span>' +
              '<span class="margin">' + s[2] + '</span></li>';
          }).join('') + '</ol>' +
        '</section>' +
        '<aside class="tip anim" style="--d:3100ms"><h2 class="label">The editor’s note</h2>' +
          '<p>737 is <span class="nowrap">675 + <span class="marked">62' + underline('', 3500) + '</span>.</span> After <span class="nowrap">75 × 9</span>, don’t add what’s big. <em>Build</em> the 62 from 50, 7 and 5.</p>' +
          '<div class="pull" aria-hidden="true"><span class="pull-q" dir="ltr">737 − 675</span><span class="pull-n">62' + ring('', 3700) + '</span><span class="pull-c">the number to hunt for</span></div></aside>' +
        '<div class="actions anim" style="--d:3250ms">' +
          '<button type="button" class="secondary" data-go="solve" data-ink><span>Solutions</span></button>' +
          '<button type="button" class="primary" data-go="letters" data-ink><span>Next: letters</span></button>' +
        '</div>' +
      '</main>';
  }

  /* ---------- letters ---------- */
  var LETTERS = ['A', 'O', 'C', 'G', 'R', 'D', 'S', 'I', 'Y'];
  var WORDS = ['SARCOID', 'CARGOS', 'CARDIO', 'RADIOS', 'ARGOSY', 'CIGARS', 'CARGO', 'DAIRY', 'CARD', 'DOG', 'RAID', 'COG', 'ROAD', 'DIG', 'RAG', 'SAD', 'AIR'];
  var word;
  function letters() {
    return header('Letters', 'Round 2 of 3') +
      '<main class="page play letters">' +
        '<section class="col-clock">' + tallyHTML() + '</section>' +
        '<section class="col-word">' +
          '<h2 class="label colhead">Your word</h2>' +
          '<div class="compose" aria-live="polite"></div>' +
          '<p class="verdictline"></p>' +
        '</section>' +
        '<section class="col-tiles">' +
          '<div class="tiles nine"></div>' +
          '<div class="actions three">' +
            '<button type="button" class="secondary" data-clear data-ink><span>Clear</span></button>' +
            '<button type="button" class="secondary" data-back data-ink><span>Undo</span></button>' +
            '<button type="button" class="primary" data-enter data-ink><span>Hand it in</span></button>' +
          '</div>' +
        '</section>' +
        '<aside class="col-notes"><h2 class="label colhead">Rough notes</h2>' +
          '<ul class="notes"><li><span>CARD</span><span>4</span></li><li><span>RAID</span><span>4</span></li><li><span>DOG</span><span>3</span></li></ul>' +
          '<p class="aside-copy">One point a letter. Nine letters scores double.</p></aside>' +
      '</main>';
  }
  function paintLetters(handed) {
    $('.tiles', app).innerHTML = LETTERS.map(function (l, i) {
      var at = word.indexOf(i);
      return '<button type="button" class="tile' + (at >= 0 ? ' used' : '') + '" data-letter="' + i + '"' + (at >= 0 ? ' disabled' : '') +
        ' aria-label="' + l + '" data-ink><span>' + l + '</span>' + (at >= 0 ? '<small>' + (at + 1) + '</small>' : '') + '</button>';
    }).join('');
    var w = word.map(function (i) { return LETTERS[i]; }).join('');
    var cells = '';
    for (var k = 0; k < 9; k++) cells += '<span class="' + (w[k] ? 'set' : '') + '">' + (w[k] || '') + '</span>';
    $('.compose', app).innerHTML = cells;
    var v = $('.verdictline', app);
    if (!w) v.innerHTML = 'Tap letters to set a word.';
    else if (handed && WORDS.indexOf(w) >= 0) v.innerHTML = tick() + '<span><b>' + w.length + ' points.</b> The longest was <b>SARCOID</b>, 7.</span>';
    else if (WORDS.indexOf(w) >= 0) v.innerHTML = tick() + '<span><b>' + w.length + ' letters.</b> It’s in the dictionary.</span>';
    else v.innerHTML = '<span><b>' + w.length + (w.length === 1 ? ' letter.' : ' letters.') + '</b> Not a word yet.</span>';
    $('[data-back]', app).disabled = !word.length;
    $('[data-clear]', app).disabled = !word.length;
  }

  /* ---------- daily ---------- */
  function scoreRow(name, n, total, remark) {
    return '<li><span class="rname">' + name + '<small>' + remark + '</small></span>' + strokes(n, total) +
      '<span class="rscore"><b>' + n + '</b>/' + total + '</span></li>';
  }
  function clipping() {
    function marks(n, total) {
      var s = '';
      for (var i = 0; i < total; i++) s += '<i class="' + (i < n ? 'on' : '') + '"></i>';
      return '<span class="cmarks" style="--n:' + total + '">' + s + '</span>';
    }
    return '<figure class="clip-wrap" aria-label="Share card: Daily 212, 23 out of 29, 12 day streak. No answers shown.">' +
      '<div class="clipping">' +
        '<div class="c-mast"><span lang="en">Countdown <i>Solver</i></span><span>No. 212</span></div>' +
        '<div class="c-body">' +
          '<div class="c-total"><span class="n">23' + ring('', 600) + '</span><span class="of">out of 29</span></div>' +
          '<div class="c-rows">' +
            '<div><span>Numbers</span>' + marks(7, 10) + '</div>' +
            '<div><span>Letters</span>' + marks(6, 9) + '</div>' +
            '<div><span>Conundrum</span>' + marks(10, 10) + '</div>' +
          '</div>' +
        '</div>' +
        '<div class="c-foot"><span>11 December 2026</span><span>12 days running</span></div>' +
      '</div></figure>';
  }
  function daily() {
    var week = [['S', 1], ['S', 1], ['M', 1], ['T', 1], ['W', 1], ['T', 1], ['F', 2]];
    return header('Daily No. 212', 'Fri 11 December') +
      '<main class="page daily">' +
        '<section class="d-total">' +
          '<h1><span class="label">Today you scored</span><span class="total">23<small>/29</small></span></h1>' +
          '<div class="d-line"><p class="d-head">A sharp morning.</p><p>Full marks on the conundrum, and five off on the numbers.</p></div>' +
          '<div class="streak"><span class="streak-n">12</span><span class="streak-w">days<br>running</span>' + strokes(12, 12, '12 day streak') + '</div>' +
          '<ol class="week" aria-label="This week, all played">' + week.map(function (d) { return '<li class="' + (d[1] === 2 ? 'today' : '') + '"><span>' + d[0] + '</span>' + tick() + '</li>'; }).join('') + '</ol>' +
        '</section>' +
        '<section class="d-rounds"><h2 class="label colhead">Round by round</h2><ul class="rounds">' +
          scoreRow('Numbers', 7, 10, 'Five from the target') +
          scoreRow('Letters', 6, 9, 'A six-letter word') +
          scoreRow('Conundrum', 10, 10, 'Solved in time') +
        '</ul></section>' +
        '<section class="d-share"><h2 class="label colhead">Your clipping <span>no spoilers</span></h2>' + clipping() +
          '<div class="actions">' +
            '<button type="button" class="secondary" data-go="reveal" data-ink><span>Answers</span></button>' +
            '<button type="button" class="primary" data-share data-ink><span>Share clipping</span></button>' +
          '</div></section>' +
      '</main>';
  }

  /* ---------- host ---------- */
  function host() {
    var players = [['Priya', 41, true], ['Sam', 38, true], ['Mateo', 33, false], ['Jo', 27, true], ['Aisha', 24, false]];
    return '<main class="page host">' +
      '<header class="h-mast"><a href="#" data-go="home" class="h-name" lang="en">Countdown <i>Solver</i></a><span class="h-round">Round <b>4</b> of 8 · Numbers</span><span class="h-code">Pass it round to answer</span>' + themeButton() + '</header>' +
      '<section class="h-stage">' +
        '<div class="h-target"><span class="label">Make</span><span class="n">737</span></div>' +
        '<div class="h-tiles">' + [50, 7, 75, 9, 5, 7].map(function (v) { return '<span>' + v + '</span>'; }).join('') + '</div>' +
        tallyHTML('huge') +
      '</section>' +
      '<section class="h-board"><div class="h-boardhead"><h2>Standings</h2><span><b>3</b> of 5 have answered</span></div>' +
        '<ol>' + players.map(function (p, i) {
          return '<li class="' + (p[2] ? 'in' : 'wait') + '"><span class="rank">' + (i + 1) + '</span><span class="pname">' + p[0] +
            '</span><span class="pstate">' + (p[2] ? tick() + '<span>In</span>' : '<span class="dots" aria-hidden="true"><i></i><i></i><i></i></span><span>Thinking</span>') +
            '</span><span class="pscore">' + p[1] + '</span></li>';
        }).join('') + '</ol>' +
        '<div class="actions"><button type="button" class="secondary" data-pause data-ink><span>Pause</span></button><button type="button" class="primary" data-go="reveal" data-ink><span>Reveal answers</span></button></div>' +
      '</section></main>';
  }

  /* ---------- solve ---------- */
  // All verified by script: 40 ways of writing it, falling into five approaches.
  var ROUTES = [
    { name: 'The short way', expr: '75 × 9 + (50 + 7 + 5)', n: 15, steps: [['75 × 9', 675, 'Nearly there in one move'], ['50 + 7', 57, ''], ['57 + 5', 62, 'The missing 62'], ['675 + 62', 737, 'Four steps']] },
    { name: 'Sixteen fifties', expr: '50 × (9 + 7) − (75 − 7 − 5)', n: 15, steps: [['9 + 7', 16, ''], ['50 × 16', 800, 'Overshoot on purpose'], ['75 − 7', 68, ''], ['68 − 5', 63, 'The excess'], ['800 − 63', 737, 'Trim it off']] },
    { name: 'Seventy-three tens', expr: '(75 + 7 − 9) × (50 ÷ 5) + 7', n: 6, steps: [['75 + 7', 82, ''], ['82 − 9', 73, ''], ['50 ÷ 5', 10, 'Make a ten'], ['73 × 10', 730, 'Seven short'], ['730 + 7', 737, 'And a seven spare']] },
    { name: 'Through 525', expr: '75 × 7 + 7 + (50 − 9) × 5', n: 3, steps: [['75 × 7', 525, ''], ['525 + 7', 532, '205 to find'], ['50 − 9', 41, ''], ['41 × 5', 205, ''], ['532 + 205', 737, '']] },
    { name: 'The long way round', expr: '(75 + 50) × 5 + (9 + 7) × 7', n: 1, steps: [['75 + 50', 125, ''], ['125 × 5', 625, '112 to find'], ['9 + 7', 16, ''], ['16 × 7', 112, ''], ['625 + 112', 737, 'The only way to write it']] }
  ];
  var route = 0;
  function workingHTML(r) {
    return '<ol class="worked small">' + r.steps.map(function (s, i) {
      var last = i === r.steps.length - 1;
      return '<li class="anim' + (last ? ' final' : '') + '" style="--d:' + (i * 140) + 'ms"><span class="stepno">' + (i + 1) + '</span><span class="sum" dir="ltr">' + s[0] + ' = <b>' + s[1] + (last ? underline('', r.steps.length * 140) : '') + '</b></span><span class="margin">' + s[2] + '</span></li>';
    }).join('') + '</ol>';
  }
  function solve() {
    return header('Solve', 'Numbers') +
      '<main class="page solve">' +
        '<section class="s-input"><h2 class="label colhead">The puzzle <button type="button" class="textbtn" data-go="numbers">Edit</button></h2>' +
          '<div class="s-nums" dir="ltr"><span>50</span><span>7</span><span>75</span><span>9</span><span>5</span><span>7</span></div>' +
          '<div class="s-target"><span class="label">Target</span><span class="n">737</span><span class="exact">' + tick() + 'Exact</span></div>' +
          '<div class="difficulty" role="img" aria-label="Difficulty: Medium, 2 of 4"><span class="label">Difficulty</span>' +
            '<ol><li>Easy</li><li class="now">Medium' + underline('', 200) + '</li><li>Hard</li><li>Fiendish</li></ol>' +
            '<p>Plenty of routes, but the best one needs 62 built from three small pieces.</p></div>' +
        '</section>' +
        '<section class="s-routes"><h2 class="label colhead">Five approaches <span>40 ways to write them</span></h2><ol class="routes"></ol></section>' +
        '<section class="s-working" aria-live="polite"></section>' +
      '</main>';
  }
  function paintSolve() {
    $('.routes', app).innerHTML = ROUTES.map(function (r, i) {
      return '<li class="' + (i === route ? 'on' : '') + '"><button type="button" data-route="' + i + '" aria-expanded="' + (i === route) + '" data-ink>' +
        '<span class="rn">' + (i + 1) + '</span><span class="rt"><b>' + r.name + '</b><span class="expr" dir="ltr">' + r.expr + '</span></span>' +
        '<span class="rc">' + r.steps.length + ' steps</span></button>' +
        (i === route ? '<div class="inline-working">' + workingHTML(r) + '</div>' : '') + '</li>';
    }).join('');
    var r = ROUTES[route];
    $('.s-working', app).innerHTML = '<h2 class="label colhead">Step by step</h2><h3>' + r.name + '</h3>' + workingHTML(r) +
      '<p class="s-foot">' + (r.n === 1 ? 'There is only one way to write this approach.' : r.n + ' of the 40 are this approach in a different order.') + '</p>';
  }

  /* ---------- icon ---------- */
  function iconSVG() {
    // Inline copy of icon.svg so the page needs no extra loads.
    return '<svg viewBox="0 0 1024 1024" aria-hidden="true"><rect width="1024" height="1024" fill="#171714"/>' +
      '<g fill="#EDEDE5"><path d="M205 232h112v26c-24 5-28 14-28 38v432c0 24 4 33 28 38v26H205v-26c24-5 28-14 28-38V296c0-24-4-33-28-38z"/>' +
      '<path d="M372 232h112v26c-24 5-28 14-28 38v432c0 24 4 33 28 38v26H372v-26c24-5 28-14 28-38V296c0-24-4-33-28-38z"/>' +
      '<path d="M539 232h112v26c-24 5-28 14-28 38v432c0 24 4 33 28 38v26H539v-26c24-5 28-14 28-38V296c0-24-4-33-28-38z"/>' +
      '<path d="M706 232h112v26c-24 5-28 14-28 38v432c0 24 4 33 28 38v26H706v-26c24-5 28-14 28-38V296c0-24-4-33-28-38z"/></g>' +
      '<path fill="#F2553A" d="M96 738C300 603 590 413 905 237c22-12 46 26 26 42C660 495 380 679 140 806c-35 18-74-47-44-68z"/></svg>';
  }
  function icon() {
    var others = ['Mail', 'Maps', 'Photos', 'Clock', 'Notes', 'Music', 'Weather'];
    var grid = others.map(function (n, i) { return '<div class="app-ic"><span class="ph ph' + i + '"></span><em>' + n + '</em></div>'; });
    grid.splice(5, 0, '<div class="app-ic ours"><span class="ph">' + iconSVG() + '</span><em>Countdown</em></div>');
    return header('The icon', 'Concept') +
      '<main class="page iconpage">' +
        '<section class="i-hero"><div class="i-large">' + iconSVG() + '</div></section>' +
        '<section class="i-copy"><h1>Five,<br><em>struck through.</em></h1><p>One gate of the tally clock: four strokes of ink and the editor’s red pencil across them. It is the timer, the streak and the mark of a finished round.</p>' +
          '<div class="i-sizes">' + [128, 80, 48, 32].map(function (s) { return '<figure><span style="width:' + s + 'px;height:' + s + 'px">' + iconSVG() + '</span><figcaption>' + s + '</figcaption></figure>'; }).join('') + '</div></section>' +
        '<section class="i-home" aria-label="On a home screen"><div class="phone"><div class="ph-time">9:41</div><div class="grid">' + grid.join('') + '</div></div></section>' +
      '</main>';
  }

  /* ---------- render + events ---------- */
  var RENDER = { home: home, numbers: numbers, reveal: reveal, letters: letters, daily: daily, host: host, solve: solve, rtl: numbers, icon: icon };

  function stopTimers() {
    timers.forEach(function (t) { if (t && t.cancel) t.cancel(); else clearTimeout(t); });
    timers = [];
  }
  function render() {
    stopTimers();
    var rtl = screen === 'rtl';
    T = rtl ? AR : EN;
    document.documentElement.dir = rtl ? 'rtl' : 'ltr';
    document.documentElement.lang = rtl ? 'ar' : 'en';
    document.body.dataset.screen = screen;
    if (screen === 'numbers' || rtl) freshNumbers();
    if (screen === 'letters') word = [2, 0, 4, 3, 1];
    if (screen === 'solve') route = 0;
    app.innerHTML = RENDER[screen]();
    if (screen === 'numbers' || rtl) { num.fresh = null; paintNumbers(); runTimer(app, { onEnd: function () { if (!rtl) go('reveal'); } }); }
    if (screen === 'letters') { paintLetters(); runTimer(app, {}); }
    if (screen === 'host') runTimer(app, { loop: true });
    if (screen === 'solve') paintSolve();
    $$('.sw a').forEach(function (a) { a.toggleAttribute('aria-current', a.dataset.go === screen); });
  }
  function go(s) {
    screen = s;
    var q = new URLSearchParams(location.search);
    q.set('screen', s);
    try { history.pushState(null, '', '?' + q.toString()); } catch (e) { /* file:// in some browsers */ }
    window.scrollTo(0, 0);
    render();
  }
  window.addEventListener('popstate', function () {
    var s = new URLSearchParams(location.search).get('screen');
    screen = SCREENS.indexOf(s) >= 0 ? s : 'home';
    render();
  });

  document.addEventListener('click', function (ev) {
    var t = ev.target.closest('button, a');
    if (!t) return;
    if (t.dataset.go) {
      ev.preventDefault();
      var sw = t.closest('.sw');
      if (sw) sw.removeAttribute('open');
      go(t.dataset.go);
    }
    else if (t.hasAttribute('data-theme-toggle')) {
      var next = isDark() ? 'light' : 'dark';
      document.documentElement.dataset.theme = next;
      $$('.themeword').forEach(function (w) { w.textContent = next === 'dark' ? T.day : T.night; });
    }
    else if (t.dataset.tile !== undefined) { num.fresh = null; pickTile(+t.dataset.tile); paintNumbers(); var again = $('[data-tile="' + t.dataset.tile + '"]', app); if (again && !again.disabled) again.focus({ preventScroll: true }); }
    else if (t.dataset.op) { pickOp(t.dataset.op); paintNumbers(); }
    else if (t.hasAttribute('data-undo')) { undo(); paintNumbers(); }
    else if (t.dataset.letter !== undefined) { word.push(+t.dataset.letter); paintLetters(); }
    else if (t.hasAttribute('data-back')) { word.pop(); paintLetters(); }
    else if (t.hasAttribute('data-clear')) { word = []; paintLetters(); }
    else if (t.hasAttribute('data-enter')) { paintLetters(true); }
    else if (t.hasAttribute('data-route')) { route = +t.dataset.route; paintSolve(); var b = $('[data-route="' + route + '"]', app); if (b) b.focus({ preventScroll: true }); }
    else if (t.hasAttribute('data-replay')) { render(); }
    else if (t.hasAttribute('data-share')) { t.innerHTML = '<span>Copied. Paste anywhere.</span>'; say('Copied'); }
    else if (t.hasAttribute('data-pause')) { stopTimers(); t.innerHTML = '<span>Paused</span>'; t.disabled = true; }
    else if (t.hasAttribute('data-quiet')) {
      var tl = t.closest('.tally'), off = tl.classList.toggle('nocount');
      t.textContent = off ? T.show : T.hide;
    }
  });

  /* Ink press: a blot spreads from where the finger lands. */
  document.addEventListener('pointerdown', function (ev) {
    if (STILL || REDUCED) return;
    var t = ev.target.closest('[data-ink]');
    if (!t || t.disabled) return;
    var r = t.getBoundingClientRect(), blot = document.createElement('span');
    blot.className = 'blot';
    blot.style.left = (ev.clientX - r.left) + 'px';
    blot.style.top = (ev.clientY - r.top) + 'px';
    blot.style.setProperty('--s', Math.ceil(Math.max(r.width, r.height) * 2.3 / 20));
    t.appendChild(blot);
    setTimeout(function () { blot.remove(); }, 600);
  });

  /* Reviewer's screen switcher. Not part of the design; absent when still=1. */
  if (!STILL) {
    var names = { home: 'Home', numbers: 'Numbers', reveal: 'Reveal', letters: 'Letters', daily: 'Daily', host: 'Host', solve: 'Solve', rtl: 'Arabic (RTL)', icon: 'Icon' };
    var d = document.createElement('details');
    d.className = 'sw'; d.dir = 'ltr'; d.lang = 'en';
    d.innerHTML = '<summary title="Mock screens (reviewers only)">mock</summary><div>' + SCREENS.map(function (s) {
      return '<a href="?screen=' + s + '" data-go="' + s + '">' + names[s] + '</a>';
    }).join('') + '</div>';
    document.body.appendChild(d);
  }

  render();
})();
