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

  let savedProfiles = null;

  function readProfileFields(card) {
    return Object.fromEntries([...card.querySelectorAll('[data-field]')].map(field => [field.dataset.field, field.value.trim()]));
  }

  function renderProfilePreview(card) {
    const { State } = window.EscolaApp, Sheets = window.EscolaLettersSheets, characterId = card.dataset.character;
    State.characterProfiles = [...savedProfiles.filter(item => item.id !== characterId), { id: characterId, letter: readProfileFields(card) }];
    const sample = { id: 'previa', toCharacterId: characterId, authorName: State.student.name || 'Emma', replyText: 'Que descoberta incrível! Continue investigando e me conte tudo na próxima carta.', repliedAt: new Date().toISOString() };
    const holder = byId('character-letter-preview');
    holder.innerHTML = Sheets.buildReplySheetHTML(sample);
    holder.querySelectorAll('.sheet').forEach(Sheets.fitSheetText);
  }

  function closeEditor() {
    if (savedProfiles) window.EscolaApp.State.characterProfiles = savedProfiles;
    savedProfiles = null;
    byId('modal-character-letter')?.remove();
  }

  function openEditorModal(meta, mode) {
    closeEditor();
    const title = mode === 'profile' ? `Perfil de carta: ${meta.name}` : `Carta de ${meta.name} para ela`;
    document.body.insertAdjacentHTML('beforeend', `<div class="modal-backdrop active" id="modal-character-letter">
      <div class="simple-modal-card character-letter-card" data-mode="${mode}" data-character="${esc(meta.id)}"><h3>${esc(title)}</h3>
        <div class="character-letter-body"><div class="character-letter-form">${mode === 'profile' ? buildProfileFormHTML(meta.id) : buildLetterFormHTML(meta.id)}</div>
          ${mode === 'profile' ? '<div class="character-letter-preview" id="character-letter-preview" aria-label="Pré-visualização da carta"></div>' : ''}</div>
        <div class="modal-actions"><button type="button" class="btn btn-quiet" id="character-letter-cancel">Cancelar</button>
          <button type="button" class="btn btn-primary" id="character-letter-save">${mode === 'profile' ? 'Salvar perfil' : 'Enviar carta'}</button></div></div></div>`);
    byId('character-letter-cancel').addEventListener('click', closeEditor);
    byId('character-letter-save').addEventListener('click', saveFromModal);
    if (mode === 'profile') startProfilePreview(byId('modal-character-letter').querySelector('.character-letter-card'));
  }

  function startProfilePreview(card) {
    savedProfiles = window.EscolaApp.State.characterProfiles || [];
    card.classList.add('is-wide');
    card.querySelector('.character-letter-form').addEventListener('input', () => renderProfilePreview(card));
    renderProfilePreview(card);
  }

  async function saveFromModal() {
    const card = byId('modal-character-letter').querySelector('.character-letter-card'), { API, showToast, applySchoolState, renderUI } = window.EscolaApp;
    const { mode, character } = card.dataset;
    try {
      const result = mode === 'profile'
        ? await API.saveCharacterLetterProfile(character, readProfileFields(card))
        : await API.createCharacterLetter({ fromCharacterId: character, subject: byId('character-letter-subject').value.trim(), bodyText: byId('character-letter-body').value.trim(),
          greetingText: byId('character-letter-greeting').value.trim(), closingText: byId('character-letter-closing').value.trim() });
      savedProfiles = null;
      if (result?.state) applySchoolState(result.state);
      showToast(mode === 'profile' ? 'Perfil de carta salvo.' : 'Carta enviada. Ela abre na caixa de correio da casa.');
      closeEditor();
      renderUI();
    } catch (error) {
      showToast(typeof error === 'string' ? error : error?.message || 'Não foi possível salvar.');
    }
  }

  window.EscolaCharacterLetterEditor = { openEditorModal };
})();
