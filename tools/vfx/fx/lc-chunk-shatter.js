// Lilchef: hạ quái to — chớp nóng, thân vỡ thành 10 khối (đá thấp đa giác) văng lên rơi nảy một lần, vòng bụi lan trên đất
PXFX.define({
  id: 'lc-chunk-shatter', loop: 1.2,
  beats: [{ t: 0, kind: 'burst', power: 1 }],
  view: { r: 1.8, h: 1.6 }, stage: { ground: 'none' },
  palette: {
    hot: ['#b8361e', '#ee7a22', '#ffc94a', '#fff3b0', '#ffffff'],
    chunk: ['#5a2230', '#8f3a32', '#c8643a', '#eea05a', '#ffd89a'],
    dust: ['#5f566e', '#8c8399', '#b6aec0', '#dcd6e2'],
  },
  draw(p, t) {
    const H = this.palette.hot, C = this.palette.chunk, D = this.palette.dust, cz = .5;
    const fl = Math.pow(1 - p.ph(t, 0, .14), 2);
    if (fl > 0) { p.orb(0, 0, cz, .08 + .12 * fl, H, 1); p.glow(0, 0, cz, .2 + .3 * fl, H, 1.1 * fl); }
    // bụi: 8 cục bụi lăn ra trên đất
    for (let s = 0; s < 8; s++) {
      const u = p.ph(t, .02, .8 + p.r(s, 1) * .2);
      if (u <= 0 || u >= 1) continue;
      const ang = s / 8 * p.TAU + .2, d = p.easeOutExpo(u) * (.9 + p.r(s, 2) * .4);
      p.ball(Math.cos(ang) * d * .8, Math.sin(ang) * d * .8, .08 + u * .1, .08 + u * .1, D, { alpha: (1 - u) * .8, rough: .6, shadow: false, seed: s + 9 });
    }
    // khối vỡ: bay theo đường parabol, nảy 1 lần, nằm lại rồi biến mất bằng dither
    const n = Math.round(10 * p.density);
    for (let d = 0; d < n; d++) {
      const ang = p.r(d, 1) * p.TAU, vh = 1.0 + p.r(d, 2) * 1.3, vz = 1.4 + p.r(d, 3) * 1.4, g = 10;
      const land = (vz + Math.sqrt(vz * vz + 2 * g * cz)) / g;
      let x, y, z;
      if (t < land) { x = Math.cos(ang) * vh * t; y = Math.sin(ang) * vh * t; z = cz + vz * t - g * t * t / 2; }
      else { const b = t - land, k = Math.min(b, .25); x = Math.cos(ang) * vh * (land + .35 * k); y = Math.sin(ang) * vh * (land + .35 * k); z = Math.max(0, vz * .3 * b - g * b * b / 2); }
      const fade = p.ph(t, .8, 1.15);
      p.rock(x, y, z + .06, .06 + p.r(d, 4) * .06, C, d, fade > 0 ? { alpha: 1 - fade } : undefined);
    }
  },
});
