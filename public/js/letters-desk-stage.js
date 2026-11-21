/**
 * Escola da Emma - Mesa do Correio (window.EscolaLettersDesk)
 * Monta a cena (placa e mesa de madeira), distribui os envelopes com paginação
 * e alterna entre a mesa e a escrita de cartas. Nunca gera rolagem.
 */

(function () {
  'use strict';

  const PAGE_SIZE = 6;
  const COLUMNS = 3;
  let currentPage = 0, currentMode = 'mesa', sceneBuilt = false;

  const byId = id => document.getElementById(id);
  const getRole = () => window.EscolaAuthSession?.getActiveRole?.() || 'pesquisadora';
  const getLetters = () => window.EscolaApp.State.letters || [];

  function buildSceneHTML() {
    return `<div class="mail-scene" id="mail-scene">
      <div class="mail-vignette" aria-hidden="true"></div>
      <header class="mail-plaque"><h2>Correio da Professora Emma</h2><p id="mail-subtitle"></p>
        <div class="mail-modes" role="tablist" aria-label="Modo do correio">
          <button type="button" class="mail-mode is-active" data-mode="mesa" role="tab">Mesa</button>
          <button type="button" class="mail-mode" data-mode="escrever" role="tab" id="mail-mode-write">Escrever carta</button>
        </div></header>
      <div class="mail-table" id="mail-table"></div>
      <nav class="mail-pager" id="mail-pager" aria-label="Páginas da mesa"><button type="button" id="mail-prev" aria-label="Cartas mais novas">‹</button><span id="mail-page-label"></span><button type="button" id="mail-next" aria-label="Cartas mais antigas">›</button></nav>
      <div class="mail-compose" id="mail-compose" hidden></div>
      <div class="mail-reader" id="mail-reader" hidden></div></div>`;
  }

  function refreshHeaderTexts() {
    const role = getRole(), letters = getLetters(), waiting = letters.filter(letter => letter.status !== 'respondida').length;
    const badge = byId('badge-letters-count');
    if (badge) badge.textContent = role === 'admin' ? `${waiting} nova${waiting === 1 ? '' : 's'}` : String(letters.length);
    const subtitle = byId('mail-subtitle');
    if (subtitle) subtitle.textContent = role === 'admin' ? 'Toque num envelope para ler e responder.' : 'Toque num envelope para abrir. Respostas novas chegam com a etiqueta NOVA!';
    const writeButton = byId('mail-mode-write');
    if (writeButton) writeButton.style.display = role === 'pais' ? 'none' : 'inline-flex';
  }

  function buildSlotHTML(letter, index) {
    const { buildEnvelopeHTML, computeTableTilt, describeEnvelope } = window.EscolaLettersEnvelope, esc = window.EscolaApp.escapeHtml;
    const isNew = describeEnvelope(letter, getRole()).tag?.cls === 'is-new';
    return `<button type="button" class="env-slot ${isNew ? 'env-wiggle' : ''}" data-letter-id="${esc(letter.id)}" style="--tilt:${computeTableTilt(letter.id, index)}deg" aria-label="Abrir carta: ${esc(letter.subject || 'sem assunto')}">${buildEnvelopeHTML(letter, getRole())}</button>`;
  }

  function dealEnvelopesOntoTable(slots) {
    const gsap = window.gsap;
    if (!gsap || !slots.length) return;
    window.EscolaApp.Sound.playPaperRustle();
    gsap.from(slots, { y: -160, rotation: '+=16', opacity: 0, duration: 0.6, ease: 'bounce.out', stagger: 0.1, clearProps: 'opacity' });
  }

  function renderTable(animate) {
    const table = byId('mail-table'), letters = getLetters();
    if (!table) return;
    const pages = Math.max(1, Math.ceil(letters.length / PAGE_SIZE));
    currentPage = Math.min(currentPage, pages - 1);
    const visible = letters.slice(currentPage * PAGE_SIZE, (currentPage + 1) * PAGE_SIZE);
    table.style.setProperty('--rows', Math.max(1, Math.ceil(visible.length / COLUMNS)));
    table.style.setProperty('--cols', Math.min(COLUMNS, Math.max(1, visible.length)));
    table.innerHTML = visible.length
      ? visible.map(buildSlotHTML).join('')
      : `<div class="mail-empty"><p>A mesa está vazia. Que tal escrever a primeira carta?</p>${getRole() === 'pais' ? '' : '<button type="button" class="mail-button" id="mail-empty-write">Escrever carta</button>'}</div>`;
    byId('mail-pager').style.display = pages > 1 ? 'flex' : 'none';
    byId('mail-page-label').textContent = `${currentPage + 1} de ${pages}`;
    byId('mail-prev').disabled = currentPage === 0;
    byId('mail-next').disabled = currentPage >= pages - 1;
    if (animate) dealEnvelopesOntoTable([...table.querySelectorAll('.env-slot')]);
  }

  function setMode(mode) {
    if (window.EscolaLettersCompose?.isSending?.()) return;
    currentMode = mode === 'escrever' ? 'escrever' : 'mesa';
    document.querySelectorAll('.mail-mode').forEach(button => button.classList.toggle('is-active', button.dataset.mode === currentMode));
    const writing = currentMode === 'escrever';
    byId('mail-table').style.display = writing ? 'none' : 'grid';
    byId('mail-pager').style.display = writing ? 'none' : byId('mail-pager').style.display;
    const compose = byId('mail-compose');
    compose.hidden = !writing;
    if (writing) window.EscolaLettersCompose.show(compose);
    else renderTable(true);
  }

  function changePage(delta) {
    currentPage += delta;
    window.EscolaApp.Sound.playClick();
    renderTable(true);
  }

  function bindSceneListeners() {
    byId('mail-scene').addEventListener('click', event => {
      const modeButton = event.target.closest('.mail-mode');
      if (modeButton) { window.EscolaApp.Sound.playClick(); setMode(modeButton.dataset.mode); return; }
      if (event.target.closest('#mail-empty-write')) { setMode('escrever'); return; }
      const slot = event.target.closest('.env-slot');
      if (slot) window.EscolaLettersReader.open(slot.dataset.letterId, slot);
    });
    byId('mail-prev').addEventListener('click', () => changePage(-1));
    byId('mail-next').addEventListener('click', () => changePage(1));
  }

  function ensureScene() {
    if (sceneBuilt) return;
    window.EscolaLettersArt.applyLetterTextures();
    window.EscolaApp.Sound.preloadMailSounds();
    byId('screen-letters').innerHTML = buildSceneHTML();
    bindSceneListeners();
    sceneBuilt = true;
  }

  function render() {
    ensureScene();
    refreshHeaderTexts();
    if (currentMode === 'mesa') renderTable(true);
  }

  function refreshAfterDataChange() {
    refreshHeaderTexts();
    if (!sceneBuilt) return;
    if (currentMode === 'mesa') renderTable(false);
  }

  window.EscolaLettersDesk = { render, setMode, refreshAfterDataChange, getRole };
})();
