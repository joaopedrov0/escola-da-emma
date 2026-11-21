/**
 * Escola da Emma - Arte do Correio (window.EscolaLettersArt)
 * Tudo vetorial ou gerado por pixels em tempo de execução: emblemas, selos de cera (em duas metades,
 * para estalar), selos postais serrilhados, carimbo do correio, texturas de papel e madeira, bordas rasgadas.
 */

(function () {
  'use strict';

  const ENGRAVE_SHADE = 'rgba(0,0,0,.38)';
  let uniqueArtId = 0;

  const EMBLEMS = {
    lupa: '<circle cx="20" cy="20" r="11" fill="none" stroke="currentColor" stroke-width="5"/><path d="M29 29l12 12" stroke="currentColor" stroke-width="6" stroke-linecap="round"/>',
    carta: '<path d="M6 12h36v24H6z" fill="none" stroke="currentColor" stroke-width="3.6" stroke-linejoin="round"/><path d="M6 13l18 14 18-14" fill="none" stroke="currentColor" stroke-width="3.6" stroke-linejoin="round"/>',
    estrela: '<path d="M24 4l5.8 12.4 13.6 1.6-10 9.2 2.8 13.4L24 33.6 11.8 40.6l2.8-13.4-10-9.2 13.6-1.6z" fill="currentColor"/>',
    tomate: `<path d="M24 12c-12 0-18 9-18 17s7 14 18 14 18-6 18-14-6-17-18-17z" fill="currentColor"/><path d="M24 10l-3.4 5.4-6-1.4 3 5.2-4.6 3.4 6.4.8 2 5.2L24 24l2.6 4.6 2-5.2 6.4-.8-4.6-3.4 3-5.2-6 1.4z" fill="${ENGRAVE_SHADE}"/><path d="M24 10V4" stroke="currentColor" stroke-width="3.4" stroke-linecap="round"/>`,
    foguete: `<path d="M24 4c7 6 9 14 7 24H17c-2-10 0-18 7-24z" fill="currentColor"/><path d="M17 22l-7 8v6l8-4zM31 22l7 8v6l-8-4z" fill="currentColor"/><circle cx="24" cy="17" r="3.3" fill="${ENGRAVE_SHADE}"/><path d="M20 32h8l-4 11z" fill="currentColor"/>`,
    folha: `<path d="M8 40C8 20 20 8 41 7c1 21-10 33-31 33z" fill="currentColor"/><path d="M10 38C20 28 28 22 36 14" stroke="${ENGRAVE_SHADE}" stroke-width="2.6" fill="none" stroke-linecap="round"/>`,
    microscopio: '<path d="M20 5l9 4-3 8-9-4z" fill="currentColor"/><path d="M22 14l-4 10" stroke="currentColor" stroke-width="5"/><path d="M12 39h24" stroke="currentColor" stroke-width="5" stroke-linecap="round"/><path d="M14 31a11 11 0 0 0 18-3" fill="none" stroke="currentColor" stroke-width="4.5"/><path d="M24 31v8" stroke="currentColor" stroke-width="4.5"/>',
    coroa: '<path d="M7 36L4 14l11 9 9-14 9 14 11-9-3 22z" fill="currentColor"/><rect x="7" y="38" width="34" height="5" rx="1.5" fill="currentColor"/>',
    coruja: `<path d="M10 8l7 6h14l7-6v16c0 9-6 16-14 16S10 33 10 24z" fill="currentColor"/><circle cx="18" cy="24" r="6" fill="${ENGRAVE_SHADE}"/><circle cx="30" cy="24" r="6" fill="${ENGRAVE_SHADE}"/><circle cx="18" cy="24" r="2.4" fill="currentColor"/><circle cx="30" cy="24" r="2.4" fill="currentColor"/><path d="M21 30h6l-3 6z" fill="${ENGRAVE_SHADE}"/>`,
    atomo: '<g fill="none" stroke="currentColor" stroke-width="3"><ellipse cx="24" cy="24" rx="19" ry="7.5"/><ellipse cx="24" cy="24" rx="19" ry="7.5" transform="rotate(60 24 24)"/><ellipse cx="24" cy="24" rx="19" ry="7.5" transform="rotate(120 24 24)"/></g><circle cx="24" cy="24" r="4.2" fill="currentColor"/>',
    coracao: '<path d="M24 41C8 29 5 20 7 14c3-8 13-8 17-1 4-7 14-7 17 1 2 6-1 15-17 27z" fill="currentColor"/>',
    cadeado: '<rect x="11" y="21" width="26" height="20" rx="4" fill="currentColor"/><path d="M16 21v-6a8 8 0 0 1 16 0v6" fill="none" stroke="currentColor" stroke-width="4"/>'
  };

  const STAMP_CATALOG = [
    { id: 'selo_lupa', emblem: 'lupa', title: 'Lupa Curiosa', hint: 'Desde o início', ink: '#7a2e2e', wax: '#a3262a' },
    { id: 'selo_coracao', emblem: 'carta', title: 'Correio Afetivo', hint: 'Desde o início', ink: '#8c3a5a', wax: '#9c2f52' },
    { id: 'selo_estrela', emblem: 'estrela', title: '1ª Descoberta', hint: 'Entregue 1 relatório', ink: '#8a6a12', wax: '#b88a1e' },
    { id: 'selo_tomate', emblem: 'tomate', title: 'Botânica da Cozinha', hint: 'Medalha Botânica da Cozinha', ink: '#9a3326', wax: '#b03a2a' },
    { id: 'selo_foguete', emblem: 'foguete', title: 'Observatório Espacial', hint: 'Medalha Céu e Espaço', ink: '#2c4f8a', wax: '#2a4f93' },
    { id: 'selo_folha', emblem: 'folha', title: 'Reino Natural', hint: 'Medalha Reino Natural', ink: '#2f6a3e', wax: '#2d6a3e' },
    { id: 'selo_microscopio', emblem: 'microscopio', title: 'Voz & Arte Científica', hint: 'Grave áudio ou anexe desenho', ink: '#5b3a8c', wax: '#5b3a8c' },
    { id: 'selo_coroa', emblem: 'coroa', title: 'Cientista Chefe', hint: 'Publique 3 ou mais relatórios', ink: '#8a6a12', wax: '#a77b14' }
  ];

  function mixHex(hex, mixWith, amount) {
    const parse = value => [1, 3, 5].map(i => parseInt(value.slice(i, i + 2), 16));
    const [a, b] = [parse(hex), parse(mixWith)];
    return '#' + a.map((channel, i) => Math.round(channel + (b[i] - channel) * amount).toString(16).padStart(2, '0')).join('');
  }

  function findStampById(stampId) {
    return STAMP_CATALOG.find(stamp => stamp.id === stampId) || STAMP_CATALOG[0];
  }

  function createSeededRandom(seedText) {
    let state = 2166136261;
    for (const char of String(seedText)) state = Math.imul(state ^ char.charCodeAt(0), 16777619) >>> 0;
    return () => {
      state = (state + 0x6D2B79F5) >>> 0;
      let t = state;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  function buildWaxBlobPath(random) {
    const points = [];
    for (let i = 0; i < 16; i++) {
      const angle = (i / 16) * Math.PI * 2;
      const radius = 43 + random() * 5 - (i % 2 ? 1.5 : 0);
      points.push([50 + Math.cos(angle) * radius, 50 + Math.sin(angle) * radius]);
    }
    const mid = (a, b) => [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2];
    let path = `M${mid(points[15], points[0]).map(n => n.toFixed(1))}`;
    points.forEach((point, i) => {
      const end = mid(point, points[(i + 1) % 16]);
      path += `Q${point[0].toFixed(1)},${point[1].toFixed(1)} ${end[0].toFixed(1)},${end[1].toFixed(1)}`;
    });
    return path + 'Z';
  }

  function buildWaxSealBody(uid, emblem, color, blobPath) {
    return `<g id="seal-${uid}">
      <path d="${blobPath}" fill="url(#waxfill-${uid})" stroke="rgba(0,0,0,.35)" stroke-width="1.2"/>
      <circle cx="50" cy="50" r="31" fill="none" stroke="rgba(0,0,0,.28)" stroke-width="2.4"/>
      <circle cx="50" cy="50" r="31" fill="none" stroke="rgba(255,255,255,.26)" stroke-width="1.2" transform="translate(.9 .9)"/>
      <g transform="translate(50 50) scale(.8) translate(-24 -24)" color="rgba(255,255,255,.3)"><g transform="translate(-1.3 -1.3)">${emblem}</g></g>
      <g transform="translate(50 50) scale(.8) translate(-24 -24)" color="${mixHex(color, '#000000', 0.42)}">${emblem}</g>
    </g>`;
  }

  function buildWaxSealSVG({ emblem, color, seed = 'seal', size = 64 }) {
    const uid = ++uniqueArtId;
    const body = buildWaxSealBody(uid, EMBLEMS[emblem] || EMBLEMS.lupa, color, buildWaxBlobPath(createSeededRandom(seed)));
    return `<svg class="wax-seal-svg" width="${size}" height="${size}" viewBox="0 0 100 100" role="img" aria-label="Selo de cera" overflow="visible">
      <defs>
        <radialGradient id="waxfill-${uid}" cx="36%" cy="30%" r="80%"><stop offset="0" stop-color="${mixHex(color, '#ffffff', 0.28)}"/><stop offset=".5" stop-color="${color}"/><stop offset="1" stop-color="${mixHex(color, '#000000', 0.45)}"/></radialGradient>
        <clipPath id="clipa-${uid}"><path d="M-10 -10H48L56 22L44 46L58 70L50 110H-10Z"/></clipPath>
        <clipPath id="clipb-${uid}"><path d="M110 -10H48L56 22L44 46L58 70L50 110H110Z"/></clipPath>
        ${body}
      </defs>
      <g class="seal-half seal-half-a" clip-path="url(#clipa-${uid})"><use href="#seal-${uid}"/></g>
      <g class="seal-half seal-half-b" clip-path="url(#clipb-${uid})"><use href="#seal-${uid}"/></g>
      <path class="seal-crack" d="M48 4L56 22L44 46L58 70L50 96" fill="none" stroke="rgba(30,10,5,.75)" stroke-width="1.6" opacity="0"/>
    </svg>`;
  }

  function buildPerforationMask(uid, width, height) {
    const holes = [];
    for (let x = 4.5; x < width; x += 9) holes.push(`<circle cx="${x}" cy="0" r="3.3"/><circle cx="${x}" cy="${height}" r="3.3"/>`);
    for (let y = 4.5; y < height; y += 9) holes.push(`<circle cx="0" cy="${y}" r="3.3"/><circle cx="${width}" cy="${y}" r="3.3"/>`);
    return `<mask id="perf-${uid}"><rect width="${width}" height="${height}" fill="#fff"/><g fill="#000">${holes.join('')}</g></mask>`;
  }

  function buildPostageStampSVG({ emblem, ink = '#7a2e2e', title = '', locked = false, size = 81 }) {
    const uid = ++uniqueArtId, width = 81, height = 99;
    const paper = locked ? '#cfc7b3' : '#f7efd6';
    const lineColor = locked ? '#9d957f' : ink;
    const art = locked ? EMBLEMS.cadeado : EMBLEMS[emblem] || EMBLEMS.lupa;
    const dash = locked ? ' stroke-dasharray="4 3"' : '';
    return `<svg class="postage-stamp-svg" width="${size}" height="${Math.round(size * height / width)}" viewBox="0 0 ${width} ${height}" role="img" aria-label="${locked ? 'Selo bloqueado' : 'Selo ' + title}">
      <defs>${buildPerforationMask(uid, width, height)}</defs>
      <g mask="url(#perf-${uid})"><rect width="${width}" height="${height}" fill="${paper}"/>
        <rect x="8" y="8" width="${width - 16}" height="${height - 16}" fill="none" stroke="${lineColor}" stroke-width="1.6"${dash}/>
        <g transform="translate(${width / 2 - 19} 21) scale(.8)" color="${lineColor}" opacity="${locked ? .8 : .92}">${art}</g>
        <text x="${width / 2}" y="${height - 17}" text-anchor="middle" font-family="Cinzel,serif" font-weight="700" font-size="8" fill="${lineColor}" letter-spacing=".5">${locked ? 'EM BREVE' : 'CORREIO'}</text>
        <text x="${width / 2}" y="${height - 11}" text-anchor="middle" font-family="Cinzel,serif" font-size="5.4" fill="${lineColor}" letter-spacing=".4">ESCOLA DA EMMA</text>
      </g></svg>`;
  }

  function buildPostmarkSVG({ label = 'ESCOLA DA EMMA', date = '', size = 92 }) {
    return `<svg class="postmark-svg" width="${size}" height="${size * 0.52}" viewBox="0 0 150 78" aria-hidden="true">
      <g fill="none" stroke="currentColor" stroke-width="2.2" opacity=".78"><circle cx="39" cy="39" r="34"/><circle cx="39" cy="39" r="28" stroke-width="1.2"/>
      <path d="M78 24q10 -6 20 0t20 0t20 0M78 39q10 -6 20 0t20 0t20 0M78 54q10 -6 20 0t20 0t20 0"/></g>
      <g fill="currentColor" opacity=".82" font-family="Cinzel,serif" font-weight="700" text-anchor="middle"><text x="39" y="33" font-size="9.6">${label.split(' ')[0]}</text>
      <text x="39" y="45" font-size="8">${date}</text><text x="39" y="56" font-size="7.2">${label.split(' ').slice(1).join(' ')}</text></g></svg>`;
  }

  function buildTornPolygon({ seed, edges, jag = 1.1, step = 2.2 }) {
    const random = createSeededRandom(seed), top = [], right = [], bottom = [], left = [];
    const wobble = (base, on) => (on ? base + (random() - 0.5) * 2 * jag : base);
    for (let x = 0; x <= 100; x += step) { top.push(`${x}% ${wobble(0, edges.includes('top')).toFixed(2)}%`); bottom.push(`${100 - x}% ${wobble(100, edges.includes('bottom')).toFixed(2)}%`); }
    for (let y = 0; y <= 100; y += step) { right.push(`${wobble(100, edges.includes('right')).toFixed(2)}% ${y}%`); left.push(`${wobble(0, edges.includes('left')).toFixed(2)}% ${100 - y}%`); }
    return `polygon(${[...top, ...right, ...bottom, ...left].join(',')})`;
  }

  function paintSoftBlotches(ctx, size, random, alpha) {
    for (let i = 0; i < 14; i++) {
      const x = random() * size, y = random() * size, radius = 30 + random() * 90;
      for (const [dx, dy] of [[0, 0], [size, 0], [-size, 0], [0, size], [0, -size]]) {
        const gradient = ctx.createRadialGradient(x + dx, y + dy, 0, x + dx, y + dy, radius);
        gradient.addColorStop(0, `rgba(120,85,40,${alpha})`);
        gradient.addColorStop(1, 'rgba(120,85,40,0)');
        ctx.fillStyle = gradient;
        ctx.fillRect(0, 0, size, size);
      }
    }
  }

  function paintPaperFibers(ctx, size, random, count) {
    for (let i = 0; i < count; i++) {
      const x = random() * size, y = random() * size, length = 6 + random() * 22, angle = random() * Math.PI;
      ctx.strokeStyle = random() > 0.5 ? 'rgba(255,255,255,.22)' : 'rgba(110,80,40,.16)';
      ctx.lineWidth = 0.6 + random() * 0.6;
      ctx.beginPath();
      ctx.moveTo(x, y);
      ctx.quadraticCurveTo(x + Math.cos(angle) * length * 0.5 + 3, y + Math.sin(angle) * length * 0.5 - 3, x + Math.cos(angle) * length, y + Math.sin(angle) * length);
      ctx.stroke();
    }
  }

  function createPaperTextureUrl({ base, grain = 14, fibers = 260, blotch = 0.07, seed = 'paper', size = 384 }) {
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = size;
    const ctx = canvas.getContext('2d'), random = createSeededRandom(seed);
    ctx.fillStyle = base;
    ctx.fillRect(0, 0, size, size);
    paintSoftBlotches(ctx, size, random, blotch);
    paintPaperFibers(ctx, size, random, fibers);
    const image = ctx.getImageData(0, 0, size, size), data = image.data;
    for (let i = 0; i < data.length; i += 4) {
      const noise = (random() - 0.5) * grain;
      data[i] += noise; data[i + 1] += noise; data[i + 2] += noise;
    }
    ctx.putImageData(image, 0, 0);
    return canvas.toDataURL('image/jpeg', 0.9);
  }

  function createWoodTextureUrl(seed = 'wood') {
    const width = 1024, height = 512, canvas = document.createElement('canvas');
    canvas.width = width; canvas.height = height;
    const ctx = canvas.getContext('2d'), random = createSeededRandom(seed), plankHeight = height / 3;
    const tones = ['#7b4c2a', '#6c4224', '#82522e'];
    tones.forEach((tone, plank) => {
      ctx.fillStyle = tone;
      ctx.fillRect(0, plank * plankHeight, width, plankHeight);
      for (let i = 0; i < 90; i++) {
        const y = plank * plankHeight + random() * plankHeight, wave = random() * 6;
        ctx.strokeStyle = random() > 0.5 ? 'rgba(30,14,4,.2)' : 'rgba(255,220,170,.09)';
        ctx.lineWidth = 0.6 + random() * 1.8;
        ctx.beginPath(); ctx.moveTo(0, y);
        for (let x = 0; x <= width; x += 32) ctx.lineTo(x, y + Math.sin((x / width) * Math.PI * 2 * 4 + wave) * 2.4);
        ctx.stroke();
      }
      ctx.fillStyle = 'rgba(20,8,2,.55)';
      ctx.fillRect(0, plank * plankHeight, width, 2);
    });
    return canvas.toDataURL('image/jpeg', 0.9);
  }

  function createNightTextureUrl() {
    const size = 384, canvas = document.createElement('canvas');
    canvas.width = canvas.height = size;
    const ctx = canvas.getContext('2d'), random = createSeededRandom('night');
    ctx.fillStyle = '#16233f';
    ctx.fillRect(0, 0, size, size);
    for (let i = 0; i < 9; i++) {
      const nebulaX = random() * size, nebulaY = random() * size;
      for (const [dx, dy] of [[0, 0], [size, 0], [-size, 0], [0, size], [0, -size]]) {
        const gradient = ctx.createRadialGradient(nebulaX + dx, nebulaY + dy, 0, nebulaX + dx, nebulaY + dy, 120);
        gradient.addColorStop(0, 'rgba(70,90,160,.16)');
        gradient.addColorStop(1, 'rgba(70,90,160,0)');
        ctx.fillStyle = gradient;
        ctx.fillRect(0, 0, size, size);
      }
    }
    for (let i = 0; i < 90; i++) {
      ctx.fillStyle = 'rgba(255,244,200,' + (0.25 + random() * 0.7) + ')';
      ctx.beginPath();
      ctx.arc(random() * size, random() * size, 0.4 + random() * 1.3, 0, Math.PI * 2);
      ctx.fill();
    }
    return canvas.toDataURL('image/jpeg', 0.9);
  }

  function applyLetterTextures() {
    const root = document.documentElement.style;
    root.setProperty('--tex-wood', `url(${createWoodTextureUrl()})`);
    root.setProperty('--tex-paper-cream', `url(${createPaperTextureUrl({ base: '#f1e5c4', seed: 'cream' })})`);
    root.setProperty('--tex-paper-notebook', `url(${createPaperTextureUrl({ base: '#f8f5ea', grain: 9, fibers: 140, blotch: 0.035, seed: 'notebook' })})`);
    root.setProperty('--tex-kraft', `url(${createPaperTextureUrl({ base: '#cfa977', grain: 20, fibers: 420, blotch: 0.1, seed: 'kraft' })})`);
    root.setProperty('--tex-night', 'url(' + createNightTextureUrl() + ')');
    root.setProperty('--tex-parchment', `url(${createPaperTextureUrl({ base: '#ead8a8', grain: 16, fibers: 300, blotch: 0.14, seed: 'parchment' })})`);
  }

  window.EscolaLettersArt = {
    EMBLEMS, STAMP_CATALOG, findStampById,
    buildWaxSealSVG, buildPostageStampSVG, buildPostmarkSVG, buildTornPolygon, applyLetterTextures
  };
})();
