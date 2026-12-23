// Os emblemas dos selos e brasões (public/js/letters-art.js) e o raminho do papel botânico
// (public/js/letters-sheets.js) copiados para o jogo em godot/scripts/letter_sheet_art.gd.
// `node tests/letter-emblems.test.js` confere se as cópias do jogo batem com as do app dos pais.
'use strict';
const vm = require('vm');
const fs = require('fs');
const path = require('path');
const assert = require('assert');

const ROOT = path.join(__dirname, '..');
const context = { window: { EscolaApp: { escapeHtml: value => String(value) } }, document: {} };
vm.createContext(context);
vm.runInContext(fs.readFileSync(path.join(ROOT, 'public', 'js', 'letters-art.js'), 'utf8'), context);
const appEmblems = context.window.EscolaLettersArt.EMBLEMS;
const gameSource = fs.readFileSync(path.join(ROOT, 'godot', 'scripts', 'letter_sheet_art.gd'), 'utf8').replace(/\r\n/g, '\n');
const shade = gameSource.match(/const ENGRAVE_SHADE := "([^"]+)"/)[1];

const gameEmblems = {};
for (const match of gameSource.matchAll(/^\t"([a-z]+)": '([^']*)',$/gm)) {
  gameEmblems[match[1]] = match[2].replaceAll('${ENGRAVE_SHADE}', shade);
}
assert.deepStrictEqual(Object.keys(gameEmblems).sort(), Object.keys(appEmblems).sort(), 'os dois têm os mesmos emblemas');
for (const [name, markup] of Object.entries(appEmblems)) {
  assert.strictEqual(gameEmblems[name], markup, `emblema ${name} igual no jogo e no app`);
}

const sheetsSource = fs.readFileSync(path.join(ROOT, 'public', 'js', 'letters-sheets.js'), 'utf8');
const appSprig = sheetsSource.match(/aria-hidden="true">([\s\S]*?)<\/svg>`;/)[1].replace(/\r?\n\s*/g, '');
const gameSprig = gameSource.match(/const BOTANIC_DECORATION := '([^']*)'/)[1];
assert.strictEqual(gameSprig, appSprig, 'raminho do papel botânico igual no jogo e no app');
console.log(`ok: ${Object.keys(appEmblems).length} emblemas e o raminho iguais no jogo e no app`);
