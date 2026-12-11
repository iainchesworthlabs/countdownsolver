/* The Marble Run: thirty notches, one per second, a glass marble and a brass bell.
   Pure SVG. Geometry is generated so the same mechanism fits a phone strip, a tall desktop
   board or a television. */
(function () {
  'use strict';
  let uid = 0;

  function geometry(o) {
    const { w, h, rows, mirror } = o;
    const r = o.marble;
    const top = o.top != null ? o.top : r * 2 + 8;
    const bottom = o.bottom != null ? o.bottom : r + 12;
    const slopeRatio = o.slope || 0.34;
    const gap = (h - top - bottom) / (rows - 1 + slopeRatio);
    const drop = gap * slopeRatio;
    const bulge = Math.max((gap - drop) * 0.78, r * 1.4);
    const pad = bulge + r + 6;
    const xa = pad, xb = w - pad;
    const per = 30 / rows;
    const ramps = [];
    for (let i = 0; i < rows; i++) {
      const dir = (i % 2 === 0) !== !!mirror ? 1 : -1;
      const sx = dir > 0 ? xa : xb, ex = dir > 0 ? xb : xa;
      const sy = top + i * gap, ey = sy + drop;
      ramps.push({ sx, sy, ex, ey, dir });
    }
    let d = `M ${ramps[0].sx} ${ramps[0].sy}`;
    ramps.forEach((p, i) => {
      d += ` L ${p.ex} ${p.ey}`;
      const n = ramps[i + 1];
      if (n) d += ` C ${p.ex + p.dir * bulge} ${p.ey + 2}, ${n.sx + p.dir * bulge} ${n.sy - 2}, ${n.sx} ${n.sy}`;
    });
    const pts = [{ x: ramps[0].sx, y: ramps[0].sy }];
    ramps.forEach(p => {
      for (let k = 1; k <= per; k++) {
        const f = k / per;
        pts.push({ x: p.sx + (p.ex - p.sx) * f, y: p.sy + (p.ey - p.sy) * f });
      }
    });
    return { d, pts, ramps, gap, drop };
  }

  function build(el, opts) {
    const o = Object.assign({ w: 358, h: 160, rows: 3, marble: 13, mirror: false, labels: true }, opts);
    const g = geometry(o);
    const id = 'mr' + (++uid);
    const { w, h } = o;
    const r = o.marble;
    const gw = r * 1.35;

    let grain = '';
    for (let i = 0; i < Math.ceil(h / 17); i++) {
      const y = 8 + i * 17 + ((i * 7) % 5);
      const a = 3 + (i % 3) * 2;
      grain += `<path d="M0 ${y} C ${w * .25} ${y - a}, ${w * .45} ${y + a}, ${w * .7} ${y} S ${w * .92} ${y - a}, ${w} ${y + 2}" />`;
    }

    let notches = '';
    for (let i = 1; i <= 29; i++) {
      const p = g.pts[i];
      const last = i > 24;
      const s = r * 0.36;
      notches += `<g class="notch${last ? ' last' : ''}" data-i="${i}" transform="translate(${p.x.toFixed(1)} ${(p.y + 1).toFixed(1)})">
        <ellipse class="hole" rx="${s * 1.15}" ry="${s * .8}"/>
        <g class="peg">${last
          ? `<path class="pegside" d="M0 ${-s * 1.35} L${s * 1.35} 0 L0 ${s * 1.35} L${-s * 1.35} 0Z" transform="translate(0 2)"/><path class="pegtop" d="M0 ${-s * 1.35} L${s * 1.35} 0 L0 ${s * 1.35} L${-s * 1.35} 0Z"/>`
          : `<circle class="pegside" cy="2" r="${s}"/><circle class="pegtop" r="${s}"/><circle class="pegshine" cx="${-s * .3}" cy="${-s * .35}" r="${s * .3}"/>`}
        </g></g>`;
    }

    let labels = '';
    if (o.labels) {
      const per = 30 / o.rows;
      g.ramps.forEach((p, i) => {
        const left = 30 - i * per;
        const x = p.sx + p.dir * r * 0.2;
        labels += `<text class="mark" x="${x}" y="${p.sy + r + gw * .75}" text-anchor="middle" font-size="${Math.max(10, r * .85)}">${left}</text>`;
      });
    }

    const end = g.pts[30];
    const last = g.ramps[g.ramps.length - 1];
    const bx = end.x + last.dir * r * 0.55, by = end.y - r * 0.15;
    const start = g.pts[0];

    const screw = (x, y) => `<g transform="translate(${x} ${y})"><circle r="4.2" fill="url(#${id}brass)"/><path d="M-2.4 -1.4 L2.4 1.4" stroke="#6b4a14" stroke-width="1.4" stroke-linecap="round"/></g>`;

    el.innerHTML = `
    <svg class="run" viewBox="0 0 ${w} ${h}" preserveAspectRatio="xMidYMid meet" aria-hidden="true">
      <defs>
        <linearGradient id="${id}wood" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" style="stop-color:var(--board-hi)"/><stop offset="1" style="stop-color:var(--board-lo)"/>
        </linearGradient>
        <radialGradient id="${id}glass" cx=".36" cy=".3" r=".8">
          <stop offset="0" stop-color="#ffb199"/><stop offset=".28" stop-color="#ee5534"/>
          <stop offset=".72" stop-color="#b52a12"/><stop offset="1" stop-color="#650f05"/>
        </radialGradient>
        <linearGradient id="${id}brass" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stop-color="#fff0b8"/><stop offset=".45" stop-color="#dfae45"/><stop offset="1" stop-color="#8d6417"/>
        </linearGradient>
        <clipPath id="${id}clip"><rect width="${w}" height="${h}" rx="22"/></clipPath>
      </defs>
      <g clip-path="url(#${id}clip)">
        <rect width="${w}" height="${h}" fill="url(#${id}wood)"/>
        <g class="grain">${grain}</g>
        <rect x="1" y="1" width="${w - 2}" height="${h - 2}" rx="21" fill="none" style="stroke:var(--board-edge)" stroke-width="2"/>
      </g>
      ${screw(11, 11)}${screw(w - 11, 11)}${screw(11, h - 11)}${screw(w - 11, h - 11)}
      <g fill="none" stroke-linecap="round" stroke-linejoin="round">
        <path d="${g.d}" transform="translate(0 ${gw * .34})" style="stroke:var(--lip)" stroke-width="${gw + 3}"/>
        <path d="${g.d}" style="stroke:var(--groove)" stroke-width="${gw}"/>
        <path class="trackpath" d="${g.d}" transform="translate(0 ${gw * .16})" style="stroke:var(--groove-floor)" stroke-width="${gw * .55}"/>
      </g>
      ${labels}
      <g transform="translate(${start.x - g.ramps[0].dir * r * 1.15} ${start.y - r * .5})">
        <rect x="-3.5" y="${-r}" width="7" height="${r * 2}" rx="3.5" fill="url(#${id}brass)"/>
      </g>
      ${notches}
      <g class="bell" transform="translate(${bx} ${by})">
        <ellipse cx="0" cy="${r * .95}" rx="${r * 1.35}" ry="${r * .3}" fill="rgba(20,8,0,.35)"/>
        <g class="bellbody">
          <path d="M ${-r * 1.2} ${r * .75} C ${-r * 1.2} ${-r * 1.35}, ${r * 1.2} ${-r * 1.35}, ${r * 1.2} ${r * .75} Z" fill="url(#${id}brass)" stroke="#6b4a14" stroke-width="1.2"/>
          <rect x="${-r * 1.4}" y="${r * .62}" width="${r * 2.8}" height="${r * .34}" rx="${r * .17}" fill="url(#${id}brass)" stroke="#6b4a14" stroke-width="1"/>
          <circle cy="${-r * .95}" r="${r * .3}" fill="url(#${id}brass)" stroke="#6b4a14" stroke-width="1"/>
          <path d="M ${-r * .7} ${r * .2} C ${-r * .65} ${-r * .35}, ${-r * .35} ${-r * .6}, 0 ${-r * .68}" fill="none" stroke="#fff7d6" stroke-width="2" stroke-linecap="round" opacity=".8"/>
        </g>
        <g class="rings" fill="none" stroke="#fff1c2" stroke-width="2.5" stroke-linecap="round">
          <path d="M ${-r * 1.7} ${-r * .6} q ${-r * .5} ${r * .55} 0 ${r * 1.1}"/>
          <path d="M ${r * 1.7} ${-r * .6} q ${r * .5} ${r * .55} 0 ${r * 1.1}"/>
        </g>
      </g>
      <g class="marble">
        <ellipse class="mshadow" cx="2" cy="${r * .98}" rx="${r * .95}" ry="${r * .3}" fill="rgba(15,5,0,.45)"/>
        <circle r="${r}" fill="url(#${id}glass)"/>
        <g class="swirl">
          <path d="M ${-r * .72} ${r * .1} C ${-r * .2} ${-r * .75}, ${r * .2} ${r * .75}, ${r * .72} ${-r * .1}" fill="none" stroke="#ffe2b0" stroke-width="${r * .2}" stroke-linecap="round" opacity=".85"/>
          <path d="M ${-r * .35} ${r * .55} C 0 ${r * .25}, ${r * .35} ${r * .5}, ${r * .5} ${r * .42}" fill="none" stroke="#ffb08a" stroke-width="${r * .12}" stroke-linecap="round" opacity=".7"/>
        </g>
        <ellipse cx="${-r * .34}" cy="${-r * .45}" rx="${r * .3}" ry="${r * .19}" fill="#fff" opacity=".9" transform="rotate(-32 ${-r * .34} ${-r * .45})"/>
        <circle cx="${r * .45}" cy="${r * .48}" r="${r * .1}" fill="#ffd0bd" opacity=".7"/>
      </g>
    </svg>`;

    const svg = el.firstElementChild;
    const path = svg.querySelector('.trackpath');
    const total = path.getTotalLength();
    // Find the arc length of each resting notch (the path is traversed once, so search forwards).
    const samples = [];
    const N = 900;
    for (let i = 0; i <= N; i++) {
      const p = path.getPointAtLength(total * i / N);
      samples.push({ x: p.x, y: p.y - gw * 0, s: total * i / N });
    }
    let from = 0;
    const lengths = g.pts.map((pt, n) => {
      if (n === 0) return 0;
      if (n === 30) return total;
      let best = from, bd = Infinity;
      const window = Math.ceil(N / 30 * 3.2);
      for (let i = from; i <= Math.min(N, from + window); i++) {
        const dx = samples[i].x - pt.x, dy = samples[i].y - pt.y, dist = dx * dx + dy * dy;
        if (dist < bd) { bd = dist; best = i; }
      }
      from = best;
      return samples[best].s;
    });

    const marble = svg.querySelector('.marble');
    const swirl = svg.querySelector('.swirl');
    const notchEls = [...svg.querySelectorAll('.notch')];
    const bell = svg.querySelector('.bell');
    let lastPassed = -1;

    function update(remaining, reduced) {
      const elapsed = Math.max(0, Math.min(30, 30 - remaining));
      const i = Math.floor(elapsed + 1e-6);
      const f = elapsed - i;
      let s = lengths[i], hop = 0;
      // Rest in the notch, then roll to the next one in the last 45% of the second, settling with a small bounce.
      if (!reduced && i < 30 && f > 0.55) {
        const t = (f - 0.55) / 0.45;
        const e = t < 0.8 ? Math.pow(t / 0.8, 2) * 1.07 : 1.07 - 0.07 * ((t - 0.8) / 0.2);
        s = lengths[i] + (lengths[i + 1] - lengths[i]) * e;
        hop = Math.sin(Math.min(1, t) * Math.PI) * r * 0.16;
      }
      s = Math.max(0, Math.min(total, s));
      const p = path.getPointAtLength(s);
      const lift = r * 0.62 + gw * 0.16 + hop;
      const x = i >= 30 ? bx - last.dir * r * 1.9 : p.x;
      marble.setAttribute('transform', `translate(${x.toFixed(2)} ${(p.y - lift).toFixed(2)})`);
      // Rolling: turn the swirl by the distance travelled, direction following the ramp.
      const q = path.getPointAtLength(Math.min(total, s + 2));
      const turn = (s / r) * 57.3 * ((q.x - p.x) < 0 ? -1 : 1);
      swirl.setAttribute('transform', `rotate(${reduced ? 20 : turn.toFixed(1)})`);
      if (i !== lastPassed) {
        lastPassed = i;
        notchEls.forEach(n => n.classList.toggle('passed', +n.dataset.i <= i));
      }
      bell.classList.toggle('ringing', i >= 30);
      svg.classList.toggle('urgent', remaining <= 5 && remaining > 0);
    }

    return { update };
  }

  window.MarbleRun = { build };
})();
