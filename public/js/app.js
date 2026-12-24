/**
 * Escola da Emma - App dos pais (app.js)
 * Orquestrador (window.EscolaApp): estado, rotas das páginas, API (única costura com o Rust) e utilidades.
 * A aluna usa o jogo (Godot); este app é só dos pais e do admin.
 */
(function () {
  'use strict';

  const PAGES = ['perguntas', 'missoes', 'relatorios', 'cartas', 'personagens', 'manutencao'];
  const DEFAULT_PAGE = 'relatorios';

  const State = {
    student: { name: 'Emma', avatar: '👩‍🔬', title: '' },
    missions: [], reports: [], questions: [], badges: [], accounts: [], letters: [], characterProfiles: [], categories: [],
    currentAccount: null, currentPage: DEFAULT_PAGE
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
    addStamp(reportId, data) { return invokeTauriCommand('add_stamp', { reportId, payload: data }); },
    addEmmaFeedback(reportId, feedback, frame = {}) { return invokeTauriCommand('add_emma_feedback', { reportId, payload: { feedback, ...frame } }); },
    createMission(data) { return invokeTauriCommand('create_mission', { payload: data }); },
    updateMission(id, data) { return invokeTauriCommand('update_mission', { missionId: id, payload: data }); },
    deleteMission(id) { return invokeTauriCommand('delete_mission', { missionId: id }); },
    resetSchool(mode, confirmWord) { return invokeTauriCommand('reset_school_data', { payload: { mode, confirmWord } }); },
    updateStudentName(name) { return invokeTauriCommand('update_student_name', { payload: { name } }); },
    loginAccount(accountId) { return invokeTauriCommand('login_account', { payload: { accountId } }); },
    createAccount(data) { return invokeTauriCommand('create_account', { payload: data }); },
    updateAccount(id, data) { return invokeTauriCommand('update_account', { accountId: id, payload: data }); },
    removeCharacter(id) { return invokeTauriCommand('remove_character', { payload: { id } }); },
    restoreCharacter(id) { return invokeTauriCommand('restore_character', { payload: { id } }); },
    createCategory(data) { return invokeTauriCommand('create_category', { payload: data }); },
    createCharacterLetter(data) { return invokeTauriCommand('create_character_letter', { payload: data }); },
    replyLetter(id, replyText, frame = {}) { return invokeTauriCommand('reply_letter', { letterId: id, payload: { replyText, ...frame } }); },
    listCharacterPacks() { return invokeTauriCommand('list_character_packs').catch(() => []); },
    importCharacterPack(sourcePath) { return invokeTauriCommand('import_character_pack', { sourcePath }); },
    deleteCharacterPack(id) { return invokeTauriCommand('delete_character_pack', { id }); },
    saveCharacter(input) { return invokeTauriCommand('save_character', { input }); },
    importLegacyDatabase(sourcePath) { return invokeTauriCommand('import_legacy_database', { sourcePath }); },
    getSyncOverview() { return invokeTauriCommand('get_sync_overview'); },
    openSyncPairing() { return invokeTauriCommand('open_sync_pairing'); },
    closeSyncPairing() { return invokeTauriCommand('close_sync_pairing'); },
    pairSyncDevice(address, code) { return invokeTauriCommand('pair_sync_device', { address, code }); },
    syncNow() { return invokeTauriCommand('sync_now'); },
    forgetSyncPeer(deviceId) { return invokeTauriCommand('forget_sync_peer', { deviceId }); },
    renameSyncDevice(name) { return invokeTauriCommand('rename_sync_device', { name }); },
    getAppInfo() { return invokeTauriCommand('get_app_info'); },
    checkAppUpdate() { return invokeTauriCommand('check_app_update'); },
    installAppUpdate() { return invokeTauriCommand('install_app_update'); },
    pickCharacterPackSource,
    pickLegacyDatabaseFile
  };

  document.addEventListener('DOMContentLoaded', async () => {
    window.EscolaLettersArt.applyLetterTextures();
    window.EscolaAuthSession.setupAuthSessionListeners();
    window.EscolaMissionsPage.setupMissionsPage();
    window.EscolaQuestionsPage.setupQuestionsPage();
    window.EscolaReportsPage.setupReportsPage();
    window.EscolaLettersPage.setupLettersPage();
    window.EscolaCharactersAdminStage.setupCharactersAdminListeners();
    window.EscolaMaintenanceStage.setupMaintenanceListeners();
    window.EscolaSchoolReset.setupSchoolReset();
    window.EscolaSyncStage.setupSyncListeners();
    window.EscolaUpdaterCredits.setupUpdaterCreditsListeners();
    await loadInitialState();
    window.EscolaAuthSession.initAuthSession();
    window.addEventListener('hashchange', handleRouteChange);
    handleRouteChange();
    window.__TAURI__?.event?.listen('school-data-changed', refreshSchoolStateFromApp);
    window.EscolaUpdaterCredits.scheduleSilentUpdateCheck();
  });

  async function refreshSchoolStateFromApp() {
    await loadInitialState();
    renderUI();
  }

  async function loadInitialState() {
    const data = await API.fetchState();
    if (data) applySchoolState(data);
    await loadCharacterPacks();
  }

  function applySchoolState(schoolState) {
    if (schoolState.student) State.student = { ...State.student, ...schoolState.student };
    ['missions', 'reports', 'questions', 'badges', 'accounts', 'letters', 'characterProfiles', 'categories', 'removedCharacterIds', 'mentorCharacterId', 'canonicalCharacterIds'].forEach(k => { if (schoolState[k]) State[k] = schoolState[k]; });
    if (schoolState.lettersCatalog) window.EscolaLettersCatalog.applyLettersCatalog(schoolState.lettersCatalog);
  }

  async function loadCharacterPacks() {
    window.EscolaSprites.registerCharacterPacks(await API.listCharacterPacks());
  }

  function setNavCount(page, count) {
    const badge = document.getElementById(`nav-count-${page}`);
    if (badge) badge.textContent = count ? String(count) : '';
  }

  function renderNavCounts() {
    setNavCount('perguntas', window.EscolaQuestionsPage.countPendingQuestions());
    setNavCount('missoes', State.missions.length);
    setNavCount('relatorios', State.reports.filter(report => !(report.stamps || []).length).length);
    setNavCount('cartas', State.letters.filter(letter => letter.status !== 'respondida').length);
  }

  function renderUI() {
    window.EscolaAuthSession.renderAccountHeader();
    renderNavCounts();
    renderCurrentPage();
  }

  function renderCurrentPage() {
    const renderers = {
      perguntas: () => window.EscolaQuestionsPage.renderQuestionsPage(),
      missoes: () => window.EscolaMissionsPage.renderMissionsPage(),
      relatorios: () => window.EscolaReportsPage.renderReportsPage(),
      cartas: () => window.EscolaLettersPage.renderLettersPage(),
      personagens: () => window.EscolaCharactersAdminStage.renderCharactersAdminStage(),
      manutencao: () => {
        window.EscolaMaintenanceStage.renderMaintenanceStage();
        window.EscolaSyncStage.renderSyncStage();
        window.EscolaUpdaterCredits.renderUpdaterSection();
      }
    };
    renderers[State.currentPage]();
  }

  function handleRouteChange() {
    const requested = (window.location.hash || '').replace(/^#\//, '').split('/')[0];
    State.currentPage = PAGES.includes(requested) ? requested : DEFAULT_PAGE;
    document.querySelectorAll('.admin-page').forEach(page => page.classList.toggle('active', page.id === `page-${State.currentPage}`));
    document.querySelectorAll('.admin-nav-link').forEach(link => {
      const isCurrent = link.dataset.page === State.currentPage;
      link.classList.toggle('active', isCurrent);
      if (isCurrent) link.setAttribute('aria-current', 'page');
      else link.removeAttribute('aria-current');
    });
    renderUI();
  }

  function navigateTo(page) {
    const hash = `#/${page}`;
    if (window.location.hash === hash) handleRouteChange();
    else window.location.hash = hash;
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
    const date = new Date(dateInput);
    return isNaN(date.getTime()) ? String(dateInput) : date.toLocaleDateString('pt-BR', { day: 'numeric', month: 'long', year: 'numeric' });
  }

  window.EscolaApp = {
    State, API, applySchoolState, loadCharacterPacks, resolveMediaUrl, renderUI, navigateTo, showToast, escapeHtml, formatDate
  };
})();
