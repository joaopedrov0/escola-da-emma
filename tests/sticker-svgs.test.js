// Os adesivos das cartas (catálogo em data/letters-catalog.json, emblemas em public/js/letters-art.js)
// copiados para o jogo em godot/art/adesivos/<id>.svg, com o mesmo desenho do app: o emblema na cor
// do adesivo sobre um círculo branco recortado.
// `node tests/sticker-svgs.test.js` confere se as cópias batem; `--write` grava de novo.
'use strict';
const vm = require('vm');
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const OUTPUT_DIR = path.join(ROOT, 'godot', 'art', 'adesivos');
const context = { window: {} };
vm.createContext(context);
vm.runInContext(fs.readFileSync(path.join(ROOT, 'public', 'js', 'letters-art.js'), 'utf8'), context);
const emblems = context.window.EscolaLettersArt.EMBLEMS;
const stickers = JSON.parse(fs.readFileSync(path.join(ROOT, 'data', 'letters-catalog.json'), 'utf8')).stickers;

// O motor de SVG do Godot não lê rgba() nem currentColor: troca pelas cores com opacidade separada.
function plainColors(svg, color) {
  return svg
    .replace(/(fill|stroke)="rgba\((\d+),(\d+),(\d+),\s*([\d.]+)\)"/g, (_m, attr, r, g, b, alpha) =>
      `${attr}="#${[r, g, b].map(v => Number(v).toString(16).padStart(2, '0')).join('')}" ${attr}-opacity="${Number(alpha)}"`)
    .replace(/currentColor/g, color);
}

function stickerSvg(sticker) {
  const body = `<circle cx="28" cy="28" r="25.5" fill="#fffdf4" stroke="rgba(60,40,10,0.22)" stroke-width="1.4"/>` +
    `<g transform="translate(9 9) scale(0.79)">${emblems[sticker.emblem]}</g>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="112" height="112" viewBox="0 0 56 56">${plainColors(body, sticker.color)}</svg>\n`;
}

const writing = process.argv.includes('--write');
let failures = 0;
for (const [stickerId, sticker] of Object.entries(stickers)) {
  const filePath = path.join(OUTPUT_DIR, `${stickerId}.svg`);
  const svg = stickerSvg(sticker);
  if (writing) {
    fs.mkdirSync(OUTPUT_DIR, { recursive: true });
    fs.writeFileSync(filePath, svg);
    continue;
  }
  const same = fs.existsSync(filePath) && fs.readFileSync(filePath, 'utf8').replace(/\r\n/g, '\n') === svg;
  if (!same) failures += 1;
  console.log(`${same ? 'ok    ' : 'FALHOU'} ${stickerId}.svg${same ? '' : ' (rode com --write)'}`);
}
if (failures > 0) process.exit(1);
