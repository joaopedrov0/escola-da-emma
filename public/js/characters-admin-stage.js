/**
 * Escola da Emma - Página Personagens do app dos pais (window.EscolaCharactersAdminStage)
 * A lista: um cartão por personagem com Editar e Escrever carta, Novo personagem, e Importar (pasta ou
 * .zip, só no aplicativo instalado). Editar abre a tela do personagem em `#/personagens/editar/<id>` e
 * Novo em `#/personagens/novo` (window.EscolaCharacterEditPage).
 */

(function () {
  'use strict';

  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);

  function isInstalledApp() {
    return Boolean(window.__TAURI__?.core?.invoke);
  }

  function buildCharacterCardHTML(meta) {
    const Sprites = window.EscolaSprites;
    const fixedTag = Sprites.isCanonicalCharacter(meta.id) ? '<span class="character-fixed-tag">Sempre na escola</span>' : '';
    return `<article class="character-card">
      <div class="character-card-head"><span class="character-portrait" style="--character-bg:${esc(meta.bgAccent)}">${Sprites.getCharacterSVG(meta.id, meta.defaultExpression)}</span>
        <div class="character-card-info"><h3>${esc(meta.name)}</h3><span class="text-muted">${esc(meta.role)}</span>${fixedTag}</div></div>
      <div class="character-card-actions"><a class="btn btn-primary" href="#/personagens/editar/${esc(meta.id)}" aria-label="Editar ${esc(meta.name)}">Editar</a>
        <button type="button" class="btn" data-letter-character="${esc(meta.id)}">Escrever carta</button></div></article>`;
  }

  /** Os que vêm com o app primeiro, sempre na mesma ordem: trocar a imagem não muda o cartão de lugar. */
  function listCardsInOrder() {
    const { getActiveCharacters, isBuiltinCharacter, listBuiltinIds } = window.EscolaSprites, builtinIds = listBuiltinIds();
    const active = getActiveCharacters(), imported = active.filter(meta => !isBuiltinCharacter(meta.id));
    return [...builtinIds.map(id => active.find(meta => meta.id === id)).filter(Boolean), ...imported];
  }

  function renderCharactersList() {
    const installed = isInstalledApp();
    byId('characters-browser-notice').style.display = installed ? 'none' : 'block';
    byId('characters-list').querySelectorAll('[data-import-character]').forEach(button => { button.disabled = !installed; });
    byId('characters-cards').innerHTML = listCardsInOrder().map(buildCharacterCardHTML).join('');
    window.EscolaCharactersRoster.renderRemovedList();
    window.EscolaCharactersRoster.renderListNotice();
  }

  /** `#/personagens/editar/<id>` ou `#/personagens/novo`; qualquer outra coisa é a lista. */
  function readEditRoute() {
    const [, action, characterId] = (window.location.hash || '').replace(/^#\//, '').split('/');
    if (action === 'novo') return { characterId: '' };
    const isKnown = window.EscolaSprites.getActiveCharacters().some(meta => meta.id === characterId);
    return action === 'editar' && isKnown ? { characterId } : null;
  }

  function renderCharactersAdminStage() {
    const editRoute = readEditRoute();
    byId('characters-list').hidden = Boolean(editRoute);
    byId('character-edit').hidden = !editRoute;
    if (editRoute) window.EscolaCharacterEditPage.renderCharacterEditPage(editRoute.characterId);
    else renderCharactersList();
  }

  function toggleImportMenu(isOpen) {
    byId('characters-import-menu').hidden = !isOpen;
    byId('btn-characters-import').setAttribute('aria-expanded', String(isOpen));
  }

  async function importCharacterPackFrom(kind) {
    const { API, showToast, loadCharacterPacks, renderUI, navigateTo } = window.EscolaApp;
    toggleImportMenu(false);
    const sourcePath = await API.pickCharacterPackSource(kind);
    if (!sourcePath) return;
    try {
      const pack = await API.importCharacterPack(sourcePath);
      await loadCharacterPacks();
      window.EscolaCharactersRoster.showListNotice({ text: `${pack.name} entrou para a escola.`, buttonLabel: 'Ver e editar', onButton: () => navigateTo(`personagens/editar/${pack.id}`) });
      renderUI();
    } catch (error) {
      showToast(`Pacote recusado: ${error.message}`);
    }
  }

  function setupImportMenu() {
    const helpModal = byId('modal-pack-help');
    byId('btn-characters-import').addEventListener('click', () => toggleImportMenu(byId('characters-import-menu').hidden));
    document.addEventListener('click', event => { if (!event.target.closest('.characters-import')) toggleImportMenu(false); });
    document.addEventListener('keydown', event => { if (event.key === 'Escape') toggleImportMenu(false); });
    document.querySelectorAll('[data-import-character]').forEach(button => {
      button.addEventListener('click', () => importCharacterPackFrom(button.dataset.importCharacter));
    });
    byId('btn-pack-help').addEventListener('click', () => { toggleImportMenu(false); helpModal.classList.add('active'); });
    byId('btn-close-pack-help').addEventListener('click', () => helpModal.classList.remove('active'));
  }

  function setupCharactersAdminListeners() {
    byId('characters-cards').addEventListener('click', event => {
      const letterButton = event.target.closest('[data-letter-character]');
      if (letterButton) window.EscolaCharacterLetterEditor.openEditorModal(window.EscolaSprites.getCharacterMeta(letterButton.dataset.letterCharacter));
    });
    byId('btn-character-new').addEventListener('click', () => window.EscolaApp.navigateTo('personagens/novo'));
    setupImportMenu();
    window.EscolaCharactersRoster.setupRosterListeners();
    window.EscolaCharacterEditPage.setupCharacterEditPage();
  }

  window.EscolaCharactersAdminStage = { renderCharactersAdminStage, setupCharactersAdminListeners };
})();
