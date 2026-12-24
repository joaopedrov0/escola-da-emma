// Testes do roteiro da cena em texto (public/js/mission-script.js), sem dependências: `node tests/mission-script.test.js`.
// O script roda num contexto isolado (vm), como no navegador, e cada caso imprime "ok" ou "FALHOU".
'use strict';
const vm = require('vm');
const fs = require('fs');
const path = require('path');

const context = { window: {} };
vm.createContext(context);
vm.runInContext(fs.readFileSync(path.join(__dirname, '..', 'public', 'js', 'mission-script.js'), 'utf8'), context);
const Script = context.window.EscolaMissionScript;
const CHARACTERS = [{ id: 'professora_emma', name: 'Professora Emma' }, { id: 'chef_leo', name: 'Chef Léo' }, { id: 'astro_robo', name: 'Astro' }, { id: 'jardineiro_bento', name: 'Sr. Bento' }];
let failures = 0;

function expectCase(passed, description, detail) {
  if (!passed) failures += 1;
  console.log(`${passed ? 'ok    ' : 'FALHOU'} ${description}${passed ? '' : ` | ${JSON.stringify(detail)}`}`);
}

const full = Script.parseMissionScript([
  '# anotação', 'Chef Léo (animado): Olhe só esse tomate!', 'Emma (curiosa): E o que a cientista acha?',
  '- Uma fruta!', '  hipótese: Eu acho que é fruta.', '- Um legume!', 'Leo: Vamos investigar?'
].join('\n'), CHARACTERS);
expectCase(full.problems.length === 0, 'roteiro válido sem problemas', full.problems);
expectCase(full.nodes.map(node => node.speaker).join() === 'chef_leo,professora_emma,chef_leo', 'nomes pelo nome inteiro e por uma palavra sem acento', full.nodes);
const question = full.nodes[1];
expectCase(question.proximo === null && question.escolhas.length === 2 && question.escolhas.every(choice => choice.proximo === 3), 'escolhas seguem para a próxima fala', question);
expectCase(question.escolhas[0].preencherHipotese === 'Eu acho que é fruta.' && !('preencherHipotese' in question.escolhas[1]), 'hipótese só onde foi escrita', question.escolhas);
expectCase(question.expressao_esquerda === 'curiosa' && question.expressao_direita === 'animado', 'expressão de cada lado continua até mudar', question);
expectCase(full.nodes[2].isFinal === true && full.nodes[2].proximo === null && full.partnerId === 'chef_leo', 'última fala é final e o parceiro é quem não é a mentora', full.nodes[2]);

const broken = Script.parseMissionScript('Fulano: oi\nsem dois pontos\n- solta', CHARACTERS);
expectCase(broken.problems.map(problem => problem.line).join() === '1,2,3', 'personagem desconhecido, linha sem fala e escolha solta', broken.problems);
const single = Script.parseMissionScript('Emma: pergunta?\n- só uma', CHARACTERS);
expectCase(single.problems.length === 1 && /pelo menos 2/.test(single.problems[0].message), 'uma escolha só não basta', single.problems);
const loose = Script.parseMissionScript('hipótese: solta\nEmma:', CHARACTERS);
expectCase(loose.problems.length === 2, 'hipótese sem escolha e fala vazia', loose.problems);
expectCase(Script.parseMissionScript('', CHARACTERS).problems.length === 1, 'roteiro vazio pede uma fala', null);
const ambiguous = Script.parseMissionScript('Chef: oi', [...CHARACTERS, { id: 'chef_ana', name: 'Chef Ana' }]);
expectCase(ambiguous.problems.length === 1 && /mais de um/.test(ambiguous.problems[0].message), 'nome que serve para dois personagens', ambiguous.problems);
const colon = Script.parseMissionScript('Sr. Bento: Olá! Hora: 10h', CHARACTERS);
expectCase(colon.problems.length === 0 && colon.nodes[0].text === 'Olá! Hora: 10h', 'dois-pontos dentro da fala e ponto no nome', colon);
const model = Script.parseMissionScript(Script.buildModelScript('Por que chove?', 'Chef Léo'), CHARACTERS);
expectCase(model.problems.length === 0 && model.nodes.length === 3, 'roteiro modelo é válido', model.problems);

console.log(failures ? `ROTEIRO FALHOU (${failures})` : 'ROTEIRO PASSOU');
const written = Script.writeMissionScript(full.nodes, CHARACTERS);
const reread = Script.parseMissionScript(written, CHARACTERS);
expectCase(reread.problems.length === 0 && JSON.stringify(reread.nodes) === JSON.stringify(full.nodes), 'roteiro publicado volta a texto e dá os mesmos nós', written);
expectCase(written.split('\n')[0] === 'Chef Léo (animado): Olhe só esse tomate!' && written.includes('  hipótese: Eu acho que é fruta.'), 'texto com nome inteiro, expressão e hipótese', written);
process.exitCode = failures ? 1 : 0;
