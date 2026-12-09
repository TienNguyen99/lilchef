// Lilchef: trúng dao — vệt thép cong lia qua, chớp trắng tại điểm trúng, tia lửa thép văng ra có lực cản + trọng lực
PXFX.define({
  id: 'lc-knife-spark', loop: .55,
  beats: [{ t: .04, kind: 'hit', power: .8 }],
  view: { r: 1.8, h: 1.6 }, stage: { ground: 'none' },
  palette: {
    steel: ['#3b4c7a', '#5f7fb8', '#9cc4ec', '#dff2ff', '#ffffff'],
    hot: ['#b8361e', '#ee7a22', '#ffc94a', '#fff3b0', '#ffffff'],
  },
  draw(p, t) {
    const S = this.palette.steel, H = this.palette.hot, HIT = .04, cx = 0, cz = .55;
    // vệt chém: ribbon cong quét từ trên-trái xuống dưới-phải, đầu sáng đuôi tối, rút ngắn nhanh
    const sw = p.ph(t, 0, .16);
    if (sw < 1) {
      const head = p.easeOutCubic(Math.min(1, sw * 1.6)), tail = p.easeInCubic(sw);
      const L = [], R = [];
      for (let i = 0; i <= 12; i++) {
        const u = p.lerp(tail, head, i / 12), a = -2.3 + u * 2.6, r = .75;
        const x = cx + Math.cos(a) * r, z = cz + Math.sin(a) * r * .9 + .1, wdt = .16 * Math.sin(Math.PI * i / 12);
        L.push([x, -.1, z + wdt]); R.push([x, -.1, z - wdt]);
      }
      p.ribbon(L, R, (u, v) => (1 - Math.abs(v)) * (.35 + .65 * u), S, 1.6 * (1 - sw * .5));
    }
    const a = t - HIT;
    if (a < 0) return;
    // chớp + 4 tia chữ thập: lớn nhất 2 khung đầu rồi sập
    const fl = Math.pow(1 - p.ph(a, 0, .12), 2);
    if (fl > 0) {
      p.orb(cx, 0, cz, .05 + .07 * fl, H, 1);
      p.glow(cx, 0, cz, .15 + .2 * fl, H, 1.1 * fl);
      for (let r = 0; r < 4; r++) {
        const ang = r * Math.PI / 2 + .2, len = (.35 + .35 * fl);
        p.line([cx, 0, cz], [cx + Math.cos(ang) * len, 0, cz + Math.sin(ang) * len * .8], .06, H, 1.3 * fl, { w1: .01, i1: .3 });
      }
    }
    // tia lửa: 16 vệt ngắn, phần lớn bắn theo hướng chém (sang phải, xuống), sinh lệch nhịp
    const n = Math.round(16 * p.density);
    for (let s = 0; s < n; s++) {
      const birth = p.r(s, 1) * .05, life = .22 + p.r(s, 2) * .25, u = (a - birth) / life;
      if (u <= 0 || u >= 1) continue;
      const ang = -1.1 + p.r(s, 3) * 2.0, sp = 3 + p.r(s, 4) * 4, aa = a - birth;
      const pos = tt => { const d = p.drag(sp, 7, tt); return [cx + Math.cos(ang) * d, (p.r(s, 5) - .5) * d * .6, cz + Math.sin(ang) * d * .7 + .5 * d - 4 * tt * tt]; };
      const q0 = pos(aa), q1 = pos(Math.max(0, aa - .035));
      if (q0[2] < 0) continue;
      p.line(q0, q1, .035, u < .3 ? S : H, 1.2 - u * .9);
    }
  },
});
