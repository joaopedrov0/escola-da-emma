/**
 * Escola da Emma - Carta de um personagem (window.EscolaCharacterLetterEditor)
 * Janela para os pais escreverem uma carta como um personagem, aberta na página Cartas e no cartão dele
 * na página Personagens. O papel, o selo e a letra vêm do perfil de carta, na tela Editar do personagem.
 */
(function () {
  'use strict';

  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);

  /** Carta nova do personagem: saudação e despedida já vêm do perfil dele e podem mudar só nesta carta. */
  function buildLetterFormHTML(characterId) {
    const { State } = window.EscolaApp, Sheets = window.EscolaLettersSheets;
    const profile = window.EscolaLettersCatalog.getCharacterLetterProfile(characterId);
    const frame = Sheets.getReplyFrame({ authorName: State.student?.name || 'Exploradora' }, profile);
    return `<label class="form-group">Assunto<input type="text" id="character-letter-subject" maxlength="60" placeholder="Uma carta para você"></label>
      <label class="form-group">Saudação<input type="text" id="character-letter-greeting" maxlength="120" value="${esc(frame.greeting)}"></label>
      <label class="form-group">Carta<textarea id="character-letter-body" rows="6" maxlength="900"></textarea></label>
      <label class="form-group">Despedida e assinatura<textarea id="character-letter-closing" rows="2" maxlength="200">${esc(frame.closing)}</textarea></label>`;
  }

  function closeEditor() {
    byId('modal-character-letter')?.remove();
  }

  function openEditorModal(meta) {
    closeEditor();
    document.body.insertAdjacentHTML('beforeend', `<div class="modal-backdrop active" id="modal-character-letter">
      <div class="simple-modal-card" data-character="${esc(meta.id)}"><h3>${esc(`Carta de ${meta.name} para ela`)}</h3>
        ${buildLetterFormHTML(meta.id)}
        <div class="modal-actions"><button type="button" class="btn btn-quiet" id="character-letter-cancel">Cancelar</button>
          <button type="button" class="btn btn-primary" id="character-letter-save">Enviar carta</button></div></div></div>`);
    byId('character-letter-cancel').addEventListener('click', closeEditor);
    byId('character-letter-save').addEventListener('click', () => sendCharacterLetter(meta.id));
  }

  async function sendCharacterLetter(characterId) {
    const { API, showToast, applySchoolState, renderUI } = window.EscolaApp;
    try {
      const result = await API.createCharacterLetter({ fromCharacterId: characterId, subject: byId('character-letter-subject').value.trim(), bodyText: byId('character-letter-body').value.trim(),
        greetingText: byId('character-letter-greeting').value.trim(), closingText: byId('character-letter-closing').value.trim() });
      if (result?.state) applySchoolState(result.state);
      showToast('Carta enviada. Ela abre na caixa de correio da casa.');
      closeEditor();
      renderUI();
    } catch (error) {
      showToast(error?.message || 'Não foi possível enviar a carta.');
    }
  }

  window.EscolaCharacterLetterEditor = { openEditorModal };
})();
