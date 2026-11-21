/**
 * Escola da Emma - Editor de cartas dos personagens (window.EscolaCharacterLetterEditor)
 * Janela do admin com duas ações por personagem: escrever uma carta como o personagem e
 * editar o perfil de carta (assinatura, selo, brasão, tinta, letra e saudações).
 */
(function () {
  'use strict';

  const TEXT_FIELDS = [
    ['addressName', 'Como a carta chama o personagem'], ['greetingTo', 'Saudação ao escrever para ele'], ['replyGreeting', 'Saudação da resposta ({nome} = quem escreveu)'],
    ['closing', 'Despedida'], ['signature', 'Assinatura'], ['tagline', 'Frase do papel timbrado']
  ];
  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);

  function optionsHTML(entries, selected) {
    return entries.map(([key, label]) => `<option value="${esc(key)}" ${key === selected ? 'selected' : ''}>${esc(label)}</option>`).join('');
  }

  function buildProfileFormHTML(characterId) {
    const Catalog = window.EscolaLettersCatalog, Art = window.EscolaLettersArt, profile = Catalog.getCharacterLetterProfile(characterId);
    const texts = TEXT_FIELDS.map(([key, label]) => `<label class="form-group">${label}<input type="text" data-field="${key}" maxlength="80" value="${esc(profile[key])}"></label>`).join('');
    const emblems = Object.keys(Art.EMBLEMS).map(key => [key, key]);
    const inks = Object.entries(Catalog.INKS).map(([key, ink]) => [key, ink.label]);
    const fonts = Object.entries(Catalog.FONTS).map(([key, font]) => [key, font.label]);
    return `${texts}
      <label class="form-group">Brasão do papel<select data-field="crestEmblem">${optionsHTML(emblems, profile.crestEmblem)}</select></label>
      <label class="form-group">Emblema do selo<select data-field="sealEmblem">${optionsHTML(emblems, profile.sealEmblem)}</select></label>
      <label class="form-group">Cor do selo<input type="color" data-field="sealColor" value="${esc(profile.sealColor)}"></label>
      <label class="form-group">Tinta<select data-field="inkId">${optionsHTML(inks, profile.inkId)}</select></label>
      <label class="form-group">Letra<select data-field="fontId">${optionsHTML(fonts, profile.fontId)}</select></label>`;
  }

  function buildLetterFormHTML() {
    return `<label class="form-group">Assunto<input type="text" id="character-letter-subject" maxlength="60" placeholder="Uma carta para você"></label>
      <label class="form-group">Carta (sem saudação nem assinatura; a folha desenha)<textarea id="character-letter-body" rows="6" maxlength="900"></textarea></label>`;
  }

  function closeEditor() { byId('modal-character-letter')?.remove(); }

  function openEditorModal(meta, mode) {
    closeEditor();
    const title = mode === 'profile' ? `Perfil de carta: ${meta.name}` : `Carta de ${meta.name} para a Exploradora`;
    document.body.insertAdjacentHTML('beforeend', `<div class="modal-backdrop active" id="modal-character-letter">
      <div class="simple-modal-card character-letter-card" data-mode="${mode}" data-character="${esc(meta.id)}"><h3>${esc(title)}</h3>
        <div class="character-letter-form">${mode === 'profile' ? buildProfileFormHTML(meta.id) : buildLetterFormHTML()}</div>
        <div class="modal-actions"><button type="button" class="btn-side-mission" id="character-letter-cancel">Cancelar</button>
          <button type="button" class="btn-start-mission" id="character-letter-save">${mode === 'profile' ? 'Salvar perfil' : 'Enviar carta'}</button></div></div></div>`);
    byId('character-letter-cancel').addEventListener('click', closeEditor);
    byId('character-letter-save').addEventListener('click', saveFromModal);
  }

  async function saveFromModal() {
    const card = byId('modal-character-letter').querySelector('.character-letter-card'), { API, showToast, applySchoolState } = window.EscolaApp;
    const { mode, character } = card.dataset;
    try {
      const result = mode === 'profile'
        ? await API.saveCharacterLetterProfile(character, Object.fromEntries([...card.querySelectorAll('[data-field]')].map(field => [field.dataset.field, field.value.trim()])))
        : await API.createCharacterLetter({ fromCharacterId: character, subject: byId('character-letter-subject').value.trim(), bodyText: byId('character-letter-body').value.trim() });
      if (result?.state) applySchoolState(result.state);
      showToast(mode === 'profile' ? 'Perfil de carta salvo!' : 'A carta foi para a mesa da Exploradora!');
      closeEditor();
      window.EscolaLettersDesk?.refreshAfterDataChange?.();
    } catch (error) {
      showToast(typeof error === 'string' ? error : error?.message || 'Não foi possível salvar.');
    }
  }

  window.EscolaCharacterLetterEditor = { openEditorModal };
})();
