/**
 * ============================================================================
 * ESCOLA DA EMMA - QUADRO DE CORTIÇA COM POST-ITS E ALFINETES (corkboard-stage.js)
 * Notas coloridas, alfinetes 3D e foco com Zoom-in/Zoom-out via GSAP Flip
 * ============================================================================
 */

(function () {
  'use strict';

  const POSTIT_COLORS_KEY = 'escola_postit_colors';
  const PALETTE = ['yellow', 'pink', 'mint', 'sky'];
  const PIN_COLORS = ['red', 'blue', 'gold', 'green'];
  const TILTS = [-2.6, 1.8, -1.5, 2.4, -2.1, 1.2];
  const byId = (id) => document.getElementById(id);

  let selectedSwatchColor = 'yellow';
  let activeFocusedQuestion = null;
  let activeFocusedSourceEl = null;
  let isAnimatingNote = false;

  function getGsapTools() {
    const g = window.gsap || null;
    const f = window.Flip || null;
    if (g && f && !g._escolaFlipReady) {
      try { g.registerPlugin(f); g._escolaFlipReady = true; } catch (_) {}
    }
    return { gsap: g, Flip: f };
  }

  function loadSavedNoteColors() {
    try { return JSON.parse(localStorage.getItem(POSTIT_COLORS_KEY) || '{}'); }
    catch (_) { return {}; }
  }

  function saveNoteColor(questionId, color) {
    try {
      const map = loadSavedNoteColors();
      map[questionId] = color;
      localStorage.setItem(POSTIT_COLORS_KEY, JSON.stringify(map));
    } catch (_) {}
  }

  function getPostItVisualMeta(question, index) {
    const saved = loadSavedNoteColors();
    const hash = String(question.id || index).split('').reduce((a, c) => a + c.charCodeAt(0), 0);
    const color = saved[question.id] || PALETTE[hash % PALETTE.length];
    const pinColor = PIN_COLORS[hash % PIN_COLORS.length];
    const tilt = TILTS[(hash + index) % TILTS.length];
    return { color, pinColor, tilt };
  }

  function buildPostItHTML(question, index) {
    const { escapeHtml, formatDate } = window.EscolaApp;
    const { color, pinColor, tilt } = getPostItVisualMeta(question, index);
    const isConverted = question.status === 'transformada_em_missao';
    const text = question.questionText || question.texto || '';
    return `
      <article class="postit-note postit-${color}" data-question-id="${escapeHtml(question.id)}"
        data-color="${color}" data-pin="${pinColor}" data-tilt="${tilt}" style="--tilt:${tilt}deg;">
        <div class="pushpin-3d pin-${pinColor}"></div>
        <span class="postit-status-tag ${isConverted ? 'converted' : ''}">${isConverted ? '✨ Virou Missão!' : '📌 No Quadro'}</span>
        <p class="postit-body-text">"${escapeHtml(text)}"</p>
        <div class="postit-footer-row">
          <span class="postit-date-tag">${escapeHtml(formatDate(question.createdAt))}</span>
          <span class="postit-zoom-hint">🔍 Ampliar</span>
        </div>
        <div class="postit-corner-curl"></div>
      </article>`;
  }

  function renderCorkboardInContainer(containerId, emptyMsg, { pendingOnly = false } = {}) {
    const { State } = window.EscolaApp;
    const board = byId(containerId);
    if (!board) return;
    const questions = (State.questions || []).filter(q => !pendingOnly || q.status !== 'transformada_em_missao');
    if (!questions.length) {
      board.innerHTML = `<div class="corkboard-empty-note"><div class="pushpin-3d pin-gold"></div><p>${emptyMsg}</p></div>`;
      return;
    }
    const sorted = [...questions].sort((a, b) => new Date(b.createdAt || 0) - new Date(a.createdAt || 0));
    board.innerHTML = sorted.map((q, idx) => buildPostItHTML(q, idx)).join('');
    board.querySelectorAll('.postit-note').forEach(card => {
      card.addEventListener('click', () => {
        const qId = card.getAttribute('data-question-id');
        focusPostItNote(qId, card);
      });
    });
    if (pendingOnly) fitPostItsToRow(board);
  }

  function fitPostItsToRow(board) {
    board.querySelectorAll('.postit-more-chip').forEach(chip => chip.remove());
    const notes = [...board.querySelectorAll('.postit-note')];
    const limit = board.clientWidth - 96;
    if (!limit || notes.length === 0) return;
    let hidden = 0;
    notes.forEach(note => {
      note.hidden = false;
      if (note.offsetLeft + note.offsetWidth > limit) { note.hidden = true; hidden += 1; }
    });
    if (hidden) board.insertAdjacentHTML('beforeend', `<span class="postit-more-chip">+${hidden}</span>`);
  }

  function renderCorkboardNotes() {
    renderCorkboardInContainer('corkboard-notes-grid', 'Nenhuma curiosidade pendente. Prenda uma pergunta no mural!', { pendingOnly: true });
    renderCorkboardInContainer('parents-questions-list', 'Nenhuma pergunta presa no quadro ainda pela aluna.');
  }

  async function pinNewPostItQuestion(e) {
    e.preventDefault();
    const { State, API, Sound, showToast } = window.EscolaApp;
    const input = byId('input-question-text');
    const text = input?.value?.trim();
    if (!text) return;
    try {
      Sound.playStamp();
      const res = await API.createQuestion(text);
      if (res?.state?.questions) State.questions = res.state.questions;
      if (res?.question?.id) saveNoteColor(res.question.id, selectedSwatchColor);
      if (input) input.value = '';
      setComposerOpen(false);
      renderCorkboardNotes();
      animatePinnedPostItArrival(res?.question?.id);
      showToast('📌 Post-it preso no quadro da Professora Emma!');
    } catch (err) {
      console.error('Erro ao prender Post-it:', err);
      showToast('⚠️ Não foi possível prender o Post-it.');
    }
  }

  function animatePinnedPostItArrival(questionId) {
    const { gsap } = getGsapTools();
    if (!gsap || !questionId) return;
    const card = document.querySelector(`#corkboard-notes-grid .postit-note[data-question-id="${CSS.escape(questionId)}"]`);
    if (!card) return;
    const pin = card.querySelector('.pushpin-3d');
    gsap.fromTo(card, { scale: 1.25, y: -26, opacity: 0 }, { scale: 1, y: 0, opacity: 1, duration: 0.45, ease: 'back.out(1.6)' });
    if (pin) gsap.fromTo(pin, { y: -18, scale: 1.6 }, { y: 0, scale: 1, duration: 0.35, delay: 0.12, ease: 'bounce.out' });
  }

  function focusPostItNote(questionId, sourceEl) {
    if (isAnimatingNote) return;
    const { State, Sound, escapeHtml, formatDate } = window.EscolaApp;
    const q = (State.questions || []).find(item => item.id === questionId);
    if (!q) return;

    const overlay = byId('postit-focus-overlay'), card = byId('postit-focus-card');
    if (!overlay || !card) return;
    Sound.playClick();
    activeFocusedQuestion = q;
    activeFocusedSourceEl = sourceEl || null;

    const color = sourceEl?.getAttribute('data-color') || 'yellow';
    const pin = sourceEl?.getAttribute('data-pin') || 'red';
    const isConverted = q.status === 'transformada_em_missao';
    const role = window.EscolaAuthSession?.getActiveRole?.() || 'pesquisadora';
    const canConvert = role === 'pais' || role === 'admin';

    card.className = `postit-zoomed-card postit-${color}`;
    if (byId('focus-postit-pin')) byId('focus-postit-pin').className = `pushpin-3d pin-${pin}`;
    if (byId('focus-postit-status')) {
      byId('focus-postit-status').textContent = isConverted ? '✨ Virou Missão!' : '📌 No Quadro';
      byId('focus-postit-status').className = `postit-status-tag ${isConverted ? 'converted' : ''}`;
    }
    if (byId('focus-postit-date')) byId('focus-postit-date').textContent = formatDate(q.createdAt);
    if (byId('focus-postit-text')) byId('focus-postit-text').innerHTML = `"${escapeHtml(q.questionText || q.texto || '')}"`;
    if (byId('btn-convert-focused-postit')) byId('btn-convert-focused-postit').style.display = canConvert ? 'inline-flex' : 'none';

    runFocusZoomInAnimation(overlay, card, sourceEl);
  }

  function runFocusZoomInAnimation(overlay, card, sourceEl) {
    const { gsap, Flip } = getGsapTools();
    overlay.classList.add('active');
    if (!gsap || !Flip || !sourceEl) return;
    isAnimatingNote = true;
    sourceEl.style.opacity = '0';
    gsap.set(card, { clearProps: 'transform,opacity' });
    Flip.fit(card, sourceEl, { scale: true });
    gsap.to(card, {
      x: 0, y: 0, scaleX: 1, scaleY: 1, rotation: 0, duration: 0.46, ease: 'back.out(1.22)',
      onComplete: () => { isAnimatingNote = false; }
    });
    gsap.fromTo(overlay, { backgroundColor: 'rgba(15,23,42,0)' }, { backgroundColor: 'rgba(15,23,42,0.58)', duration: 0.3 });
  }

  function returnPostItToCorkboard() {
    if (isAnimatingNote) return;
    const { Sound } = window.EscolaApp;
    const overlay = byId('postit-focus-overlay'), card = byId('postit-focus-card');
    if (!overlay || !overlay.classList.contains('active')) return;
    Sound.playClick();

    const { gsap, Flip } = getGsapTools();
    const sourceEl = activeFocusedSourceEl;
    if (!gsap || !Flip || !sourceEl || !document.body.contains(sourceEl)) {
      if (sourceEl) sourceEl.style.opacity = '1';
      overlay.classList.remove('active');
      return;
    }

    isAnimatingNote = true;
    Flip.fit(card, sourceEl, {
      scale: true, duration: 0.36, ease: 'power2.inOut',
      onComplete: () => {
        sourceEl.style.opacity = '1';
        overlay.classList.remove('active');
        gsap.set(card, { clearProps: 'all' });
        const pin = sourceEl.querySelector('.pushpin-3d');
        if (pin) gsap.fromTo(pin, { y: -8, scale: 1.25 }, { y: 0, scale: 1, duration: 0.25, ease: 'bounce.out' });
        isAnimatingNote = false;
      }
    });
  }

  function convertFocusedPostItToMission() {
    if (!activeFocusedQuestion) return;
    const { navigateTo, showToast } = window.EscolaApp;
    const qText = activeFocusedQuestion.questionText || activeFocusedQuestion.texto || '';
    if (activeFocusedSourceEl) activeFocusedSourceEl.style.opacity = '1';
    byId('postit-focus-overlay')?.classList.remove('active');
    navigateTo('#/pais/creator');
    const titleInput = byId('new-mission-title');
    if (titleInput) {
      titleInput.value = qText;
      titleInput.focus();
      window.EscolaEncyclopediaStage?.generateModelDialog?.();
      showToast('Post-it levado para o criador de missões! ✨');
    }
  }

  function applyComposerColor(color) {
    const form = byId('form-question');
    if (!form) return;
    PALETTE.forEach(name => form.classList.toggle('postit-' + name, name === color));
    form.dataset.color = color;
  }

  function setComposerOpen(isOpen) {
    const form = byId('form-question'), openButton = byId('btn-postit-new-open'), { gsap } = getGsapTools();
    if (!form || !openButton) return;
    form.hidden = !isOpen;
    openButton.style.visibility = isOpen ? 'hidden' : '';
    if (!isOpen) return;
    if (gsap) gsap.fromTo(form, { scale: 0.7, rotation: -8, opacity: 0 }, { scale: 1, rotation: -1.2, opacity: 1, duration: 0.3, ease: 'back.out(1.7)' });
    window.EscolaApp.Sound.playPaperRustle('focus');
    byId('input-question-text')?.focus();
  }

  function setupComposerListeners() {
    byId('btn-postit-new-open')?.addEventListener('click', () => setComposerOpen(true));
    byId('btn-postit-cancel')?.addEventListener('click', () => { byId('form-question')?.reset(); setComposerOpen(false); });
    byId('input-question-text')?.addEventListener('keydown', event => {
      if (event.key === 'Enter' && !event.shiftKey) { event.preventDefault(); byId('form-question')?.requestSubmit(); }
    });
  }

  function setupCorkboardListeners() {
    setupComposerListeners();
    const { Sound } = window.EscolaApp;
    document.querySelectorAll('#postit-color-picker .postit-swatch').forEach(btn => {
      btn.addEventListener('click', () => {
        Sound.playClick();
        selectedSwatchColor = btn.getAttribute('data-color') || 'yellow';
        applyComposerColor(selectedSwatchColor);
        document.querySelectorAll('#postit-color-picker .postit-swatch').forEach(el => el.classList.toggle('selected', el === btn));
      });
    });
    byId('btn-close-postit-focus')?.addEventListener('click', returnPostItToCorkboard);
    byId('btn-convert-focused-postit')?.addEventListener('click', convertFocusedPostItToMission);
    byId('postit-focus-overlay')?.addEventListener('click', (e) => {
      if (e.target.id === 'postit-focus-overlay') returnPostItToCorkboard();
    });
    window.addEventListener('resize', () => { const board = byId('corkboard-notes-grid'); if (board) fitPostItsToRow(board); });
    window.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && byId('postit-focus-overlay')?.classList.contains('active')) returnPostItToCorkboard();
    });
  }

  window.EscolaCorkboardStage = {
    renderCorkboardNotes, pinNewPostItQuestion, focusPostItNote,
    returnPostItToCorkboard, setupCorkboardListeners
  };
})();
