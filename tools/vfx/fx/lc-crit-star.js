// Lilchef: chí mạng — khung đánh trắng 1 nhịp, sao 8 cánh vàng bật ra rồi sập, sóng xung kích vàng trên đất, đốm sáng lấp lánh bay lên
PXFX.define({
  id: 'lc-crit-star', loop: .9,
  beats: [{ t: 0, kind: 'burst', power: 1.2 }],
  view: { r: 1.8, h: 1.6 }, stage: { ground: 'none' },
  palette: {
    gold: ['#a8541a', '#d9821f', '#f5b83a', '#ffe27a', '#fff8d8', '#ffffff'],
    white: ['#8aa0c8', '#c8d8f0', '#ffffff'],
  },
  draw(p, t) {
    const G = this.palette.gold, cx = 0, cz = .6;
    const fl = Math.pow(1 - p.ph(t, 0, .26), 1.6);
    if (fl > 0) {
      p.orb(cx, 0, cz, .12 + .18 * fl, G, 1);
      p.glow(cx, 0, cz, .25 + .35 * fl, G, 1.3 * fl, { pow: 1.6 });
      for (let r = 0; r < 8; r++) {
        const ang = r / 8 * p.TAU + .4, len = (r % 2 ? .5 : 1.0) * (.4 + fl * .8);
        p.line([cx, 0, cz], [cx + Math.cos(ang) * len, 0, cz + Math.sin(ang) * len], r % 2 ? .07 : .13, G, 1.6 * fl, { w1: .015, i1: .6 });
      }
    }
    // vòng xung kích nằm trên đất: bắn ra nhanh, mỏng dần
    const rk = p.ph(t, .01, .5);
    if (rk > 0 && rk < 1) p.ring(cx, 0, .02, .2 + p.easeOutExpo(rk) * 1.4, .14 * Math.pow(1 - rk, 1.5) + .02, G, 1.1 - rk, { fn: a => .6 + .4 * Math.cos(a * 4) });
    // vòng đứng mặt camera, nhỏ hơn, nở chậm hơn
    // đốm lấp lánh: 10 sao 4 cánh bay lên, bật tắt
    const n = Math.round(10 * p.density);
    for (let s = 0; s < n; s++) {
      const birth = .05 + p.r(s, 1) * .2, u = p.ph(t, birth, birth + .45 + p.r(s, 2) * .2);
      if (u <= 0 || u >= 1) continue;
      const ang = p.r(s, 3) * p.TAU, d = p.drag(2.2, 4, u * .6) * (.6 + p.r(s, 4));
      if ((Math.floor(t * 20) + s) % 3 === 0) continue;
      p.sparkle(cx + Math.cos(ang) * d, Math.sin(ang) * d * .5, cz + u * .6 + Math.sin(ang) * d * .4, 2, G, 1.2 - u * .6);
    }
  },
});
