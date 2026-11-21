/**
 * ============================================================================
 * ESCOLA DA EMMA - ESTÚDIO DE MINI-RELATÓRIO (studio-stage.js)
 * Scaffolding Cognitivo, Wizard Zero-Scroll, Canvas, Áudio e Celebração
 * ============================================================================
 */

(function () {
  'use strict';

  function openReportStudio(mission, step = 1) {
    const { State, switchTab } = window.EscolaApp;
    State.currentMission = mission;
    switchTab('studio');

    const titleEl = document.getElementById('studio-mission-title'), iconEl = document.getElementById('studio-mission-icon'), tipEl = document.getElementById('studio-investigation-tip');
    if (titleEl) titleEl.textContent = mission.title || mission.titulo;
    if (iconEl) iconEl.textContent = mission.icone || '🔬';
    if (tipEl) tipEl.textContent = mission.dicaInvestigacao || 'Observe bem os detalhes e anote suas descobertas!';

    const inputHypo = document.getElementById('studio-input-hypothesis');
    if (inputHypo) inputHypo.value = State.dialog.chosenHypothesis || '';

    const starters = mission.sentenceStarters || [
      'Professora Emma, eu descobri que...', 'Quando observei de perto, notei que...',
      'O que mais me chamou atenção foi...', 'Agora eu sei com certeza que...'
    ];
    renderSentenceStarters(starters);

    const inputDisc = document.getElementById('studio-input-discovery');
    if (inputDisc) inputDisc.value = '';

    resetAudioRecorderUI();
    resetPhotoUI();
    clearDrawingCanvas();
    setStudioStep(step);
  }

  function setStudioStep(stepNumber) {
    const { State } = window.EscolaApp;
    const step = Math.max(1, Math.min(4, Number(stepNumber) || 1));
    State.studioStep = step;

    const missionId = State.currentMission?.id;
    if (missionId && window.location.hash !== `#/estudio/${missionId}/passo/${step}`) {
      if (window.history?.replaceState) window.history.replaceState(null, '', `#/estudio/${missionId}/passo/${step}`);
      else window.location.hash = `#/estudio/${missionId}/passo/${step}`;
    }

    document.querySelectorAll('.studio-step-block').forEach((block, idx) => {
      const blockStep = parseInt(block.getAttribute('data-step') || String(idx + 1), 10);
      const isActive = (blockStep === step);
      block.classList.toggle('active-step', isActive);
      block.style.display = isActive ? 'flex' : 'none';
    });

    document.querySelectorAll('.wizard-step-pill').forEach((pill, idx) => {
      const pillStep = parseInt(pill.getAttribute('data-step') || String(idx + 1), 10);
      pill.classList.toggle('active', pillStep === step);
    });

    const counter = document.getElementById('studio-step-counter');
    if (counter) counter.textContent = `Passo ${step} de 4`;
    updateStudioNavButtons(step);
  }

  function updateStudioNavButtons(step) {
    const btnPrev = document.getElementById('btn-studio-prev-step');
    const btnNext = document.getElementById('btn-studio-next-step');
    const btnSubmit = document.getElementById('btn-submit-report');
    if (btnPrev) {
      btnPrev.style.display = (step === 1) ? 'none' : 'inline-flex';
      btnPrev.style.visibility = (step === 1) ? 'hidden' : 'visible';
    }
    if (btnNext) btnNext.style.display = (step === 4) ? 'none' : 'inline-flex';
    if (btnSubmit) btnSubmit.style.display = (step === 4) ? 'inline-flex' : 'none';
  }

  function validateStudioStep(fromStep) {
    const { State, showToast } = window.EscolaApp;
    if (fromStep === 2) {
      const disc = document.getElementById('studio-input-discovery')?.value?.trim();
      if (!disc && !State.studio.audioDataUrl) {
        showToast('Escreva sua descoberta ou grave sua voz antes de continuar! 🔬');
        return false;
      }
    }
    return true;
  }

  function setupStudioWizardListeners() {
    const { State, Sound } = window.EscolaApp;
    document.getElementById('btn-studio-prev-step')?.addEventListener('click', () => {
      if (State.studioStep > 1) { Sound.playClick(); setStudioStep(State.studioStep - 1); }
    });
    document.getElementById('btn-studio-next-step')?.addEventListener('click', () => {
      if (!validateStudioStep(State.studioStep)) return;
      if (State.studioStep < 4) { Sound.playClick(); setStudioStep(State.studioStep + 1); }
    });
    document.querySelectorAll('.wizard-step-pill').forEach((pill, idx) => {
      pill.addEventListener('click', () => {
        const target = parseInt(pill.getAttribute('data-step') || String(idx + 1), 10);
        if (target > State.studioStep && !validateStudioStep(State.studioStep)) return;
        Sound.playClick();
        setStudioStep(target);
      });
    });
  }

  function renderSentenceStarters(starters) {
    const { Sound, escapeHtml } = window.EscolaApp;
    const container = document.getElementById('studio-sentence-starters');
    if (!container) return;

    container.innerHTML = starters.map(s => `
      <button class="starter-chip-btn" type="button" data-text="${escapeHtml(s)}">✏️ ${escapeHtml(s)}</button>
    `).join('');

    container.querySelectorAll('.starter-chip-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        Sound.playClick();
        const text = btn.getAttribute('data-text');
        const area = document.getElementById('studio-input-discovery');
        if (area) {
          area.value = area.value.trim().length > 0 ? area.value + ' ' + text : text;
          area.focus();
        }
      });
    });
  }

  function getCanvasCoords(e, canvasEl) {
    const rect = canvasEl.getBoundingClientRect();
    const scaleX = canvasEl.width / rect.width, scaleY = canvasEl.height / rect.height;
    let clientX = e.clientX, clientY = e.clientY;
    if (e.touches && e.touches.length > 0) {
      clientX = e.touches[0].clientX; clientY = e.touches[0].clientY;
    }
    return { x: (clientX - rect.left) * scaleX, y: (clientY - rect.top) * scaleY };
  }

  function clearDrawingCanvas() {
    const canvasEl = document.getElementById('studio-drawing-canvas');
    if (!canvasEl) return;
    const ctx = canvasEl.getContext('2d');
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, canvasEl.width, canvasEl.height);
  }

  function handleDrawPoint(e, canvasEl, canvasCtx) {
    const { State } = window.EscolaApp;
    const coords = getCanvasCoords(e, canvasEl);
    canvasCtx.beginPath();
    canvasCtx.arc(coords.x, coords.y, State.studio.brushSize / 2, 0, Math.PI * 2);
    canvasCtx.fillStyle = State.studio.brushColor;
    canvasCtx.fill();
    State.studio.lastX = coords.x;
    State.studio.lastY = coords.y;
  }

  function handleDrawLine(e, canvasEl, canvasCtx) {
    const { State } = window.EscolaApp;
    const coords = getCanvasCoords(e, canvasEl);
    canvasCtx.beginPath();
    canvasCtx.moveTo(State.studio.lastX, State.studio.lastY);
    canvasCtx.lineTo(coords.x, coords.y);
    canvasCtx.strokeStyle = State.studio.brushColor;
    canvasCtx.lineWidth = State.studio.brushSize;
    canvasCtx.lineCap = 'round';
    canvasCtx.lineJoin = 'round';
    canvasCtx.stroke();
    State.studio.lastX = coords.x;
    State.studio.lastY = coords.y;
  }

  function setupDrawingCanvas() {
    const canvasEl = document.getElementById('studio-drawing-canvas');
    if (!canvasEl) return;
    const canvasCtx = canvasEl.getContext('2d');
    const { State } = window.EscolaApp;
    clearDrawingCanvas();

    const start = (e) => { e.preventDefault(); State.studio.isDrawing = true; handleDrawPoint(e, canvasEl, canvasCtx); };
    const move = (e) => { if (!State.studio.isDrawing) return; e.preventDefault(); handleDrawLine(e, canvasEl, canvasCtx); };
    const stop = () => { if (State.studio.isDrawing) { State.studio.isDrawing = false; canvasCtx.closePath(); } };

    canvasEl.addEventListener('mousedown', start);
    canvasEl.addEventListener('mousemove', move);
    window.addEventListener('mouseup', stop);
    canvasEl.addEventListener('touchstart', start, { passive: false });
    canvasEl.addEventListener('touchmove', move, { passive: false });
    window.addEventListener('touchend', stop);
  }

  function setupColorPalette() {
    const palette = document.getElementById('canvas-colors');
    if (!palette) return;
    const { State, Sound } = window.EscolaApp;
    const colors = [
      { name: 'Vermelho', hex: '#ef4444' }, { name: 'Laranja', hex: '#f97316' }, { name: 'Amarelo', hex: '#eab308' },
      { name: 'Verde', hex: '#22c55e' }, { name: 'Azul Céu', hex: '#0ea5e9' }, { name: 'Roxo', hex: '#a855f7' },
      { name: 'Marrom', hex: '#78350f' }, { name: 'Preto', hex: '#0f172a' }, { name: 'Borracha', hex: '#ffffff' }
    ];

    palette.innerHTML = colors.map((c, i) => `
      <button type="button" class="color-swatch-btn ${i === 0 ? 'selected' : ''}" data-color="${c.hex}" title="${c.name}" style="background-color: ${c.hex};"></button>
    `).join('');

    palette.querySelectorAll('.color-swatch-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        Sound.playClick();
        palette.querySelectorAll('.color-swatch-btn').forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        State.studio.brushColor = btn.getAttribute('data-color');
      });
    });

    document.querySelectorAll('.brush-size-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        Sound.playClick();
        document.querySelectorAll('.brush-size-btn').forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        State.studio.brushSize = parseInt(btn.getAttribute('data-size'), 10) || 7;
      });
    });

    document.getElementById('btn-clear-canvas')?.addEventListener('click', () => { Sound.playClick(); clearDrawingCanvas(); });
  }

  function setupMediaRecorder(stream) {
    const { State } = window.EscolaApp;
    State.studio.audioStream = stream;
    State.studio.audioChunks = [];
    const recorder = new MediaRecorder(stream);
    State.studio.audioRecorder = recorder;
    recorder.ondataavailable = (e) => { if (e.data?.size > 0) State.studio.audioChunks.push(e.data); };
    recorder.onstop = () => {
      const blob = new Blob(State.studio.audioChunks, { type: 'audio/webm' });
      const reader = new FileReader();
      reader.onloadend = () => {
        State.studio.audioDataUrl = reader.result;
        const audioEl = document.getElementById('audio-preview-element');
        if (audioEl) { audioEl.src = reader.result; audioEl.style.display = 'block'; }
      };
      reader.readAsDataURL(blob);
      State.studio.audioStream?.getTracks().forEach(t => t.stop());
    };
    recorder.start();
    State.studio.isRecording = true;
  }

  async function startAudioRecording() {
    const { State, Sound, showToast } = window.EscolaApp;
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      setupMediaRecorder(stream);
      const btnRec = document.getElementById('btn-audio-record'), btnStop = document.getElementById('btn-audio-stop'), timerEl = document.getElementById('audio-timer'), btnReset = document.getElementById('btn-audio-reset');
      if (btnRec) { btnRec.style.display = 'none'; btnRec.classList.add('recording'); }
      if (btnStop) btnStop.style.display = 'inline-flex';
      if (timerEl) { timerEl.style.display = 'inline-flex'; timerEl.textContent = '⏱️ 00:00'; }
      if (btnReset) btnReset.style.display = 'none';
      State.studio.recordSeconds = 0;
      State.studio.recordTimer = setInterval(() => {
        State.studio.recordSeconds++;
        const m = String(Math.floor(State.studio.recordSeconds / 60)).padStart(2, '0');
        const s = String(State.studio.recordSeconds % 60).padStart(2, '0');
        if (timerEl) timerEl.textContent = `⏱️ ${m}:${s}`;
      }, 1000);
      Sound.playClick();
    } catch (err) {
      console.warn('Microfone não autorizado:', err);
      showToast('⚠️ Permissão de microfone necessária para gravar a voz.');
    }
  }

  function stopAudioRecording() {
    const { State, Sound, showToast } = window.EscolaApp;
    if (State.studio.audioRecorder && State.studio.isRecording) {
      State.studio.audioRecorder.stop();
      State.studio.isRecording = false;
      clearInterval(State.studio.recordTimer);
      const btnRec = document.getElementById('btn-audio-record'), btnStop = document.getElementById('btn-audio-stop'), btnReset = document.getElementById('btn-audio-reset');
      if (btnStop) btnStop.style.display = 'none';
      if (btnRec) { btnRec.style.display = 'none'; btnRec.classList.remove('recording'); }
      if (btnReset) btnReset.style.display = 'inline-flex';
      Sound.playClick();
      showToast('Gravação concluída! Você pode ouvir sua voz! 🎙️');
    }
  }

  function resetAudioRecorderUI() {
    const { State } = window.EscolaApp;
    if (State.studio.isRecording) stopAudioRecording();
    State.studio.audioDataUrl = null;
    State.studio.audioChunks = [];
    const btnRec = document.getElementById('btn-audio-record'), btnStop = document.getElementById('btn-audio-stop');
    const timerEl = document.getElementById('audio-timer'), audioEl = document.getElementById('audio-preview-element'), btnReset = document.getElementById('btn-audio-reset');
    if (btnRec) btnRec.style.display = 'inline-flex';
    if (btnStop) btnStop.style.display = 'none';
    if (timerEl) timerEl.style.display = 'none';
    if (audioEl) { audioEl.style.display = 'none'; audioEl.src = ''; }
    if (btnReset) btnReset.style.display = 'none';
  }

  function resetPhotoUI() {
    const { State } = window.EscolaApp;
    State.studio.photoDataUrl = null;
    const fileInput = document.getElementById('input-photo-file'), previewImg = document.getElementById('photo-preview-img'), btnRemove = document.getElementById('btn-remove-photo');
    if (fileInput) fileInput.value = '';
    if (previewImg) { previewImg.style.display = 'none'; previewImg.src = ''; }
    if (btnRemove) btnRemove.style.display = 'none';
  }

  function openCelebrationModal(report, newlyUnlockedBadges) {
    const { Sprites, escapeHtml } = window.EscolaApp;
    const emmaVisual = document.getElementById('celebration-emma-avatar'), feedbackText = document.getElementById('celebration-feedback-text'), badgesShowcase = document.getElementById('celebration-badges-showcase');
    if (emmaVisual) emmaVisual.innerHTML = Sprites.getCharacterSVG('professora_emma', 'comemorando');
    if (feedbackText && report?.emmaFeedback) feedbackText.textContent = report.emmaFeedback.text || report.emmaFeedback;
    if (badgesShowcase) {
      badgesShowcase.innerHTML = (Array.isArray(newlyUnlockedBadges) && newlyUnlockedBadges.length > 0)
        ? newlyUnlockedBadges.map(b => `<div style="background:#fef3c7;border:2px solid #f59e0b;border-radius:12px;padding:10px 14px;font-weight:800;color:#b45309;">${b.icon || '🏅'} Nova Medalha: ${escapeHtml(b.title || '')}!</div>`).join('')
        : '';
    }
    document.getElementById('modal-celebration')?.classList.add('active');
  }

  async function submitMissionReport() {
    const { State, API, Sound, showToast, renderUI } = window.EscolaApp;
    const mission = State.currentMission;
    if (!mission) return;

    const hypothesis = document.getElementById('studio-input-hypothesis')?.value?.trim() || '';
    const discovery = document.getElementById('studio-input-discovery')?.value?.trim() || '';
    const canvasEl = document.getElementById('studio-drawing-canvas');

    if (!discovery && !State.studio.audioDataUrl) {
      showToast('⚠️ Por favor, escreva ou grave a sua descoberta antes de entregar!');
      setStudioStep(2);
      return;
    }

    let finalImageDataUrl = null;
    if (State.studio.activeTabIllus === 'photo' && State.studio.photoDataUrl) finalImageDataUrl = State.studio.photoDataUrl;
    else if (canvasEl) finalImageDataUrl = canvasEl.toDataURL('image/png');

    const payload = {
      missionId: mission.id, missionTitle: mission.title || mission.titulo,
      category: mission.categoria || mission.category || 'natureza',
      categoryNome: mission.categoriaNome || mission.categoryNome || 'Ciência',
      icone: mission.icone || '🔬', hypothesis, discoveryText: discovery,
      audioDataUrl: State.studio.audioDataUrl, imageDataUrl: finalImageDataUrl
    };

    try {
      Sound.playClick();
      const res = await API.createReport(payload);
      if (res?.state?.reports) State.reports = res.state.reports;
      if (res?.state?.badges) State.badges = res.state.badges;
      else if (res?.report) State.reports.push(res.report);
      Sound.playCelebration();
      launchCelebrationConfetti();
      openCelebrationModal(res?.report, res?.newlyUnlockedBadges);
      renderUI();
    } catch (err) {
      console.error('Erro ao enviar relatório:', err);
      showToast('⚠️ Ocorreu um erro ao salvar o relatório. Tente novamente.');
    }
  }

  function createConfettiParticles(width, height, count = 90) {
    const colors = ['#6366f1', '#ec4899', '#f59e0b', '#10b981', '#06b6d4', '#eab308'];
    return Array.from({ length: count }, () => ({
      x: width / 2, y: height / 2, r: Math.random() * 6 + 4,
      color: colors[Math.floor(Math.random() * colors.length)],
      tilt: Math.floor(Math.random() * 10) - 10,
      tiltAngleInc: (Math.random() * 0.07) + 0.05, tiltAngle: 0,
      vx: (Math.random() - 0.5) * 18, vy: (Math.random() - 0.7) * 22
    }));
  }

  function launchCelebrationConfetti() {
    const canvas = document.getElementById('confetti-canvas');
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    canvas.width = window.innerWidth;
    canvas.height = window.innerHeight;
    const particles = createConfettiParticles(canvas.width, canvas.height);
    let frame = 0;

    function renderConfetti() {
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      frame++;
      particles.forEach(p => {
        p.tiltAngle += p.tiltAngleInc; p.x += p.vx; p.y += p.vy;
        p.vy += 0.45; p.vx *= 0.98;
        ctx.beginPath();
        ctx.lineWidth = p.r; ctx.strokeStyle = p.color;
        ctx.moveTo(p.x + p.tilt + p.r / 4, p.y);
        ctx.lineTo(p.x + p.tilt, p.y + p.tilt + p.r / 4);
        ctx.stroke();
      });
      if (frame < 180) requestAnimationFrame(renderConfetti);
      else ctx.clearRect(0, 0, canvas.width, canvas.height);
    }
    renderConfetti();
  }

  window.EscolaStudioStage = {
    openReportStudio,
    setStudioStep,
    setupStudioWizardListeners,
    setupDrawingCanvas,
    setupColorPalette,
    startAudioRecording,
    stopAudioRecording,
    resetAudioRecorderUI,
    resetPhotoUI,
    submitMissionReport,
    launchCelebrationConfetti
  };
})();
