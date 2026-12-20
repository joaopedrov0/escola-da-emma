/**
 * Escola da Emma - Gestão de Pacotes de Personagem (página Personagens do app dos pais)
 * Exposição global: window.EscolaCharactersAdminStage = { renderCharactersAdminStage, setupCharactersAdminListeners }
 * Importação por pasta ou .zip só existe no aplicativo instalado (Tauri); no navegador a tela fica em modo leitura.
 */

(function () {
  'use strict';

  const REMOVE_CONFIRM_TIMEOUT_MS = 4000;

  function byId(id) { return document.getElementById(id); }

  function isInstalledApp() {
    return Boolean(window.__TAURI__?.core?.invoke);
  }

  function buildCharacterPackCardHTML(meta) {
    const Sprites = window.EscolaSprites, { escapeHtml } = window.EscolaApp;
    const imported = window.EscolaSprites.isImportedCharacter(meta.id);
    const removeButton = imported && isInstalledApp()
      ? `<button type="button" class="character-pack-remove-btn" data-remove-character="${escapeHtml(meta.id)}">Remover</button>`
      : '';
    return `
      <article class="character-pack-card" style="--character-color:${escapeHtml(meta.color)};--character-bg:${escapeHtml(meta.bgAccent)}">
        <div class="character-pack-preview">${Sprites.getCharacterSVG(meta.id, meta.defaultExpression)}</div>
        <div class="character-pack-info">
          <strong>${escapeHtml(meta.emoji)} ${escapeHtml(meta.name)}</strong>
          <span class="text-muted">${escapeHtml(meta.role)}</span>
          <span class="character-pack-origin ${imported ? 'is-imported' : 'is-builtin'}">${imported ? 'Importado' : 'Embutido'}</span>
        </div>
        <div class="character-pack-actions">
          <button type="button" class="character-pack-letter-btn" data-letter-character="${escapeHtml(meta.id)}">Escrever carta</button>
          <button type="button" class="character-pack-letter-btn" data-profile-character="${escapeHtml(meta.id)}">Perfil de carta</button>
        </div>
        ${removeButton}
      </article>`;
  }

  function renderCharacterPackList() {
    const list = byId('characters-pack-list');
    if (!list) return;
    list.innerHTML = window.EscolaSprites.getAllCharacters().map(buildCharacterPackCardHTML).join('');
  }

  function renderInstalledAppNotice() {
    const notice = byId('characters-browser-notice');
    if (notice) notice.style.display = isInstalledApp() ? 'none' : 'block';
    document.querySelectorAll('[data-import-character]').forEach(btn => { btn.disabled = !isInstalledApp(); });
  }

  function renderCharactersAdminStage() {
    renderInstalledAppNotice();
    renderCharacterPackList();
  }

  async function refreshCharacterPacks() {
    const { loadCharacterPacks, renderUI } = window.EscolaApp;
    await loadCharacterPacks();
    renderUI();
  }

  async function importCharacterPackFrom(kind) {
    const { API, showToast } = window.EscolaApp;
    const sourcePath = await API.pickCharacterPackSource(kind);
    if (!sourcePath) return;
    try {
      const pack = await API.importCharacterPack(sourcePath);
      await refreshCharacterPacks();
      showToast(`${pack.name} entrou para a escola.`);
    } catch (err) {
      showToast(`Pacote recusado: ${err.message}`);
    }
  }

  function armRemoveConfirmation(button) {
    button.dataset.confirming = 'true';
    button.textContent = 'Clique de novo para remover';
    setTimeout(() => {
      if (!button.isConnected) return;
      delete button.dataset.confirming;
      button.textContent = 'Remover';
    }, REMOVE_CONFIRM_TIMEOUT_MS);
  }

  async function removeCharacterPackFromButton(button) {
    if (button.dataset.confirming !== 'true') return armRemoveConfirmation(button);
    const { API, showToast } = window.EscolaApp;
    try {
      await API.deleteCharacterPack(button.dataset.removeCharacter);
      await refreshCharacterPacks();
      showToast('Personagem removido.');
    } catch (err) {
      showToast(`Não foi possível remover: ${err.message}`);
    }
  }

  function openLetterEditor(button, isProfile) {
    const characterId = isProfile ? button.dataset.profileCharacter : button.dataset.letterCharacter;
    window.EscolaCharacterLetterEditor.openEditorModal(window.EscolaSprites.getCharacterMeta(characterId), isProfile ? 'profile' : 'letter');
  }

  function setupCharactersAdminListeners() {
    document.querySelectorAll('[data-import-character]').forEach(btn => {
      btn.addEventListener('click', () => importCharacterPackFrom(btn.dataset.importCharacter));
    });
    byId('characters-pack-list')?.addEventListener('click', event => {
      const button = event.target.closest('[data-remove-character]'), letterBtn = event.target.closest('[data-letter-character]'), profileBtn = event.target.closest('[data-profile-character]');
      if (button) removeCharacterPackFromButton(button);
      else if (letterBtn || profileBtn) openLetterEditor(letterBtn || profileBtn, Boolean(profileBtn));
    });
  }

  window.EscolaCharactersAdminStage = { renderCharactersAdminStage, setupCharactersAdminListeners };
})();
