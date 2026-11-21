/**
 * Escola da Emma - Editor de cenas (window.EscolaSceneEditor)
 * Monta a conversa da missão sem JSON: cada fala tem quem fala, expressão e texto; uma fala pode virar
 * pergunta com escolhas (cada escolha pode preencher a hipótese). O fluxo segue de fala em fala.
 * Saída no formato do roteiro (contrato 3.1, campos legados lidos pelo palco): autor, expressao, texto, proximo, escolhas.
 */
(function () {
  'use strict';

  const MENTOR_ID = 'professora_emma';
  const EXPRESSIONS = [['neutra', 'Normal'], ['alegre', 'Alegre'], ['curiosa', 'Curiosa'], ['animado', 'Animado'], ['comemorando', 'Comemorando'], ['pensativa', 'Pensativa']];
  const MAX_CARDS = 20;
  const MAX_CHOICES = 4;
  let cards = [];

  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);
  const partnerId = () => byId('new-mission-partner')?.value || window.EscolaApp.Sprites.getDefaultPartnerId();
  const blankCard = (speaker = 'partner') => ({ speaker, expression: 'neutra', text: '', choices: [] });

  function optionsHTML(entries, selected) {
    return entries.map(([value, label]) => `<option value="${esc(value)}" ${value === selected ? 'selected' : ''}>${esc(label)}</option>`).join('');
  }

  function buildChoiceHTML(choice, choiceIndex) {
    return `<div class="scene-choice" data-choice="${choiceIndex}">
      <input type="text" data-key="choice-text" maxlength="90" placeholder="O que a aluna pode responder" value="${esc(choice.text)}">
      <input type="text" data-key="choice-hypothesis" maxlength="120" placeholder="Hipótese que isso preenche (opcional)" value="${esc(choice.hypothesis || '')}">
      <button type="button" class="scene-mini-btn" data-action="remove-choice" aria-label="Tirar escolha">×</button></div>`;
  }

  function buildCardHTML(card, index) {
    const partnerName = window.EscolaApp.Sprites.getCharacterMeta(partnerId()).name;
    const speakers = [['partner', partnerName], ['mentor', 'Professora Emma']];
    const choices = card.choices.length ? `<div class="scene-choices">${card.choices.map(buildChoiceHTML).join('')}
      ${card.choices.length < MAX_CHOICES ? '<button type="button" class="scene-mini-btn" data-action="add-choice">+ escolha</button>' : ''}</div>` : '';
    return `<article class="scene-card" data-index="${index}">
      <header><strong>Fala ${index + 1}</strong>
        <select data-key="speaker" aria-label="Quem fala">${optionsHTML(speakers, card.speaker)}</select>
        <select data-key="expression" aria-label="Expressão">${optionsHTML(EXPRESSIONS, card.expression)}</select>
        <span class="scene-card-tools"><button type="button" class="scene-mini-btn" data-action="up" aria-label="Subir">▲</button><button type="button" class="scene-mini-btn" data-action="down" aria-label="Descer">▼</button><button type="button" class="scene-mini-btn" data-action="delete" aria-label="Apagar fala">🗑</button></span></header>
      <textarea data-key="text" rows="2" maxlength="260" placeholder="O que o personagem diz...">${esc(card.text)}</textarea>
      <label class="scene-choice-toggle"><input type="checkbox" data-key="has-choices" ${card.choices.length ? 'checked' : ''}> Pergunta com escolhas para a aluna</label>${choices}</article>`;
  }

  function renderSceneEditor() {
    const host = byId('scene-editor');
    if (!host) return;
    host.innerHTML = `<div class="scene-cards">${cards.map(buildCardHTML).join('')}</div>
      <button type="button" class="btn-auto-dialog" data-action="add-card" ${cards.length >= MAX_CARDS ? 'disabled' : ''}>+ Adicionar fala</button>`;
  }

  function readField(card, target) {
    const key = target.dataset.key, choiceEl = target.closest('.scene-choice');
    if (choiceEl) {
      const choice = card.choices[Number(choiceEl.dataset.choice)];
      if (key === 'choice-text') choice.text = target.value;
      else if (key === 'choice-hypothesis') choice.hypothesis = target.value;
    } else if (['speaker', 'expression', 'text'].includes(key)) card[key] = target.value;
  }

  function handleEditorInput(event) {
    const cardEl = event.target.closest('.scene-card');
    if (!cardEl || !event.target.dataset.key) return;
    const card = cards[Number(cardEl.dataset.index)];
    if (event.target.dataset.key === 'has-choices') {
      card.choices = event.target.checked ? [{ text: '', hypothesis: '' }, { text: '', hypothesis: '' }] : [];
      return renderSceneEditor();
    }
    readField(card, event.target);
  }

  function moveCard(index, offset) {
    const target = index + offset;
    if (target < 0 || target >= cards.length) return;
    [cards[index], cards[target]] = [cards[target], cards[index]];
  }

  function handleEditorClick(event) {
    const button = event.target.closest('[data-action]');
    if (!button) return;
    const cardEl = button.closest('.scene-card'), index = cardEl ? Number(cardEl.dataset.index) : -1, action = button.dataset.action;
    if (action === 'add-card' && cards.length < MAX_CARDS) cards.push(blankCard(cards.length % 2 ? 'mentor' : 'partner'));
    else if (action === 'delete') cards.splice(index, 1);
    else if (action === 'up' || action === 'down') moveCard(index, action === 'up' ? -1 : 1);
    else if (action === 'add-choice') cards[index].choices.push({ text: '', hypothesis: '' });
    else if (action === 'remove-choice') cards[index].choices.splice(Number(button.closest('.scene-choice').dataset.choice), 1);
    renderSceneEditor();
  }

  function loadModelScene(title) {
    cards = [
      { speaker: 'partner', expression: 'curiosa', text: `Professora Emma! Olhe só essa curiosidade sobre: "${title}"!`, choices: [] },
      { speaker: 'mentor', expression: 'alegre', text: 'Que pergunta incrível! O que a cientista acha?', choices: [
        { text: 'Acho que tem a ver com a luz.', hypothesis: 'Eu achava que era por causa da luz.' },
        { text: 'Acho que tem a ver com o movimento.', hypothesis: 'Eu achava que era por causa do movimento.' }] },
      { speaker: 'partner', expression: 'comemorando', text: 'Fantástico! Vamos investigar e anotar tudo no caderno?', choices: [] }
    ];
    renderSceneEditor();
  }

  function buildDialogNodes() {
    const partner = partnerId(), filled = cards.filter(card => card.text.trim());
    if (!filled.length) throw new Error('Escreva pelo menos uma fala na cena.');
    return filled.map((card, index) => {
      const node = { id: index + 1, autor: card.speaker === 'mentor' ? MENTOR_ID : partner, expressao: card.expression, texto: card.text.trim(), proximo: index + 1 < filled.length ? index + 2 : null };
      const choices = card.choices.filter(choice => choice.text.trim());
      if (card.choices.length && choices.length < 2) throw new Error(`A fala ${index + 1} precisa de pelo menos 2 escolhas.`);
      if (choices.length) {
        node.escolhas = choices.map(choice => ({ texto: choice.text.trim(), proximo: node.proximo, hipotese: choice.hypothesis.trim() || undefined }));
        node.proximo = null;
      }
      return node;
    });
  }

  function setupSceneEditor() {
    const host = byId('scene-editor');
    if (!host) return;
    host.addEventListener('input', handleEditorInput);
    host.addEventListener('change', handleEditorInput);
    host.addEventListener('click', handleEditorClick);
    byId('new-mission-partner')?.addEventListener('change', renderSceneEditor);
    cards = [blankCard('partner'), blankCard('mentor')];
    renderSceneEditor();
  }

  function resetSceneEditor() { cards = [blankCard('partner'), blankCard('mentor')]; renderSceneEditor(); }

  window.EscolaSceneEditor = { setupSceneEditor, renderSceneEditor, loadModelScene, buildDialogNodes, resetSceneEditor };
})();
