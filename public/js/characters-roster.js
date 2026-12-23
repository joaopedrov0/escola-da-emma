/**
 * Escola da Emma - Quem está na escola (window.EscolaCharactersRoster), na página Personagens.
 * Qualquer personagem pode sair, os embutidos também: remover só esconde (cartas e missões antigas
 * continuam com o nome e o desenho dele) e ele pode voltar. Quem faz o papel de mentora só sai depois
 * que os pais escolhem quem fica no lugar; o último personagem não sai. Tudo vai ao jogo pela
 * sincronização. Um personagem importado que saiu pode ser apagado de vez (some o pacote).
 */

(function () {
  'use strict';

  const CONFIRM_TIMEOUT_MS = 4000;
  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);
  let leavingMentorId = null;

  function buildCardBadgeHTML(meta) {
    return meta.id === window.EscolaSprites.getMentorId() ? '<span class="character-pack-origin is-mentor">Mentora</span>' : '';
  }

  function buildRemoveButtonHTML(meta) {
    const isLast = window.EscolaSprites.getActiveCharacters().length <= 1;
    return `<button type="button" class="character-pack-remove-btn" data-leave-character="${esc(meta.id)}" ${isLast ? 'disabled title="A escola precisa de pelo menos um personagem."' : ''}>Remover</button>`;
  }

  function buildRemovedCardHTML(meta) {
    const Sprites = window.EscolaSprites, imported = Sprites.isImportedCharacter(meta.id);
    const eraseButton = imported ? `<button type="button" class="character-pack-remove-btn" data-erase-character="${esc(meta.id)}">Apagar de vez</button>` : '';
    return `<article class="character-pack-card is-removed" style="--character-color:${esc(meta.color)};--character-bg:${esc(meta.bgAccent)}">
      <div class="character-pack-preview">${Sprites.getCharacterSVG(meta.id, meta.defaultExpression)}</div>
      <div class="character-pack-info"><strong>${esc(meta.emoji)} ${esc(meta.name)}</strong><span class="text-muted">Fora da escola</span></div>
      <button type="button" class="character-pack-letter-btn" data-restore-character="${esc(meta.id)}">Trazer de volta</button>${eraseButton}</article>`;
  }

  function renderRemovedList() {
    const section = byId('characters-removed'), Sprites = window.EscolaSprites;
    if (!section) return;
    const removed = Sprites.getAllCharacters().filter(meta => Sprites.isRemovedCharacter(meta.id));
    section.hidden = !removed.length;
    byId('characters-removed-list').innerHTML = removed.map(buildRemovedCardHTML).join('');
  }

  function armConfirmation(button, text) {
    const original = button.textContent;
    button.dataset.confirming = 'true';
    button.textContent = text;
    setTimeout(() => {
      if (!button.isConnected) return;
      delete button.dataset.confirming;
      button.textContent = original;
    }, CONFIRM_TIMEOUT_MS);
  }

  async function applyRosterChange(request, message) {
    const { applySchoolState, renderUI, showToast } = window.EscolaApp;
    try {
      const result = await request();
      if (result?.state) applySchoolState(result.state);
      renderUI();
      showToast(message);
    } catch (error) { showToast(`Não deu: ${error.message || error}`); }
  }

  function openMentorHandoff(characterId) {
    const Sprites = window.EscolaSprites;
    leavingMentorId = characterId;
    byId('mentor-handoff-name').textContent = Sprites.getCharacterMeta(characterId).name;
    byId('mentor-handoff-select').innerHTML = Sprites.getActiveCharacters().filter(meta => meta.id !== characterId)
      .map(meta => `<option value="${esc(meta.id)}">${esc(meta.name)}</option>`).join('');
    byId('modal-mentor-handoff').classList.add('active');
  }

  function confirmMentorHandoff() {
    const { API } = window.EscolaApp, Sprites = window.EscolaSprites, successorId = byId('mentor-handoff-select').value;
    const leaving = Sprites.getCharacterMeta(leavingMentorId).name, successor = Sprites.getCharacterMeta(successorId).name;
    byId('modal-mentor-handoff').classList.remove('active');
    applyRosterChange(() => API.removeCharacter(leavingMentorId, successorId), `${leaving} saiu da escola. ${successor} agora é a mentora.`);
  }

  function leaveFromButton(button) {
    const { API } = window.EscolaApp, Sprites = window.EscolaSprites, characterId = button.dataset.leaveCharacter;
    if (characterId === Sprites.getMentorId()) return openMentorHandoff(characterId);
    if (button.dataset.confirming !== 'true') return armConfirmation(button, 'Clique de novo para remover');
    applyRosterChange(() => API.removeCharacter(characterId), `${Sprites.getCharacterMeta(characterId).name} saiu da escola. Dá para trazer de volta aqui embaixo.`);
  }

  async function eraseFromButton(button) {
    const { API, loadCharacterPacks } = window.EscolaApp, characterId = button.dataset.eraseCharacter;
    if (button.dataset.confirming !== 'true') return armConfirmation(button, 'Clique de novo para apagar');
    applyRosterChange(async () => { await API.deleteCharacterPack(characterId); await loadCharacterPacks(); }, 'Personagem apagado.');
  }

  function handleRosterClick(event) {
    const leave = event.target.closest('[data-leave-character]'), restore = event.target.closest('[data-restore-character]'), erase = event.target.closest('[data-erase-character]');
    if (leave) leaveFromButton(leave);
    else if (restore) applyRosterChange(() => window.EscolaApp.API.restoreCharacter(restore.dataset.restoreCharacter), 'Voltou para a escola.');
    else if (erase) eraseFromButton(erase);
    return Boolean(leave || restore || erase);
  }

  function setupRosterListeners() {
    byId('characters-removed-list')?.addEventListener('click', handleRosterClick);
    byId('btn-mentor-handoff-confirm')?.addEventListener('click', confirmMentorHandoff);
    byId('btn-mentor-handoff-cancel')?.addEventListener('click', () => byId('modal-mentor-handoff').classList.remove('active'));
  }

  window.EscolaCharactersRoster = { buildCardBadgeHTML, buildRemoveButtonHTML, renderRemovedList, handleRosterClick, setupRosterListeners };
})();
