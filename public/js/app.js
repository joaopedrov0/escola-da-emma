/**
 * ============================================================================
 * ESCOLA DA EMMA - CONTROLADOR PRINCIPAL (app.js)
 * Orquestração SPA, Estado Reativo, API Nativa e Roteador PWA Zero-Scroll
 * ============================================================================
 */

(function () {
  'use strict';

  const State = {
    student: { name: 'Emma', avatar: '👩‍🔬', title: 'Detetive Curiosa da Escola da Emma' },
    missions: [], reports: [], questions: [], badges: [], accounts: [], letters: [],
    currentAccount: null, currentTab: 'missions', currentMission: null, stampingReportId: null,
    missionsPage: 0, studioStep: 1, encyclopediaPage: 0, parentsSubTab: 'questions',
    dialog: { nodes: [], currentIndex: 0, currentNode: null, isTyping: false, typingTimer: null, fullText: '', displayedText: '', chosenHypothesis: '' },
    studio: { activeTabIllus: 'draw', audioRecorder: null, audioStream: null, audioChunks: [], audioDataUrl: null, isRecording: false, recordTimer: null, recordSeconds: 0, photoDataUrl: null, brushColor: '#ef4444', brushSize: 7, isDrawing: false, lastX: 0, lastY: 0 }
  };

  const Sprites = {
    getCharacterSVG(charId, expr = 'neutra') {
      const svg = window.EscolaSprites.getCharacterSVG(charId, expr);
      if (svg) return svg;
      const { emoji } = window.EscolaSprites.getCharacterMeta(charId);
      return `<div style="font-size:120px;line-height:1;text-align:center;">${emoji}</div>`;
    },
    getCharacterMeta(charId) {
      const meta = window.EscolaSprites.getCharacterMeta(charId);
      return { ...meta, nome: meta.name, papel: meta.role, cor: meta.color };
    },
    getDefaultPartnerId() { return window.EscolaSprites.getDefaultPartnerId(); },
    listPartnerCharacters() { return window.EscolaSprites.listPartnerCharacters(); }
  };

  const Sound = {
    playVoiceBlip(c) { try { window.EscolaSound?.playVoiceBlip?.(c); } catch (_) {} },
    playClick() { try { window.EscolaSound?.playClick?.(); } catch (_) {} },
    playChoice() { try { window.EscolaSound?.playChoice?.(); } catch (_) {} },
    playStamp() { try { window.EscolaSound?.playStamp?.(); } catch (_) {} },
    playCelebration() { try { window.EscolaSound?.playCelebration?.(); } catch (_) {} },
    playPaperRustle(kind) { try { window.EscolaSound?.playPaperRustle?.(kind); } catch (_) {} },
    playWaxCrack() { try { window.EscolaSound?.playWaxCrack?.(); } catch (_) {} },
    playWaxPress() { try { window.EscolaSound?.playWaxPress?.(); } catch (_) {} },
    playWhoosh() { try { window.EscolaSound?.playWhoosh?.(); } catch (_) {} },
    playPaperRub() { try { window.EscolaSound?.playPaperRub?.(); } catch (_) {} },
    playInkDrop(inkId) { try { window.EscolaSound?.playInkDrop?.(inkId); } catch (_) {} },
    playWaxMelt() { try { window.EscolaSound?.playWaxMelt?.(); } catch (_) {} },
    playSoftWhoosh() { try { window.EscolaSound?.playSoftWhoosh?.(); } catch (_) {} },
    preloadMailSounds() { try { window.EscolaSound?.preloadMailSounds?.(); } catch (_) {} },
    toggle() { try { return window.EscolaSound?.toggle ? window.EscolaSound.toggle() : true; } catch (_) { return true; } },
    isEnabled() { return window.EscolaSound?.enabled !== false; }
  };

  function invokeTauriCommand(commandName, args) {
    const invoke = window.__TAURI__?.core?.invoke;
    if (!invoke) return Promise.reject(new Error('Abra a Escola da Emma pelo aplicativo instalado.'));
    return invoke(commandName, args).catch(err => {
      throw new Error(typeof err === 'string' ? err : (err?.message || 'Erro no aplicativo.'));
    });
  }

  function pickLocalFile(options) {
    const open = window.__TAURI__?.dialog?.open;
    return open ? open({ multiple: false, ...options }) : Promise.resolve(null);
  }

  function pickCharacterPackSource(kind) {
    return pickLocalFile(kind === 'zip' ? { filters: [{ name: 'Pacote de personagem', extensions: ['zip'] }] } : { directory: true });
  }

  function pickLegacyDatabaseFile() {
    return pickLocalFile({ filters: [{ name: 'Banco antigo (db.json)', extensions: ['json'] }] });
  }

  function resolveMediaUrl(url) {
    const convertFileSrc = window.__TAURI__?.core?.convertFileSrc;
    if (!url || !convertFileSrc || !url.startsWith('/uploads/')) return url;
    return convertFileSrc(url.slice('/uploads/'.length), 'uploads');
  }

  const API = {
    fetchState() { return invokeTauriCommand('get_school_state').catch(err => { console.warn('API:', err); return null; }); },
    updateStudent(name, avatar) { return invokeTauriCommand('update_student', { payload: { name, avatar } }).catch(() => null); },
    createReport(data) { return invokeTauriCommand('create_report', { payload: data }); },
    addStamp(reportId, data) { return invokeTauriCommand('add_stamp', { reportId, payload: data }); },
    addEmmaFeedback(reportId, feedback) { return invokeTauriCommand('add_emma_feedback', { reportId, payload: { feedback } }).catch(() => null); },
    createQuestion(questionText) { return invokeTauriCommand('create_question', { payload: { questionText } }); },
    createMission(data) { return invokeTauriCommand('create_mission', { payload: data }); },
    loginAccount(accountId, pin) { return invokeTauriCommand('login_account', { payload: { accountId, pin } }); },
    createAccount(data) { return invokeTauriCommand('create_account', { payload: data }); },
    updateAccount(id, data) { return invokeTauriCommand('update_account', { accountId: id, payload: data }); },
    createLetter(data) { return invokeTauriCommand('create_letter', { payload: data }); },
    replyLetter(id, replyText) { return invokeTauriCommand('reply_letter', { letterId: id, payload: { replyText } }); },
    listCharacterPacks() { return invokeTauriCommand('list_character_packs').catch(() => []); },
    importCharacterPack(sourcePath) { return invokeTauriCommand('import_character_pack', { sourcePath }); },
    deleteCharacterPack(id) { return invokeTauriCommand('delete_character_pack', { id }); },
    importLegacyDatabase(sourcePath) { return invokeTauriCommand('import_legacy_database', { sourcePath }); },
    getSyncOverview() { return invokeTauriCommand('get_sync_overview'); },
    openSyncPairing() { return invokeTauriCommand('open_sync_pairing'); },
    closeSyncPairing() { return invokeTauriCommand('close_sync_pairing'); },
    pairSyncDevice(address, code) { return invokeTauriCommand('pair_sync_device', { address, code }); },
    syncNow() { return invokeTauriCommand('sync_now'); },
    forgetSyncPeer(deviceId) { return invokeTauriCommand('forget_sync_peer', { deviceId }); },
    renameSyncDevice(name) { return invokeTauriCommand('rename_sync_device', { name }); },
    pickCharacterPackSource,
    pickLegacyDatabaseFile
  };

  document.addEventListener('DOMContentLoaded', async () => {
    window.EscolaLettersArt?.applyLetterTextures?.();
    setupEventListeners();
    window.EscolaStudioStage?.setupDrawingCanvas?.();
    window.EscolaStudioStage?.setupColorPalette?.();
    window.EscolaStudioStage?.setupStudioWizardListeners?.();
    window.EscolaEncyclopediaStage?.setupPaginationListeners?.();
    window.EscolaCorkboardStage?.setupCorkboardListeners?.();
    window.EscolaAuthSession?.setupAuthSessionListeners?.();
    window.EscolaCharactersAdminStage?.setupCharactersAdminListeners?.();
    window.EscolaMaintenanceStage?.setupMaintenanceListeners?.();
    window.EscolaSyncStage?.setupSyncListeners?.();
    await loadInitialState();
    window.EscolaAuthSession?.initAuthSession?.();
    renderUI();
    window.addEventListener('hashchange', handleRouteChange);
    handleRouteChange();
    listenForSchoolDataChanges();
  });

  function listenForSchoolDataChanges() {
    window.__TAURI__?.event?.listen('school-data-changed', refreshSchoolStateFromApp);
  }

  async function refreshSchoolStateFromApp() {
    await loadInitialState();
    renderUI();
    window.EscolaSyncStage?.renderSyncStage?.();
  }

  async function loadInitialState() {
    const data = await API.fetchState();
    if (data) applySchoolState(data);
    await loadCharacterPacks();
  }

  function applySchoolState(schoolState) {
    if (schoolState.student) State.student = { ...State.student, ...schoolState.student };
    ['missions', 'reports', 'questions', 'badges', 'accounts', 'letters'].forEach(k => { if (schoolState[k]) State[k] = schoolState[k]; });
  }

  async function loadCharacterPacks() {
    window.EscolaSprites.registerCharacterPacks(await API.listCharacterPacks());
  }

  function renderHeader() {
    const sName = document.getElementById('header-student-name'), sTitle = document.getElementById('header-student-title'), sAvatar = document.getElementById('header-student-avatar');
    if (sName) sName.textContent = State.currentAccount?.name || State.student.name || 'Emma';
    if (sTitle) sTitle.textContent = State.student.title || 'Detetive Curiosa';
    if (sAvatar) sAvatar.textContent = State.currentAccount?.avatar || State.student.avatar || '👩‍🔬';
    const hero = document.getElementById('hero-emma-avatar');
    if (hero) hero.innerHTML = Sprites.getCharacterSVG('professora_emma', 'alegre');
    const cM = document.getElementById('badge-missions-count'), cR = document.getElementById('badge-reports-count'), cB = document.getElementById('badge-achievements-count');
    if (cM) cM.textContent = State.missions.length;
    if (cR) cR.textContent = State.reports.length;
    if (cB) cB.textContent = `${State.badges.filter(b => b.unlocked).length}/${State.badges.length}`;
  }

  function renderUI() {
    renderHeader();
    window.EscolaAuthSession?.applyRoleVisibilityAndPermissions?.();
    window.EscolaLettersDesk?.refreshAfterDataChange?.();
    window.EscolaCorkboardStage?.renderCorkboardNotes?.();
    window.EscolaEncyclopediaStage?.renderMissionsGrid?.();
    window.EscolaEncyclopediaStage?.renderEncyclopediaReports?.();
    window.EscolaEncyclopediaStage?.renderBadgesGallery?.();
    window.EscolaEncyclopediaStage?.renderParentsBackstage?.();
  }

  function activateTabUI(tabName) {
    State.currentTab = tabName;
    document.querySelectorAll('.nav-tab-btn').forEach(b => {
      b.classList.toggle('active', b.getAttribute('data-tab') === tabName);
    });
    document.querySelectorAll('.screen-panel').forEach(p => p.classList.remove('active'));
    document.getElementById(`screen-${tabName}`)?.classList.add('active');
  }

  function switchTab(tabName) {
    const routes = { missions: '#/mural', ask: '#/perguntar', letters: '#/correio', encyclopedia: '#/enciclopedia', badges: '#/conquistas', parents: '#/pais' };
    if (routes[tabName]) navigateTo(routes[tabName]);
    else activateTabUI(tabName);
  }

  function navigateTo(hashRoute) {
    if (window.location.hash === hashRoute) handleRouteChange();
    else window.location.hash = hashRoute;
  }

  function handleRouteChange() {
    const hash = window.location.hash || '';
    if (!hash || hash === '#' || hash === '#/mural' || hash === '#/mural/') return activateTabUI('missions');
    if (hash === '#/perguntar') {
      activateTabUI('ask');
      const avatarEl = document.getElementById('ask-emma-avatar');
      if (avatarEl) avatarEl.innerHTML = Sprites.getCharacterSVG('professora_emma', 'curiosa');
      window.EscolaCorkboardStage?.renderCorkboardNotes?.();
      return;
    }
    if (hash === '#/correio') {
      activateTabUI('letters');
      return window.EscolaLettersDesk?.render?.();
    }
    const dMatch = hash.match(/^#\/dialogo\/([^/]+)$/);
    if (dMatch) return handleDialogRoute(decodeURIComponent(dMatch[1]));
    const sMatch = hash.match(/^#\/estudio\/([^/]+)\/passo\/([1-4])$/);
    if (sMatch) return handleStudioRoute(decodeURIComponent(sMatch[1]), parseInt(sMatch[2], 10));
    const eMatch = hash.match(/^#\/enciclopedia(?:\/(\d+))?$/);
    if (eMatch) {
      State.encyclopediaPage = eMatch[1] !== undefined ? parseInt(eMatch[1], 10) : 0;
      activateTabUI('encyclopedia');
      return window.EscolaEncyclopediaStage?.renderEncyclopediaReports?.();
    }
    if (hash === '#/conquistas') {
      activateTabUI('badges');
      return window.EscolaEncyclopediaStage?.renderBadgesGallery?.();
    }
    const pMatch = hash.match(/^#\/pais(?:\/([a-zA-Z0-9_-]+))?$/);
    if (pMatch) return handleParentsRoute(pMatch[1] || 'questions');
    activateTabUI('missions');
  }

  function handleDialogRoute(missionId) {
    const mission = State.missions.find(m => m.id === missionId);
    activateTabUI('dialog');
    if (mission && window.EscolaDialogStage?.openDialogStage && State.currentMission?.id !== mission.id) {
      window.EscolaDialogStage.openDialogStage(mission);
    }
  }

  function handleStudioRoute(missionId, stepNum) {
    const mission = State.missions.find(m => m.id === missionId);
    activateTabUI('studio');
    if (!mission) return;
    if (State.currentMission?.id !== mission.id) {
      window.EscolaStudioStage?.openReportStudio?.(mission, stepNum);
    } else {
      window.EscolaStudioStage?.setStudioStep?.(stepNum);
    }
  }

  function handleParentsRoute(subtab) {
    const activeSubtab = document.getElementById(`parents-tab-${subtab}`) ? subtab : 'questions';
    State.parentsSubTab = activeSubtab;
    activateTabUI('parents');
    document.querySelectorAll('.parents-tab-content').forEach(tab => {
      tab.style.display = tab.id === `parents-tab-${activeSubtab}` ? 'flex' : 'none';
    });
    document.querySelectorAll('.parents-subtab-btn').forEach(btn => {
      btn.classList.toggle('active', btn.getAttribute('data-subtab') === activeSubtab);
    });
    window.EscolaEncyclopediaStage?.renderParentsBackstage?.();
    window.EscolaCharactersAdminStage?.renderCharactersAdminStage?.();
    if (activeSubtab === 'maintenance') window.EscolaSyncStage?.renderSyncStage?.();
  }

  function setupNavigationListeners() {
    document.querySelectorAll('.nav-tab-btn').forEach(btn => {
      btn.addEventListener('click', () => { Sound.playClick(); switchTab(btn.getAttribute('data-tab')); });
    });
    document.querySelectorAll('.parents-subtab-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        Sound.playClick();
        navigateTo('#/pais/' + (btn.getAttribute('data-subtab') || 'questions'));
      });
    });
    document.getElementById('brand-home-btn')?.addEventListener('click', () => { Sound.playClick(); navigateTo('#/mural'); });
    document.getElementById('btn-toggle-sound')?.addEventListener('click', () => {
      const en = Sound.toggle(), icon = document.getElementById('sound-icon'), text = document.getElementById('sound-text');
      if (icon) icon.textContent = en ? '🔊' : '🔇';
      if (text) text.textContent = en ? 'Som Ativo' : 'Mudo';
      showToast(en ? 'Som ativado 🔊' : 'Som silenciado 🔇');
    });
  }

  function setupStudentProfileListeners() {
    const modal = document.getElementById('modal-student-profile');
    document.getElementById('btn-student-profile')?.addEventListener('click', () => {
      Sound.playClick();
      window.EscolaAuthSession?.openProfileCustomizerModal?.();
    });
    document.getElementById('btn-save-student-profile')?.addEventListener('click', () => {
      window.EscolaAuthSession?.saveAccountProfileCustomization?.();
    });
    document.getElementById('btn-cancel-student-profile')?.addEventListener('click', () => modal?.classList.remove('active'));
    document.querySelectorAll('#avatar-picker-emojis .emoji-pick').forEach(item => {
      item.addEventListener('click', () => {
        Sound.playClick();
        document.querySelectorAll('#avatar-picker-emojis .emoji-pick').forEach(el => {
          el.classList.remove('selected');
          el.style.borderColor = '#e0e7ff';
        });
        item.classList.add('selected');
        item.style.borderColor = '#4f46e5';
      });
    });
  }

  function setupDialogStageListeners() {
    document.getElementById('btn-dialog-back')?.addEventListener('click', () => {
      Sound.playClick(); window.EscolaDialogStage?.closeDialogModal?.(); navigateTo('#/mural');
    });
    document.getElementById('dialog-click-box')?.addEventListener('click', (e) => {
      if (!e.target.closest('.dialog-choice-btn')) window.EscolaDialogStage?.advanceDialog?.();
    });
    document.getElementById('btn-dialog-continue')?.addEventListener('click', (e) => {
      e.stopPropagation(); window.EscolaDialogStage?.advanceDialog?.();
    });
    document.getElementById('btn-dialog-accept')?.addEventListener('click', (e) => {
      e.stopPropagation(); Sound.playClick(); window.EscolaDialogStage?.finishDialogAndOpenStudio?.();
    });
    document.getElementById('btn-dialog-skip')?.addEventListener('click', () => {
      Sound.playClick(); window.EscolaDialogStage?.finishDialogAndOpenStudio?.();
    });
    window.addEventListener('keydown', (e) => {
      const modal = document.getElementById('modal-dialog');
      if (modal?.classList.contains('active') && (e.code === 'Space' || e.code === 'Enter') && !['INPUT', 'TEXTAREA'].includes(document.activeElement.tagName)) {
        e.preventDefault(); window.EscolaDialogStage?.advanceDialog?.();
      }
    });
  }

  function setupStudioStageListeners() {
    document.getElementById('btn-studio-back')?.addEventListener('click', () => { Sound.playClick(); navigateTo('#/mural'); });
    setupStudioIllustrationTabs();
    document.getElementById('btn-audio-record')?.addEventListener('click', () => window.EscolaStudioStage?.startAudioRecording?.());
    document.getElementById('btn-audio-stop')?.addEventListener('click', () => window.EscolaStudioStage?.stopAudioRecording?.());
    document.getElementById('btn-audio-reset')?.addEventListener('click', () => window.EscolaStudioStage?.resetAudioRecorderUI?.());
    document.getElementById('btn-submit-report')?.addEventListener('click', () => window.EscolaStudioStage?.submitMissionReport?.());
  }

  function setupStudioIllustrationTabs() {
    const btnDraw = document.getElementById('btn-illus-tab-draw'), btnPhoto = document.getElementById('btn-illus-tab-photo');
    const pnlDraw = document.getElementById('panel-illus-draw'), pnlPhoto = document.getElementById('panel-illus-photo');
    const setTab = (isDraw) => {
      Sound.playClick();
      btnDraw?.classList.toggle('active', isDraw);
      btnPhoto?.classList.toggle('active', !isDraw);
      if (pnlDraw) pnlDraw.style.display = isDraw ? 'flex' : 'none';
      if (pnlPhoto) pnlPhoto.style.display = isDraw ? 'none' : 'flex';
      State.studio.activeTabIllus = isDraw ? 'draw' : 'photo';
    };
    btnDraw?.addEventListener('click', () => setTab(true));
    btnPhoto?.addEventListener('click', () => setTab(false));
    const fileInput = document.getElementById('input-photo-file'), previewImg = document.getElementById('photo-preview-img'), btnRemove = document.getElementById('btn-remove-photo');
    document.getElementById('btn-trigger-photo-file')?.addEventListener('click', () => fileInput?.click());
    fileInput?.addEventListener('change', (e) => {
      const file = e.target.files?.[0];
      if (file) {
        const reader = new FileReader();
        reader.onload = (ev) => {
          State.studio.photoDataUrl = ev.target.result;
          if (previewImg) { previewImg.src = ev.target.result; previewImg.style.display = 'block'; }
          if (btnRemove) btnRemove.style.display = 'inline-flex';
          showToast('Foto anexada com sucesso! 📷');
        };
        reader.readAsDataURL(file);
      }
    });
    btnRemove?.addEventListener('click', () => window.EscolaStudioStage?.resetPhotoUI?.());
  }

  function setupModalAndFormListeners() {
    document.getElementById('btn-celebration-close')?.addEventListener('click', () => {
      document.getElementById('modal-celebration')?.classList.remove('active');
      navigateTo('#/enciclopedia');
    });
    document.getElementById('btn-confirm-stamp')?.addEventListener('click', () => window.EscolaEncyclopediaStage?.applyStampToReport?.());
    document.getElementById('btn-cancel-stamp')?.addEventListener('click', () => document.getElementById('modal-stamp')?.classList.remove('active'));
    document.getElementById('btn-print-encyclopedia')?.addEventListener('click', () => window.print());
    document.getElementById('form-question')?.addEventListener('submit', (e) => {
      if (window.EscolaCorkboardStage?.pinNewPostItQuestion) window.EscolaCorkboardStage.pinNewPostItQuestion(e);
      else window.EscolaEncyclopediaStage?.submitQuestionFromBox?.(e);
    });
    document.getElementById('btn-generate-dialog')?.addEventListener('click', () => window.EscolaEncyclopediaStage?.generateModelDialog?.());
    document.getElementById('form-create-mission')?.addEventListener('submit', (e) => window.EscolaEncyclopediaStage?.handleCreateMission?.(e));
  }

  function setupEventListeners() {
    setupNavigationListeners();
    setupStudentProfileListeners();
    setupDialogStageListeners();
    setupStudioStageListeners();
    setupModalAndFormListeners();
  }

  let toastTimer = null;
  function showToast(message) {
    const toast = document.getElementById('toast-msg');
    if (!toast) return;
    if (toastTimer) clearTimeout(toastTimer);
    toast.textContent = message;
    toast.classList.add('active');
    toastTimer = setTimeout(() => toast.classList.remove('active'), 3200);
  }

  function escapeHtml(str) {
    return (str === null || str === undefined) ? '' : String(str).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;');
  }

  function formatDate(dateInput) {
    if (!dateInput) return 'Hoje';
    try {
      const d = new Date(dateInput);
      return isNaN(d.getTime()) ? String(dateInput) : d.toLocaleDateString('pt-BR', { day: 'numeric', month: 'long', year: 'numeric' });
    } catch (_) { return 'Hoje'; }
  }

  window.EscolaApp = {
    State, Sprites, Sound, API, applySchoolState, loadCharacterPacks, resolveMediaUrl, renderUI, renderHeader, switchTab, navigateTo, showToast, escapeHtml, formatDate
  };
})();
