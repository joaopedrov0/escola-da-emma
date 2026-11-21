/**
 * ============================================================================
 * ESCOLA DA EMMA - ESTÚDIO DE MINI-RELATÓRIO (studio-stage.js)
 * Caderno aberto em duas páginas: texto, imagem (arquivo ou Paint), áudio e celebração
 * ============================================================================
 */

(function () {
  'use strict';

  function openReportStudio(mission) {
    const { State, switchTab } = window.EscolaApp;
    State.currentMission = mission;
    switchTab('studio');
    document.getElementById('studio-mission-title').textContent = mission.title || mission.titulo;
    document.getElementById('studio-mission-icon').textContent = mission.icone || '🔬';
    document.getElementById('studio-investigation-tip').textContent = mission.dicaInvestigacao || 'Observe bem os detalhes e anote suas descobertas!';
    document.getElementById('studio-input-hypothesis').value = State.dialog.chosenHypothesis || '';
    document.getElementById('studio-input-discovery').value = '';
    renderSentenceStarters(mission.sentenceStarters || [
      'Professora Emma, eu descobri que...', 'Quando observei de perto, notei que...',
      'O que mais me chamou atenção foi...', 'Agora eu sei com certeza que...'
    ]);
    resetAudioRecorderUI();
    resetPhotoUI();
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
    document.getElementById('input-photo-file').value = '';
    const previewImg = document.getElementById('photo-preview-img');
    previewImg.hidden = true;
    previewImg.src = '';
    document.getElementById('photo-empty').hidden = false;
    document.getElementById('btn-remove-photo').hidden = true;
  }

  function showAttachedImage(dataUrl) {
    const { State, showToast } = window.EscolaApp;
    State.studio.photoDataUrl = dataUrl;
    const previewImg = document.getElementById('photo-preview-img');
    previewImg.src = dataUrl;
    previewImg.hidden = false;
    document.getElementById('photo-empty').hidden = true;
    document.getElementById('btn-remove-photo').hidden = false;
    showToast('Imagem anexada ao relatório!');
  }

  function readChosenImageFile(event) {
    const file = event.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = loaded => showAttachedImage(loaded.target.result);
    reader.readAsDataURL(file);
  }

  async function openPaintApp() {
    const { API, showToast } = window.EscolaApp;
    try {
      await API.openPaint();
      showToast('Paint aberto! Desenhe, salve e volte para escolher a imagem.');
    } catch (_) {
      showToast('Não consegui abrir o Paint. Abra-o pelo menu Iniciar.');
    }
  }

  function setupStudioMediaListeners() {
    const { Sound } = window.EscolaApp;
    const fileInput = document.getElementById('input-photo-file');
    document.getElementById('btn-trigger-photo-file')?.addEventListener('click', () => { Sound.playClick(); fileInput.click(); });
    fileInput?.addEventListener('change', readChosenImageFile);
    document.getElementById('btn-remove-photo')?.addEventListener('click', () => { Sound.playClick(); resetPhotoUI(); });
    document.getElementById('btn-open-paint')?.addEventListener('click', () => { Sound.playClick(); openPaintApp(); });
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

    if (!discovery && !State.studio.audioDataUrl) {
      showToast('⚠️ Por favor, escreva ou grave a sua descoberta antes de entregar!');
      return;
    }

    const payload = {
      missionId: mission.id, missionTitle: mission.title || mission.titulo,
      category: mission.categoria || mission.category || 'natureza',
      categoryNome: mission.categoriaNome || mission.categoryNome || 'Ciência',
      icone: mission.icone || '🔬', hypothesis, discoveryText: discovery,
      audioDataUrl: State.studio.audioDataUrl, imageDataUrl: State.studio.photoDataUrl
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
    setupStudioMediaListeners,
    startAudioRecording,
    stopAudioRecording,
    resetAudioRecorderUI,
    resetPhotoUI,
    submitMissionReport,
    launchCelebrationConfetti
  };
})();
