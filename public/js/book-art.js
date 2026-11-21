/**
 * Escola da Emma - Arte dos livros
 * Gera a textura de couro (granulado de poros e riscos) usada nas lombadas e capas.
 * Exposição global: window.EscolaBookArt
 */
(function () {
  'use strict';

  const TEXTURE_SIZE = 256;
  const PORE_COUNT = 2600;
  let applied = false;

  function createRandom(seed) {
    let state = seed;
    return () => { state = (state * 1664525 + 1013904223) % 4294967296; return state / 4294967296; };
  }

  function paintGrain(context, random) {
    const image = context.getImageData(0, 0, TEXTURE_SIZE, TEXTURE_SIZE);
    for (let i = 0; i < image.data.length; i += 4) {
      const grain = 128 + (random() - 0.5) * 34;
      image.data[i] = image.data[i + 1] = image.data[i + 2] = grain;
    }
    context.putImageData(image, 0, 0);
  }

  function paintPores(context, random) {
    for (let i = 0; i < PORE_COUNT; i++) {
      const x = random() * TEXTURE_SIZE, y = random() * TEXTURE_SIZE, radius = 0.8 + random() * 2.2;
      context.fillStyle = `rgba(0, 0, 0, ${0.12 + random() * 0.22})`;
      context.beginPath(); context.arc(x, y, radius, 0, Math.PI * 2); context.fill();
      context.fillStyle = 'rgba(255, 255, 255, 0.12)';
      context.beginPath(); context.arc(x - radius * 0.5, y - radius * 0.5, radius * 0.6, 0, Math.PI * 2); context.fill();
    }
  }

  function paintScratches(context, random) {
    context.lineWidth = 0.6;
    for (let i = 0; i < 14; i++) {
      const x = random() * TEXTURE_SIZE, y = random() * TEXTURE_SIZE;
      context.strokeStyle = random() > 0.5 ? 'rgba(255, 255, 255, 0.22)' : 'rgba(0, 0, 0, 0.25)';
      context.beginPath(); context.moveTo(x, y); context.lineTo(x + (random() - 0.5) * 60, y + (random() - 0.5) * 24); context.stroke();
    }
  }

  function applyBookTextures() {
    if (applied) return;
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = TEXTURE_SIZE;
    const context = canvas.getContext('2d'), random = createRandom(4242);
    paintGrain(context, random);
    paintPores(context, random);
    paintScratches(context, random);
    document.documentElement.style.setProperty('--tex-leather', `url(${canvas.toDataURL('image/jpeg', 0.9)})`);
    applied = true;
  }

  window.EscolaBookArt = { applyBookTextures };
})();
