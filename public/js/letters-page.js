/**
 * Escola da Emma - Página Cartas do app dos pais (window.EscolaLettersPage)
 * Lista das cartas (as que esperam resposta primeiro) e a carta escolhida nas folhas de verdade: a dela no papel
 * que ela escolheu e a resposta no papel timbrado do personagem, onde os pais escrevem e enviam.
 */
(function () {
  'use strict';

  const byId = id => document.getElementById(id);
  const esc = value => window.EscolaApp.escapeHtml(value);
  const characterName = id => window.EscolaSprites.getCharacterMeta(id || 'professora_emma').name;
  const isWaitingReply = letter => letter.status !== 'respondida';
  let selectedLetterId = null;

  function sortedLetters() {
    const byDate = (a, b) => String(b.repliedAt || b.createdAt).localeCompare(String(a.repliedAt || a.createdAt));
    return [...window.EscolaApp.State.letters].sort((a, b) => (isWaitingReply(b) - isWaitingReply(a)) || byDate(a, b));
  }

  function describeLetter(letter) {
    const name = characterName(letter.fromCharacterId || letter.toCharacterId);
    if (letter.reportId) return { line: `${name}, sobre um relatório`, pill: ['is-done', 'Parecer'] };
    if (letter.direction === 'recebida') return { line: `De ${name} para ela`, pill: ['is-done', 'Enviada'] };
    return { line: `De ${letter.authorName || 'Emma'} para ${name}`, pill: isWaitingReply(letter) ? ['is-attention', 'Responder'] : ['is-done', 'Respondida'] };
  }

  function renderLettersList(letters) {
    byId('letters-list').innerHTML = letters.map(letter => {
      const { line, pill } = describeLetter(letter);
      return `<li><button type="button" class="admin-list-button ${letter.id === selectedLetterId ? 'active' : ''}" data-letter-id="${esc(letter.id)}">
        <strong>${esc(letter.subject || 'Sem assunto')}</strong><span class="text-muted">${esc(line)}</span><span class="status-pill ${pill[0]}">${pill[1]}</span></button></li>`;
    }).join('') || '<li class="admin-list-empty">Nenhuma carta ainda. Ela escreve na mesa da sala de escrita.</li>';
  }

  function buildLetterSheetsHTML(letter) {
    const Sheets = window.EscolaLettersSheets, hers = letter.direction === 'recebida' ? '' : Sheets.buildChildSheetHTML(letter);
    const writing = letter.direction !== 'recebida' && isWaitingReply(letter);
    return `<div class="letters-sheets">${hers}${Sheets.buildReplySheetHTML({ ...letter, toCharacterId: letter.toCharacterId || letter.fromCharacterId }, { writing })}</div>`;
  }

  function buildLetterNoteHTML(letter) {
    if (letter.reportId) return '<p class="admin-notice">Esta carta é o parecer de um relatório. Para mudar o texto, edite o parecer na página Relatórios.</p>';
    if (letter.direction !== 'recebida' && isWaitingReply(letter)) {
      return `<p class="text-muted">Escreva a resposta de ${esc(characterName(letter.toCharacterId))} na folha da direita. A saudação e a despedida já vêm do perfil dele; dá para mudar as duas só nesta carta.</p>
        <div class="admin-actions-row"><button type="button" class="btn btn-primary" data-send-reply="${esc(letter.id)}">Enviar resposta</button></div>`;
    }
    return '';
  }

  function renderLetterDetail(letter) {
    const detail = byId('letter-detail');
    detail.hidden = !letter;
    if (!letter) return;
    detail.innerHTML = `<header class="report-detail-header"><h3>${esc(letter.subject || 'Sem assunto')}</h3>
      <span class="text-muted">${esc(describeLetter(letter).line)} · ${esc(window.EscolaApp.formatDate(letter.createdAt))}</span></header>
      ${buildLetterNoteHTML(letter)}${buildLetterSheetsHTML(letter)}`;
    detail.querySelectorAll('.sheet').forEach(window.EscolaLettersSheets.fitSheetText);
  }

  function renderWriteCharacterOptions() {
    const select = byId('letters-write-character'), current = select.value;
    select.innerHTML = window.EscolaSprites.getActiveCharacters().map(meta => `<option value="${esc(meta.id)}">${esc(meta.name)}</option>`).join('');
    if (current) select.value = current;
  }

  function renderLettersPage() {
    const letters = sortedLetters();
    if (!letters.some(letter => letter.id === selectedLetterId)) selectedLetterId = letters[0]?.id || null;
    renderWriteCharacterOptions();
    renderLettersList(letters);
    renderLetterDetail(letters.find(letter => letter.id === selectedLetterId));
  }

  async function sendLetterReply(letterId) {
    const { API, applySchoolState, showToast, renderUI } = window.EscolaApp, replyText = byId('reply-body')?.value.trim();
    if (!replyText) return showToast('Escreva a resposta antes de enviar.');
    try {
      const frame = { greetingText: byId('reply-greeting')?.value.trim() ?? '', closingText: byId('reply-closing')?.value.trim() ?? '' };
      const result = await API.replyLetter(letterId, replyText, frame);
      if (result?.state) applySchoolState(result.state);
      renderUI();
      showToast('Resposta enviada. Ela abre a carta na caixa de correio da casa.');
    } catch (error) {
      showToast(error.message || 'Não foi possível enviar a resposta.');
    }
  }

  function setupLettersPage() {
    byId('letters-list').addEventListener('click', event => {
      const button = event.target.closest('[data-letter-id]');
      if (button) { selectedLetterId = button.dataset.letterId; renderLettersPage(); }
    });
    byId('letter-detail').addEventListener('click', event => {
      const send = event.target.closest('[data-send-reply]');
      if (send) sendLetterReply(send.dataset.sendReply);
    });
    byId('btn-letters-write').addEventListener('click', () => {
      window.EscolaCharacterLetterEditor.openEditorModal(window.EscolaSprites.getCharacterMeta(byId('letters-write-character').value), 'letter');
    });
  }

  window.EscolaLettersPage = { setupLettersPage, renderLettersPage };
})();
