/**
 * Escola da Emma - Quem está na escola (window.EscolaCharactersRoster), na página Personagens.
 * Os personagens fixos (com lugar próprio no jogo: a Professora Emma, mentora, e o Diego, da pizzaria)
 * não saem. Os outros podem sair pela tela Editar, os embutidos também: remover só esconde (cartas e
 * missões antigas continuam com o nome e o desenho) e o aviso da lista oferece desfazer. Um personagem
 * importado que saiu pode ser apagado de vez (some o pacote). Tudo vai ao jogo pela sincronização.
 */

(function () {
  'use strict';

  const CONFIRM_TIMEOUT_MS = 4000;
  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);
  let listNotice = null;

  function buildRemovedRowHTML(meta) {
    const Sprites = window.EscolaSprites;
    const eraseButton = Sprites.isImportedCharacter(meta.id) && !Sprites.isBuiltinCharacter(meta.id)
      ? `<button type="button" class="btn btn-danger" data-erase-character="${esc(meta.id)}">Apagar de vez</button>` : '';
    return `<li class="character-removed-row"><span class="character-portrait is-small" style="--character-bg:${esc(meta.bgAccent)}">${Sprites.getCharacterSVG(meta.id, meta.defaultExpression)}</span>
      <div class="character-removed-info"><strong>${esc(meta.name)}</strong><span class="text-muted">${esc(meta.role)}</span></div>
      <button type="button" class="btn" data-restore-character="${esc(meta.id)}">Trazer de volta</button>${eraseButton}</li>`;
  }

  function renderRemovedList() {
    const Sprites = window.EscolaSprites, removed = Sprites.getAllCharacters().filter(meta => Sprites.isRemovedCharacter(meta.id));
    byId('characters-removed').hidden = !removed.length;
    byId('characters-removed-list').innerHTML = removed.map(buildRemovedRowHTML).join('');
  }

  /** Aviso no alto da lista, com um botão opcional: { text, buttonLabel, onButton }. */
  function showListNotice(notice) {
    listNotice = notice;
    renderListNotice();
  }

  function renderListNotice() {
    byId('characters-notice').hidden = !listNotice;
    byId('characters-notice-text').textContent = listNotice?.text || '';
    byId('btn-characters-notice').hidden = !listNotice?.buttonLabel;
    byId('btn-characters-notice').textContent = listNotice?.buttonLabel || '';
  }

  /** Primeiro clique pede confirmação no próprio botão; devolve true no segundo. */
  function confirmOnButton(button, question) {
    if (button.dataset.confirming === 'true') return true;
    const original = button.textContent;
    button.dataset.confirming = 'true';
    button.textContent = question;
    setTimeout(() => {
      if (!button.isConnected) return;
      delete button.dataset.confirming;
      button.textContent = original;
    }, CONFIRM_TIMEOUT_MS);
    return false;
  }

  async function applyRosterChange(request, notice) {
    const { applySchoolState, renderUI, showToast } = window.EscolaApp;
    try {
      const result = await request();
      if (result?.state) applySchoolState(result.state);
      listNotice = notice;
      renderUI();
      return true;
    } catch (error) {
      showToast(`Não deu: ${error.message || error}`);
      return false;
    }
  }

  function restoreCharacter(characterId) {
    const name = window.EscolaSprites.getCharacterMeta(characterId).name;
    return applyRosterChange(() => window.EscolaApp.API.restoreCharacter(characterId), { text: `${name} voltou para a escola.` });
  }

  function removeCharacter(characterId) {
    const name = window.EscolaSprites.getCharacterMeta(characterId).name;
    return applyRosterChange(() => window.EscolaApp.API.removeCharacter(characterId),
      { text: `${name} saiu da escola.`, buttonLabel: 'Desfazer', onButton: () => restoreCharacter(characterId) });
  }

  function eraseCharacter(characterId) {
    const { API, loadCharacterPacks } = window.EscolaApp, name = window.EscolaSprites.getCharacterMeta(characterId).name;
    return applyRosterChange(async () => { await API.deleteCharacterPack(characterId); await loadCharacterPacks(); }, { text: `O personagem ${name} foi apagado de vez.` });
  }

  function handleRemovedListClick(event) {
    const restore = event.target.closest('[data-restore-character]'), erase = event.target.closest('[data-erase-character]');
    if (restore) restoreCharacter(restore.dataset.restoreCharacter);
    else if (erase && confirmOnButton(erase, 'Clique de novo para apagar')) eraseCharacter(erase.dataset.eraseCharacter);
  }

  function setupRosterListeners() {
    byId('characters-removed-list').addEventListener('click', handleRemovedListClick);
    byId('btn-characters-notice').addEventListener('click', () => listNotice?.onButton());
  }

  window.EscolaCharactersRoster = { renderRemovedList, renderListNotice, showListNotice, confirmOnButton, removeCharacter, setupRosterListeners };
})();
