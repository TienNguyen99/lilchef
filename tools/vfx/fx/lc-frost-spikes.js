// Lilchef: vỡ băng — vòng sương trắng nở trên đất, 9 gai băng đâm lên lần lượt từ tâm ra ngoài (bật quá đà rồi đứng),
// giữ một nhịp, rồi vỡ thành mảnh băng văng ra; mặt đất đọng lớp sương
PXFX.define({
  id: 'lc-frost-spikes', loop: 1.4,
  beats: [{ t: 0, kind: 'burst', power: 1 }],
  view: { r: 1.8, h: 1.6 }, stage: { ground: 'none' },
  palette: {
    ice: ['#1f4f86', '#2f86c0', '#5cc4e6', '#a8ecf8', '#f0ffff'],
    frost: ['#3c7cb0', '#8fd0ee', '#e8fbff'],
  },
  draw(p, t) {
    const I = this.palette.ice, F = this.palette.frost;
    const fr = p.ph(t, 0, .25), melt = p.ph(t, .95, 1.35);
    if (melt < 1) p.decal(0, 0, 0, 1.0, (x, y, rho, a) => {
      const edge = .3 + p.easeOutExpo(fr) * .65;
      if (rho > edge) return 0;
      const crack = Math.abs(Math.sin(a * 6 + p.noise(rho * 5, a * 2) * 2)) < .12 ? .9 : 0;
      return crack * .8 * (1 - melt) + (rho < .25 ? .35 * (1 - melt) : 0);
    }, F, .9);
    const n = Math.round(9 * p.density);
    for (let k = 0; k < n; k++) {
      const ring = k === 0 ? 0 : 1 + Math.floor((k - 1) / 4), a = k * 2.4 + p.r(k, 1), rr = ring * .38 + p.r(k, 2) * .1;
      const x = Math.cos(a) * rr, y = Math.sin(a) * rr * .8;
      const born = .03 + ring * .07 + p.r(k, 3) * .03, brk = .7 + ring * .06 + p.r(k, 4) * .05;
      const u = p.ph(t, born, born + .14);
      if (u <= 0) continue;
      const len = (1.5 - ring * .35 + p.r(k, 5) * .25) * p.easeOutBack(Math.min(1, u), 2.2);
      const tilt = [x * .35, y * .35, 1];
      if (t < brk) { p.shard(x, y, len * .45, len, .36 - ring * .07, tilt, I, { sides: 4, back: .05, spin: k }); continue; }
      // vỡ: 5 mảnh mỗi gai bay ra, rơi
      const b = t - brk;
      if (b > .5) continue;
      for (let m = 0; m < 5; m++) {
        const ma = p.r(k * 7 + m, 6) * p.TAU, sp = 1 + p.r(k * 7 + m, 7) * 1.4, h0 = len * (.2 + .6 * p.r(k * 7 + m, 8));
        const zz = h0 + 1.2 * b - 7 * b * b;
        if (zz < 0) continue;
        p.shard(x + Math.cos(ma) * sp * b, y + Math.sin(ma) * sp * b, zz, .12, .05, [Math.cos(ma), Math.sin(ma), .5], I, { sides: 3 });
      }
      if (b < .08) p.glow(x, y, len * .5, .12, F, .8 - b * 10);
    }
    const fl = Math.pow(1 - p.ph(t, 0, .12), 2);
    if (fl > 0) p.glow(0, 0, .2, .5 * fl + .2, F, 1.2 * fl);
  },
});
