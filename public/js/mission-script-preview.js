/**
 * Escola da Emma - Prévia ao vivo do roteiro (window.EscolaMissionScriptPreview)
 * A cada tecla o roteiro é lido de novo (EscolaMissionScript) e a prévia mostra a fala em que está o cursor,
 * como ela verá na casa: a Professora Emma à esquerda, o parceiro à direita, quem fala em destaque.
 * Também lista os problemas por linha, avisa de expressões que o personagem não tem e oferece os nomes.
 */
(function () {
  'use strict';

  const PARSE_DELAY_MS = 120;
  const esc = value => window.EscolaApp.escapeHtml(value);
  let parts = null, result = { nodes: [], speeches: [], problems: [], partnerId: null }, shownIndex = 0, chosenHypothesis = '', parseTimer = null;

  function listCharacters() {
    return window.EscolaSprites.getActiveCharacters();
  }

  function findExpressionWarnings(speeches) {
    const Sprites = window.EscolaSprites;
    return speeches.filter(speech => speech.expression).flatMap(speech => {
      const known = Sprites.getCharacterExpressions(speech.speaker);
      if (!known.length || known.includes(speech.expression)) return [];
      const meta = Sprites.getCharacterMeta(speech.speaker);
      return [{ line: speech.line, warning: true, message: `${meta.name} não tem a expressão "${speech.expression}"; vai aparecer "${meta.defaultExpression}". Tem: ${known.join(', ')}.` }];
    });
  }

  function renderProblems() {
    const items = [...result.problems, ...findExpressionWarnings(result.speeches)].sort((a, b) => a.line - b.line);
    parts.problems.innerHTML = items.map(item =>
      `<li class="${item.warning ? 'is-warning' : 'is-error'}"><button type="button" class="mission-script-line-link" data-line="${item.line}">Linha ${item.line}</button> ${esc(item.message)}</li>`).join('');
  }

  function renderSpeakerChips() {
    parts.speakers.innerHTML = '<span class="text-muted">Quem pode falar:</span>' + listCharacters().map(meta =>
      `<button type="button" class="mission-script-speaker" data-speaker="${esc(meta.name)}" title="Expressões: ${esc(window.EscolaSprites.getCharacterExpressions(meta.id).join(', '))}"
        style="--speaker-color:${esc(meta.color)}">${esc(meta.emoji)} ${esc(meta.name)}</button>`).join('');
  }

  function buildPortraitHTML(characterId, expression, isSpeaking) {
    const meta = window.EscolaSprites.getCharacterMeta(characterId);
    const art = window.EscolaSprites.getCharacterSVG(characterId, expression) || `<span class="mission-preview-emoji">${esc(meta.emoji)}</span>`;
    return `<div class="mission-preview-portrait ${isSpeaking ? 'is-speaking' : ''}" style="--speaker-color:${esc(meta.color)}">${art}</div>`;
  }

  function buildChoicesHTML(node) {
    if (!node.escolhas) return '';
    return `<div class="mission-preview-choices">${node.escolhas.map((choice, index) =>
      `<button type="button" class="mission-preview-choice" data-choice="${index}">${esc(choice.texto)}</button>`).join('')}</div>`;
  }

  function buildStageHTML(node) {
    const mentorId = window.EscolaSprites.getMentorId(), partnerId = result.partnerId || window.EscolaSprites.getDefaultPartnerId();
    const meta = window.EscolaSprites.getCharacterMeta(node.speaker), rightId = node.speaker === mentorId ? partnerId : node.speaker;
    const hypothesis = chosenHypothesis ? `<p class="mission-preview-hypothesis">Hipótese do relatório: ${esc(chosenHypothesis)}</p>` : '';
    return `<div class="mission-preview-stage">${buildPortraitHTML(mentorId, node.expressao_esquerda, node.speaker === mentorId)}${buildPortraitHTML(rightId, node.expressao_direita, node.speaker !== mentorId)}</div>
      <div class="mission-preview-bubble" style="--speaker-color:${esc(meta.color)}"><strong>${esc(meta.name)}</strong><p>${esc(node.text)}</p>${buildChoicesHTML(node)}</div>${hypothesis}
      <div class="mission-preview-nav"><button type="button" class="btn btn-quiet" data-preview-step="-1" ${shownIndex ? '' : 'disabled'}>Anterior</button>
        <span>Fala ${shownIndex + 1} de ${result.nodes.length}</span>
        <button type="button" class="btn btn-quiet" data-preview-step="1" ${shownIndex + 1 < result.nodes.length && !node.escolhas ? '' : 'disabled'}>Próxima</button></div>`;
  }

  function renderStage() {
    const node = result.nodes[shownIndex];
    parts.preview.innerHTML = node
      ? buildStageHTML(node)
      : '<p class="mission-preview-empty">A prévia da cena aparece aqui enquanto você escreve o roteiro.</p>';
  }

  function parseNow() {
    result = window.EscolaMissionScript.parseMissionScript(parts.textarea.value, listCharacters(), window.EscolaSprites.getMentorId());
    shownIndex = Math.min(shownIndex, Math.max(0, result.nodes.length - 1));
    renderProblems();
    followCaret();
  }

  function caretLineNumber() {
    return parts.textarea.value.slice(0, parts.textarea.selectionStart).split('\n').length;
  }

  function followCaret() {
    const line = caretLineNumber(), speeches = result.speeches;
    let index = 0;
    speeches.forEach((speech, position) => { if (speech.line <= line) index = position; });
    if (index !== shownIndex) chosenHypothesis = '';
    shownIndex = Math.min(index, Math.max(0, result.nodes.length - 1));
    renderStage();
  }

  function selectLine(lineNumber) {
    const lines = parts.textarea.value.split('\n'), start = lines.slice(0, lineNumber - 1).reduce((sum, line) => sum + line.length + 1, 0);
    parts.textarea.focus();
    parts.textarea.setSelectionRange(start, start + (lines[lineNumber - 1] || '').length);
    followCaret();
  }

  function insertSpeakerLine(name) {
    const { textarea } = parts, at = textarea.selectionEnd, before = textarea.value.slice(0, at);
    const prefix = before && !before.endsWith('\n') ? '\n' : '', insertion = `${prefix}${name}: `;
    textarea.setRangeText(insertion, at, at, 'end');
    textarea.focus();
    parseNow();
  }

  function stepPreview(offset) {
    chosenHypothesis = '';
    shownIndex = Math.max(0, Math.min(result.nodes.length - 1, shownIndex + offset));
    renderStage();
  }

  function pickPreviewChoice(index) {
    const choice = result.nodes[shownIndex].escolhas[index];
    if (choice.proximo) shownIndex = choice.proximo - 1;
    chosenHypothesis = choice.preencherHipotese || choice.texto;
    renderStage();
  }

  function handlePanelClick(event) {
    const step = event.target.closest('[data-preview-step]'), choice = event.target.closest('[data-choice]');
    const lineLink = event.target.closest('[data-line]'), speaker = event.target.closest('[data-speaker]');
    if (step) stepPreview(Number(step.dataset.previewStep));
    else if (choice) pickPreviewChoice(Number(choice.dataset.choice));
    else if (lineLink) selectLine(Number(lineLink.dataset.line));
    else if (speaker) insertSpeakerLine(speaker.dataset.speaker);
  }

  function attachScriptPreview(elements) {
    parts = elements;
    parts.textarea.addEventListener('input', () => { clearTimeout(parseTimer); parseTimer = setTimeout(parseNow, PARSE_DELAY_MS); });
    ['click', 'keyup'].forEach(type => parts.textarea.addEventListener(type, followCaret));
    [parts.preview, parts.problems, parts.speakers].forEach(host => host.addEventListener('click', handlePanelClick));
  }

  function refreshScriptPreview() {
    renderSpeakerChips();
    parseNow();
  }

  function readScriptResult() {
    return window.EscolaMissionScript.parseMissionScript(parts.textarea.value, listCharacters(), window.EscolaSprites.getMentorId());
  }

  window.EscolaMissionScriptPreview = { attachScriptPreview, refreshScriptPreview, readScriptResult };
})();
