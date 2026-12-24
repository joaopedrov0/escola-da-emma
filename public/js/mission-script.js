/**
 * Escola da Emma - Roteiro da cena em texto (window.EscolaMissionScript)
 * Os pais escrevem a cena como um roteiro de teatro e isto vira os nós do roteiro (contrato 3.1).
 *   Nome (expressão): fala        uma fala; a expressão é opcional
 *   - escolha                      escolha da fala de cima (2 a 4); todas seguem para a próxima fala
 *     hipótese: texto              logo abaixo de uma escolha: preenche a hipótese do relatório
 *   # anotação                     ignorada
 * Nomes valem pelo id, pelo nome inteiro ou por uma palavra do nome que só um personagem tem.
 */
(function () {
  'use strict';

  const DEFAULT_MENTOR_ID = 'professora_emma';
  const LIMITS = { lines: 30, choices: 4, text: 260, choice: 90, hypothesis: 200 };
  const SPEECH_PATTERN = /^([^:()#-][^:()]*?)\s*(?:\(([^()]*)\))?\s*:\s*(.*)$/;
  const HYPOTHESIS_PATTERN = /^hip[oó]tese\s*:\s*(.*)$/i;

  const normalizeName = text => String(text || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim();

  function buildSpeakerIndex(characters) {
    const keys = new Map();
    const remember = (key, id) => { if (key.length >= 2) keys.set(key, [...new Set([...(keys.get(key) || []), id])]); };
    characters.forEach(meta => {
      remember(normalizeName(meta.id), meta.id);
      remember(normalizeName(meta.name), meta.id);
      normalizeName(meta.name).split(/[\s.]+/).filter(word => word.length >= 3).forEach(word => remember(word, meta.id));
    });
    return keys;
  }

  function resolveSpeakerId(index, name, lineNumber) {
    const matches = index.get(normalizeName(name)) || [];
    if (matches.length === 1) return { id: matches[0] };
    if (!matches.length) return { problem: { line: lineNumber, message: `Não conheço o personagem "${name}".` } };
    return { problem: { line: lineNumber, message: `"${name}" serve para mais de um personagem; escreva o nome inteiro.` } };
  }

  function readSpeechLine(index, line, lineNumber) {
    const match = line.match(SPEECH_PATTERN);
    if (!match) return { problem: { line: lineNumber, message: 'Escreva a fala como "Nome: o que ele diz".' } };
    const [, name, expression, text] = match;
    if (!text.trim()) return { problem: { line: lineNumber, message: `A fala de ${name.trim()} está vazia.` } };
    if (text.length > LIMITS.text) return { problem: { line: lineNumber, message: `Fala longa demais (até ${LIMITS.text} letras).` } };
    const speaker = resolveSpeakerId(index, name, lineNumber);
    if (speaker.problem) return speaker;
    return { speech: { line: lineNumber, speaker: speaker.id, expression: normalizeName(expression), text: text.trim(), choices: [] } };
  }

  function readChoiceLine(speeches, text, lineNumber) {
    const speech = speeches[speeches.length - 1];
    if (!speech) return { line: lineNumber, message: 'Uma escolha precisa de uma fala antes dela.' };
    if (!text) return { line: lineNumber, message: 'A escolha está vazia.' };
    if (text.length > LIMITS.choice) return { line: lineNumber, message: `Escolha longa demais (até ${LIMITS.choice} letras).` };
    if (speech.choices.length >= LIMITS.choices) return { line: lineNumber, message: `Uma fala tem no máximo ${LIMITS.choices} escolhas.` };
    speech.choices.push({ line: lineNumber, text, hypothesis: '' });
    return null;
  }

  function readHypothesisLine(speeches, text, lineNumber) {
    const choices = speeches[speeches.length - 1]?.choices || [];
    const choice = choices[choices.length - 1];
    if (!choice) return { line: lineNumber, message: '"hipótese:" vai logo abaixo de uma escolha.' };
    if (text.length > LIMITS.hypothesis) return { line: lineNumber, message: `Hipótese longa demais (até ${LIMITS.hypothesis} letras).` };
    choice.hypothesis = text;
    return null;
  }

  function readScriptLines(scriptText, index) {
    const speeches = [], problems = [];
    String(scriptText || '').split('\n').forEach((rawLine, position) => {
      const line = rawLine.trim(), lineNumber = position + 1;
      if (!line || line.startsWith('#')) return;
      let problem = null;
      if (line.startsWith('-')) problem = readChoiceLine(speeches, line.slice(1).trim(), lineNumber);
      else if (HYPOTHESIS_PATTERN.test(line)) problem = readHypothesisLine(speeches, line.match(HYPOTHESIS_PATTERN)[1].trim(), lineNumber);
      else {
        const result = readSpeechLine(index, line, lineNumber);
        if (result.problem) problem = result.problem;
        else speeches.push(result.speech);
      }
      if (problem) problems.push(problem);
    });
    return { speeches, problems };
  }

  function checkSpeeches(speeches, problems) {
    if (!speeches.length && !problems.length) problems.push({ line: 1, message: 'Escreva pelo menos uma fala.' });
    if (speeches.length > LIMITS.lines) problems.push({ line: speeches[LIMITS.lines].line, message: `A cena tem no máximo ${LIMITS.lines} falas.` });
    speeches.filter(speech => speech.choices.length === 1).forEach(speech => problems.push({ line: speech.line, message: 'Uma fala com escolhas precisa de pelo menos 2.' }));
  }

  function buildDialogNodes(speeches, mentorId) {
    let mentorExpression = 'neutra', partnerExpression = 'neutra';
    return speeches.map((speech, position) => {
      const isMentor = speech.speaker === mentorId, next = position + 1 < speeches.length ? position + 2 : null;
      if (speech.expression) isMentor ? (mentorExpression = speech.expression) : (partnerExpression = speech.expression);
      const node = { id: position + 1, speaker: speech.speaker, expressao_esquerda: mentorExpression, expressao_direita: partnerExpression, text: speech.text, proximo: next };
      if (speech.choices.length) {
        node.escolhas = speech.choices.map(choice => ({ texto: choice.text, proximo: next, ...(choice.hypothesis ? { preencherHipotese: choice.hypothesis } : {}) }));
        node.proximo = null;
      }
      if (next === null) node.isFinal = true;
      return node;
    });
  }

  /** `mentorId` é quem fica à esquerda da cena (a mentora da escola); o parceiro é o primeiro outro que fala. */
  function parseMissionScript(scriptText, characters, mentorId = DEFAULT_MENTOR_ID) {
    const { speeches, problems } = readScriptLines(scriptText, buildSpeakerIndex(characters));
    checkSpeeches(speeches, problems);
    const partnerId = speeches.find(speech => speech.speaker !== mentorId)?.speaker || null;
    return { nodes: buildDialogNodes(speeches, mentorId), speeches, problems: problems.sort((a, b) => a.line - b.line), partnerId };
  }

  /** O caminho de volta: os nós de uma missão publicada viram o texto do roteiro, para editar. A
   *  expressão só aparece quando muda no lado de quem fala, como no texto que os pais escrevem. */
  function writeMissionScript(nodes, characters, mentorId = DEFAULT_MENTOR_ID) {
    const names = new Map(characters.map(meta => [meta.id, meta.name])), shown = { left: 'neutra', right: 'neutra' };
    const lines = [];
    [...(nodes || [])].sort((a, b) => Number(a.id) - Number(b.id)).forEach(node => {
      const speaker = node.speaker || node.autor || '', side = speaker === mentorId ? 'left' : 'right';
      const expression = normalizeName(side === 'left' ? node.expressao_esquerda : node.expressao_direita) || 'neutra';
      const mark = expression !== shown[side] ? ` (${expression})` : '';
      shown[side] = expression;
      lines.push(`${names.get(speaker) || speaker}${mark}: ${node.text || node.texto || ''}`);
      (node.escolhas || []).forEach(choice => {
        lines.push(`- ${choice.texto || choice.text || ''}`);
        if (choice.preencherHipotese) lines.push(`  hipótese: ${choice.preencherHipotese}`);
      });
    });
    return lines.join('\n');
  }

  function buildModelScript(title, partnerName, mentorName = 'Professora Emma') {
    return [
      `${partnerName}: ${mentorName}! Olhe só essa curiosidade: "${title || 'a pergunta da missão'}"`,
      `${mentorName} (curiosa): Que pergunta incrível! O que a cientista acha?`,
      '- Acho que tem a ver com a luz.',
      '  hipótese: Eu achava que era por causa da luz.',
      '- Acho que tem a ver com o movimento.',
      '  hipótese: Eu achava que era por causa do movimento.',
      `${partnerName}: Então vamos investigar e anotar tudo no caderno!`
    ].join('\n');
  }

  window.EscolaMissionScript = { parseMissionScript, writeMissionScript, buildModelScript, normalizeName };
})();
