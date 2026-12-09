// Lilchef: hạ quái thường — nắp nồi bật: hơi nước bung tròn rồi bốc lên, rách ra bằng dither; vài giọt nước văng
PXFX.define({
  id: 'lc-steam-poof', loop: .9,
  beats: [{ t: 0, kind: 'burst', power: .5 }],
  view: { r: 1.8, h: 1.6 }, stage: { ground: 'none' },
  palette: {
    steam: ['#6f6a86', '#9a95ad', '#c4c0d2', '#e6e3ee', '#ffffff'],
    drop: ['#3f78b8', '#7cc0ec', '#d6f2ff'],
  },
  draw(p, t) {
    const S = this.palette.steam, D = this.palette.drop, cz = .35;
    const pop = Math.pow(1 - p.ph(t, 0, .1), 2);
    if (pop > 0) p.glow(0, 0, cz, .35 * pop + .1, S, 1.2 * pop);
    for (let s = 0; s < 7; s++) {
      const u = p.ph(t, s * .015, .7 + p.r(s, 1) * .2);
      if (u <= 0 || u >= 1) continue;
      const ang = s / 7 * p.TAU + p.r(s, 2), out = p.easeOutExpo(u);
      p.ball(Math.cos(ang) * .35 * out, Math.sin(ang) * .35 * out, cz + .1 + u * u * .9 + p.r(s, 3) * .15,
        (.16 + p.r(s, 4) * .08) * (.6 + out * .9) * (1 - u * u * .5), S,
        { alpha: 1 - Math.pow(u, 1.6), rough: .45, shadow: false, seed: s, lit: .2 });
    }
    const n = Math.round(6 * p.density);
    for (let d = 0; d < n; d++) {
      const u = p.ph(t, 0, .45 + p.r(d, 1) * .15);
      if (u <= 0 || u >= 1) continue;
      const ang = p.r(d, 2) * p.TAU, sp = 1.4 + p.r(d, 3) * 1.4, tt = u * .5;
      p.dot(Math.cos(ang) * sp * tt, Math.sin(ang) * sp * tt * .6, cz + 2.2 * tt - 6 * tt * tt, D, 1 - u * .5, 1);
    }
  },
});
