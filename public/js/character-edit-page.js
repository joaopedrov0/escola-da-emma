/**
 * Escola da Emma - Tela Editar personagem (window.EscolaCharacterEditPage), dentro da página Personagens.
 * Cada personagem aberto tem um rascunho, que só vai ao banco em Salvar: sair da tela ou receber dados da
 * sincronização não apaga o que os pais escreveram; Cancelar joga fora. A folha ao lado mostra o rascunho.
 */
(function () {
  'use strict';

  const MAX_PICTURE_BYTES = 5 * 1024 * 1024;
  const PICTURE_TYPES = ['image/png', 'image/jpeg', 'image/webp'];
  const NEW_CHARACTER_COLOR = '#6b4a2e';
  const PREVIEW_CHARACTER_ID = 'personagem_novo';
  const SAMPLE_REPLY = 'Que descoberta incrível! Continue investigando e me conte tudo na próxima carta.';
  const LETTER_KEYS = ['addressName', 'tagline', 'crestEmblem', 'sealEmblem', 'sealColor', 'inkId', 'fontId', 'replyGreeting', 'closing', 'signature'];
  const REQUIRED_LETTER_TEXTS = { tagline: 'a frase embaixo do nome', replyGreeting: 'a saudação', closing: 'a despedida' };
  const byId = id => document.getElementById(id);

  /** Por id de personagem ('' = novo): { saved, draft }. */
  const openCharacters = new Map();
  let shownCharacterId = null;
  let isSaving = false;

  function readSavedCharacter(characterId) {
    const profile = window.EscolaLettersCatalog.getCharacterLetterProfile(characterId || PREVIEW_CHARACTER_ID);
    const letter = Object.fromEntries(LETTER_KEYS.map(key => [key, profile[key]]));
    const character = { id: characterId, pictureDataUrl: '', restoreOriginal: false, letter };
    if (!characterId) {
      Object.assign(letter, { addressName: '', signature: '', sealColor: NEW_CHARACTER_COLOR });
      return { ...character, name: '', role: '', color: NEW_CHARACTER_COLOR };
    }
    const { name, role, color } = window.EscolaSprites.getCharacterMeta(characterId);
    return { ...character, name, role, color };
  }

  const shownDraft = () => openCharacters.get(shownCharacterId).draft;
  const isSameCharacter = (a, b) => JSON.stringify(a) === JSON.stringify(b);

  function hasUnsavedChanges() {
    const { saved, draft } = openCharacters.get(shownCharacterId);
    return !isSameCharacter(saved, draft);
  }

  /** O que falta para salvar, em palavras, ou ''. */
  function findDraftProblem(draft) {
    const missing = [];
    if (!draft.name.trim()) missing.push('o nome');
    if (!draft.id && !draft.pictureDataUrl) missing.push('a imagem');
    Object.entries(REQUIRED_LETTER_TEXTS).forEach(([key, label]) => { if (!draft.letter[key].trim()) missing.push(label); });
    return missing.length ? `Falta ${missing.join(' e ')}` : '';
  }

  function renderSaveStatus() {
    const problem = findDraftProblem(shownDraft()), changed = hasUnsavedChanges();
    byId('character-edit-status').textContent = problem || (changed ? 'Mudanças não salvas' : '');
    byId('btn-character-save').disabled = isSaving || Boolean(problem) || !changed;
  }

  function buildPortraitHTML(draft) {
    const Sprites = window.EscolaSprites;
    if (draft.pictureDataUrl) return `<img src="${draft.pictureDataUrl}" alt="Imagem escolhida">`;
    if (!draft.id) return '<span class="character-portrait-empty" aria-hidden="true">+</span>';
    return draft.restoreOriginal ? Sprites.getBuiltinDrawing(draft.id) : Sprites.getCharacterSVG(draft.id, Sprites.getCharacterMeta(draft.id).defaultExpression);
  }

  /** O botão embaixo do retrato: desfaz a troca de agora ou, num embutido que já tem imagem, volta à original. */
  function describePictureBackButton(draft) {
    const Sprites = window.EscolaSprites;
    if (draft.id && draft.pictureDataUrl) return 'Voltar à imagem de antes';
    if (draft.restoreOriginal) return 'Ficar com a imagem de agora';
    return Sprites.isBuiltinCharacter(draft.id) && Sprites.isImportedCharacter(draft.id) ? 'Voltar à imagem original' : '';
  }

  function renderPicture() {
    const draft = shownDraft(), backLabel = describePictureBackButton(draft), Sprites = window.EscolaSprites;
    const changesFace = draft.id && Sprites.getCharacterExpressions(draft.id).length > 1;
    byId('character-edit-portrait').style.setProperty('--character-bg', draft.id ? Sprites.getCharacterMeta(draft.id).bgAccent : '');
    byId('character-edit-portrait').innerHTML = buildPortraitHTML(draft);
    byId('btn-character-picture').textContent = draft.id || draft.pictureDataUrl ? 'Trocar imagem' : 'Escolher imagem';
    byId('btn-character-picture-back').hidden = !backLabel;
    byId('btn-character-picture-back').textContent = backLabel;
    byId('character-picture-note').textContent = `PNG, JPG ou WebP, até 5 MB. ${changesFace
      ? 'Nas cenas, este personagem muda de expressão; com uma imagem nova, o rosto fica sempre igual.' : 'A imagem aparece no jogo do jeito que veio.'}`;
  }

  /** Desenha a folha com o rascunho no lugar do perfil salvo, só durante a montagem do HTML. */
  function renderLetterPreview() {
    const { State } = window.EscolaApp, Sheets = window.EscolaLettersSheets, draft = shownDraft();
    const characterId = draft.id || PREVIEW_CHARACTER_ID, savedProfiles = State.characterProfiles, holder = byId('character-letter-preview');
    State.characterProfiles = [...savedProfiles.filter(profile => profile.id !== characterId), { id: characterId, letter: draft.letter }];
    try {
      holder.innerHTML = Sheets.buildReplySheetHTML({ id: 'previa', toCharacterId: characterId, authorName: State.student.name, replyText: SAMPLE_REPLY });
    } finally {
      State.characterProfiles = savedProfiles;
    }
    holder.querySelector('.sheet-letterhead strong').textContent = draft.name || 'Nome';
    holder.querySelectorAll('.sheet').forEach(Sheets.fitSheetText);
  }

  /** O nome no correio e a assinatura acompanham o nome enquanto forem iguais a ele. */
  function followNameChange(draft, newName) {
    ['addressName', 'signature'].forEach(key => { if (draft.letter[key] === draft.name) draft.letter[key] = newName; });
    draft.name = newName;
    ['addressName', 'signature'].forEach(key => { byId('character-edit-form').querySelector(`[data-field="letter.${key}"]`).value = draft.letter[key]; });
  }

  function followColorChange(draft, newColor) {
    if (!draft.id && draft.letter.sealColor === draft.color) {
      draft.letter.sealColor = newColor;
      byId('character-edit-form').querySelector('[data-field="letter.sealColor"]').value = newColor;
    }
    draft.color = newColor;
  }

  function handleFieldInput(event) {
    const field = event.target.dataset.field, draft = shownDraft();
    if (!field) return;
    if (field === 'name') followNameChange(draft, event.target.value);
    else if (field === 'color') followColorChange(draft, event.target.value);
    else if (field === 'role') draft.role = event.target.value;
    else draft.letter[field.slice('letter.'.length)] = event.target.value;
    renderLetterPreview();
    renderSaveStatus();
  }

  function chooseLetterOption(button) {
    shownDraft().letter[button.dataset.choiceKey] = button.dataset.choiceValue;
    button.parentElement.querySelectorAll('[data-choice-key]').forEach(option => option.setAttribute('aria-pressed', String(option === button)));
    renderLetterPreview();
    renderSaveStatus();
  }

  function changeDraftPicture(changes) {
    Object.assign(shownDraft(), changes);
    renderPicture();
    renderSaveStatus();
  }

  function readChosenPicture(event) {
    const file = event.target.files[0], characterId = shownCharacterId;
    event.target.value = '';
    if (!file) return;
    if (!PICTURE_TYPES.includes(file.type)) return window.EscolaApp.showToast('A imagem precisa ser PNG, JPG ou WebP.');
    if (file.size > MAX_PICTURE_BYTES) return window.EscolaApp.showToast('A imagem passa de 5 MB.');
    const reader = new FileReader();
    reader.onload = () => { if (shownCharacterId === characterId) changeDraftPicture({ pictureDataUrl: String(reader.result), restoreOriginal: false }); };
    reader.readAsDataURL(file);
  }

  function goBackToPreviousPicture() {
    const draft = shownDraft();
    changeDraftPicture(draft.pictureDataUrl ? { pictureDataUrl: '' } : { restoreOriginal: !draft.restoreOriginal });
  }

  function closeEditPage() {
    openCharacters.delete(shownCharacterId);
    shownCharacterId = null;
    window.EscolaApp.navigateTo('personagens');
  }

  function buildSavePayload(draft) {
    const name = draft.name.trim(), letter = Object.fromEntries(LETTER_KEYS.map(key => [key, draft.letter[key].trim()]));
    ['addressName', 'signature'].forEach(key => { letter[key] = letter[key] || name; });
    return { id: draft.id, name, role: draft.role.trim(), color: draft.color, letter, pictureDataUrl: draft.pictureDataUrl, restoreOriginal: draft.restoreOriginal };
  }

  async function saveShownCharacter() {
    const { API, applySchoolState, loadCharacterPacks, showToast } = window.EscolaApp, payload = buildSavePayload(shownDraft());
    isSaving = true;
    renderSaveStatus();
    try {
      const result = await API.saveCharacter(payload);
      if (result?.state) applySchoolState(result.state);
      await loadCharacterPacks();
      const text = payload.id ? `Mudanças de ${payload.name} salvas. Elas vão para o jogo na próxima sincronização.`
        : `${payload.name} entrou para a escola e aparece no jogo depois da próxima sincronização.`;
      window.EscolaCharactersRoster.showListNotice({ text });
      isSaving = false;
      closeEditPage();
    } catch (error) {
      isSaving = false;
      renderSaveStatus();
      showToast(`Não deu para salvar: ${error.message || error}`);
    }
  }

  async function leaveSchool(button) {
    const Roster = window.EscolaCharactersRoster, characterId = shownCharacterId;
    if (!Roster.confirmOnButton(button, 'Clique de novo para tirar')) return;
    if (await Roster.removeCharacter(characterId)) closeEditPage();
  }

  function handleEditPageClick(event) {
    const button = event.target.closest('button');
    if (!button) return;
    if (button.dataset.choiceKey) return chooseLetterOption(button);
    const actions = {
      'btn-character-picture': () => byId('character-picture-file').click(), 'btn-character-picture-back': goBackToPreviousPicture,
      'btn-character-cancel': closeEditPage, 'btn-character-save': saveShownCharacter, 'btn-character-leave': () => leaveSchool(button)
    };
    actions[button.id]?.();
  }

  /** Chamada a cada renderUI: só remonta ao trocar de personagem ou se os dados salvos mudaram sem rascunho aberto. */
  function renderCharacterEditPage(characterId) {
    const saved = readSavedCharacter(characterId), opened = openCharacters.get(characterId);
    const hasDraft = opened && !isSameCharacter(opened.saved, opened.draft);
    if (shownCharacterId === characterId && opened && (hasDraft || isSameCharacter(opened.saved, saved))) return;
    if (!hasDraft) openCharacters.set(characterId, { saved, draft: structuredClone(saved) });
    if (shownCharacterId !== characterId) byId('character-edit').closest('.admin-main').scrollTop = 0;
    shownCharacterId = characterId;
    const { draft } = openCharacters.get(characterId);
    byId('character-edit').innerHTML = window.EscolaCharacterEditForm.buildEditPageHTML(draft, characterId ? `Editar ${saved.name}` : 'Novo personagem');
    renderPicture();
    renderLetterPreview();
    renderSaveStatus();
  }

  function setupCharacterEditPage() {
    const page = byId('character-edit');
    page.addEventListener('click', handleEditPageClick);
    page.addEventListener('input', handleFieldInput);
    page.addEventListener('change', event => { if (event.target.id === 'character-picture-file') readChosenPicture(event); });
  }

  window.EscolaCharacterEditPage = { renderCharacterEditPage, setupCharacterEditPage };
})();
