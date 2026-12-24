// Os desenhos dos personagens embutidos (public/js/sprites-*.js) copiados para o jogo em
// godot/art/personagens/<id>/<expressão>.svg, que o jogo mostra quando os pais não mandaram imagem.
// `node tests/character-svgs.test.js` confere se as cópias batem com o app dos pais;
// `node tests/character-svgs.test.js --write` grava as cópias de novo depois de mudar um desenho.
'use strict';
const vm = require('vm');
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const OUTPUT_DIR = path.join(ROOT, 'godot', 'art', 'personagens');
const context = { window: {} };
vm.createContext(context);
for (const file of ['sprites-emma-leo.js', 'sprites-astro-bento.js']) {
  vm.runInContext(fs.readFileSync(path.join(ROOT, 'public', 'js', file), 'utf8'), context);
}
const renderers = context.window.EscolaCharacterRenderers;
const writing = process.argv.includes('--write');
let failures = 0;

for (const [characterId, render] of Object.entries(renderers)) {
  for (const expression of render.expressions) {
    const filePath = path.join(OUTPUT_DIR, characterId, `${expression}.svg`);
    const svg = render(expression).trim() + '\n';
    if (writing) {
      fs.mkdirSync(path.dirname(filePath), { recursive: true });
      fs.writeFileSync(filePath, svg);
      continue;
    }
    const same = fs.existsSync(filePath) && fs.readFileSync(filePath, 'utf8').replace(/\r\n/g, '\n') === svg;
    if (!same) failures += 1;
    console.log(`${same ? 'ok    ' : 'FALHOU'} ${characterId}/${expression}.svg${same ? '' : ' (rode com --write)'}`);
  }
}
// Imagens prontas (o Diego): a do jogo tem de ser a mesma do app dos pais, byte a byte.
for (const [characterId, picture] of [['diego', 'personagens/diego.png']]) {
  const gameFile = path.join(OUTPUT_DIR, characterId, 'neutro.png');
  const appFile = path.join(ROOT, 'public', 'img', picture);
  const same = fs.existsSync(gameFile) && fs.existsSync(appFile) && fs.readFileSync(gameFile).equals(fs.readFileSync(appFile));
  if (!same) failures += 1;
  console.log(`${same ? 'ok    ' : 'FALHOU'} ${characterId}/neutro.png igual ao app`);
}
if (failures > 0) process.exit(1);
