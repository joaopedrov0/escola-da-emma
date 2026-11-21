/**
 * ============================================================================
 * ESCOLA DA EMMA - CONTAS, PERMISSÕES POR PAPEL & MESA DE CARTAS 3D
 * Autenticação leve por PIN, Customização de Perfil e Cartas com GSAP Flip
 * ============================================================================
 */

(function () {
  'use strict';

  const STORAGE_KEY_ACCOUNT = 'escola_active_account_id';
  const byId = (id) => document.getElementById(id);
  const onClick = (id, fn) => byId(id)?.addEventListener('click', fn);

  const ROLE_CONFIG = {
    pesquisadora: { label: 'Pesquisadora', tabs: ['missions', 'ask', 'letters', 'encyclopedia', 'badges'], home: '#/mural', badgeClass: 'role-pesquisadora' },
    pais: { label: 'Pais', tabs: ['encyclopedia', 'letters', 'parents'], home: '#/enciclopedia', badgeClass: 'role-pais' },
    admin: { label: 'Admin', tabs: ['missions', 'ask', 'letters', 'encyclopedia', 'badges', 'parents'], home: '#/correio', badgeClass: 'role-admin' }
  };

  let selectedAuthAccountId = null;

  function getActiveRole() {
    return window.EscolaApp?.State?.currentAccount?.role || 'pesquisadora';
  }

  function applyRoleVisibilityAndPermissions() {
    const { State, navigateTo } = window.EscolaApp;
    const acc = State.currentAccount, role = acc?.role || 'pesquisadora', cfg = ROLE_CONFIG[role] || ROLE_CONFIG.pesquisadora;
    if (acc) {
      if (byId('header-student-name')) byId('header-student-name').textContent = acc.name;
      if (byId('header-student-avatar')) byId('header-student-avatar').textContent = acc.avatar || '👩‍🔬';
      if (byId('header-student-title')) byId('header-student-title').textContent = role === 'pesquisadora' ? (State.student.title || 'Detetive Curiosa') : (acc.roleLabel || cfg.label);
    }
    const pill = byId('header-role-pill');
    if (pill) { pill.textContent = cfg.label; pill.className = `role-badge-pill ${cfg.badgeClass}`; }
    document.querySelectorAll('.nav-tab-btn').forEach(btn => { btn.style.display = cfg.tabs.includes(btn.getAttribute('data-tab')) ? 'inline-flex' : 'none'; });
    if (State.currentTab !== 'dialog' && State.currentTab !== 'studio' && !cfg.tabs.includes(State.currentTab)) navigateTo(cfg.home);
  }

  function initAuthSession() {
    const { State } = window.EscolaApp;
    const found = (State.accounts || []).find(a => a.id === localStorage.getItem(STORAGE_KEY_ACCOUNT));
    State.currentAccount = found || (State.accounts || [])[0] || null;
    applyRoleVisibilityAndPermissions();
    if (!found) openAuthGateModal(false);
  }

  function openAuthGateModal(showRegister = false) {
    const modal = byId('modal-auth-gate');
    if (!modal) return;
    renderAuthAccountsList();
    toggleAuthModalTab(showRegister ? 'register' : 'login');
    modal.classList.add('active');
  }

  function toggleAuthModalTab(tab) {
    byId('auth-tab-login')?.classList.toggle('active', tab === 'login');
    byId('auth-tab-register')?.classList.toggle('active', tab === 'register');
    if (byId('auth-panel-login')) byId('auth-panel-login').style.display = tab === 'login' ? 'flex' : 'none';
    if (byId('auth-panel-register')) byId('auth-panel-register').style.display = tab === 'register' ? 'flex' : 'none';
  }

  function renderAuthAccountsList() {
    const { State, escapeHtml, Sound } = window.EscolaApp;
    const grid = byId('auth-accounts-grid');
    if (!grid) return;
    const accounts = State.accounts || [];
    if (!selectedAuthAccountId && accounts.length) selectedAuthAccountId = accounts[0].id;
    grid.innerHTML = accounts.map(acc => {
      const cfg = ROLE_CONFIG[acc.role] || ROLE_CONFIG.pesquisadora;
      return `<button type="button" class="auth-account-card ${acc.id === selectedAuthAccountId ? 'selected' : ''}" data-account-id="${escapeHtml(acc.id)}"><span class="auth-card-avatar">${escapeHtml(acc.avatar || '👤')}</span><div class="auth-card-info"><strong>${escapeHtml(acc.name)}</strong><span class="role-badge-pill ${cfg.badgeClass}">${escapeHtml(cfg.label)}</span></div></button>`;
    }).join('');
    grid.querySelectorAll('.auth-account-card').forEach(btn => {
      btn.addEventListener('click', () => { Sound.playClick(); selectAuthAccountCard(btn.getAttribute('data-account-id')); });
    });
    updateAuthSelectedLabel();
  }

  function selectAuthAccountCard(accountId) {
    selectedAuthAccountId = accountId;
    document.querySelectorAll('#auth-accounts-grid .auth-account-card').forEach(el => el.classList.toggle('selected', el.getAttribute('data-account-id') === accountId));
    updateAuthSelectedLabel();
    const pinInput = byId('input-auth-pin');
    if (pinInput) { pinInput.value = ''; pinInput.focus(); }
  }

  function updateAuthSelectedLabel() {
    const acc = (window.EscolaApp.State.accounts || []).find(a => a.id === selectedAuthAccountId);
    if (byId('auth-selected-label') && acc) byId('auth-selected-label').textContent = `Entrar como ${acc.avatar || ''} ${acc.name} (${ROLE_CONFIG[acc.role]?.label || acc.role})`;
  }

  function completeAuthSession(res, toastMsg, celebrate = false) {
    const { State, Sound, showToast, navigateTo, renderUI } = window.EscolaApp;
    if (res?.state) window.EscolaApp.applySchoolState(res.state);
    State.currentAccount = res.account;
    localStorage.setItem(STORAGE_KEY_ACCOUNT, res.account.id);
    byId('modal-auth-gate')?.classList.remove('active');
    celebrate ? Sound.playCelebration() : Sound.playChoice();
    applyRoleVisibilityAndPermissions();
    renderUI();
    navigateTo(ROLE_CONFIG[res.account.role]?.home || '#/mural');
    showToast(toastMsg);
  }

  async function submitAccountLogin(e) {
    e.preventDefault();
    const { API, showToast } = window.EscolaApp;
    if (!selectedAuthAccountId) return showToast('⚠️ Escolha um perfil primeiro.');
    try {
      const res = await API.loginAccount(selectedAuthAccountId, byId('input-auth-pin')?.value?.trim() || '');
      completeAuthSession(res, `Bem-vinda(o), ${res.account.name}! ${res.account.avatar || ''}`);
    } catch (err) { showToast(`⚠️ ${err.message || 'PIN incorreto.'}`); }
  }

  async function submitAccountCreation(e) {
    e.preventDefault();
    const { API, showToast } = window.EscolaApp;
    const name = byId('input-reg-name')?.value?.trim(), role = byId('select-reg-role')?.value || 'pesquisadora';
    const pin = byId('input-reg-pin')?.value?.trim() || '1234';
    const avatar = document.querySelector('#reg-avatar-picker .emoji-pick.selected')?.textContent?.trim() || '👩‍🔬';
    if (!name) return showToast('⚠️ Digite um nome para a conta.');
    try {
      const res = await API.createAccount({ name, role, avatar, pin });
      byId('form-create-account')?.reset();
      completeAuthSession(res, `Conta criada! Olá, ${res.account.name}! 🎉`, true);
    } catch (err) { showToast(`⚠️ ${err.message || 'Erro ao criar conta.'}`); }
  }

  function openProfileCustomizerModal() {
    const { State } = window.EscolaApp;
    const acc = State.currentAccount, currentAvatar = acc?.avatar || State.student.avatar || '👩‍🔬';
    if (byId('input-edit-student-name')) byId('input-edit-student-name').value = acc?.name || State.student.name || 'Emma';
    if (byId('input-edit-profile-pin')) byId('input-edit-profile-pin').value = '';
    document.querySelectorAll('#avatar-picker-emojis .emoji-pick').forEach(el => {
      const match = el.textContent.trim() === currentAvatar;
      el.classList.toggle('selected', match);
      el.style.borderColor = match ? '#4f46e5' : '#e0e7ff';
    });
    byId('modal-student-profile')?.classList.add('active');
  }

  async function saveAccountProfileCustomization() {
    const { State, API, Sound, renderUI, showToast } = window.EscolaApp;
    const name = byId('input-edit-student-name')?.value?.trim(), pin = byId('input-edit-profile-pin')?.value?.trim();
    const picked = document.querySelector('#avatar-picker-emojis .emoji-pick.selected')?.textContent?.trim();
    const acc = State.currentAccount;
    if (!name) return showToast('⚠️ O nome não pode ficar vazio.');
    try {
      if (acc?.id) {
        const res = await API.updateAccount(acc.id, { name, avatar: picked || acc.avatar, ...(pin ? { pin } : {}) });
        if (res?.state) window.EscolaApp.applySchoolState(res.state);
        if (res?.account) State.currentAccount = res.account;
      } else { await API.updateStudent(name, picked || State.student.avatar); }
      Sound.playClick(); byId('modal-student-profile')?.classList.remove('active');
      applyRoleVisibilityAndPermissions(); renderUI();
      showToast(`Perfil atualizado: ${name} ${picked || ''} ✨`);
    } catch (err) { showToast(`⚠️ ${err.message || 'Erro ao atualizar perfil.'}`); }
  }

  function bindOptionGroup(selector, onPick, useStampSound = false) {
    const { Sound } = window.EscolaApp;
    document.querySelectorAll(selector).forEach(el => {
      el.addEventListener('click', () => {
        useStampSound ? Sound.playStamp() : Sound.playClick();
        document.querySelectorAll(selector).forEach(item => item.classList.toggle('selected', item === el));
        onPick(el);
      });
    });
  }

  function setupAuthSessionListeners() {
    const { Sound } = window.EscolaApp;
    onClick('btn-switch-account', () => { Sound.playClick(); openAuthGateModal(false); });
    onClick('btn-open-auth-from-profile', () => { byId('modal-student-profile')?.classList.remove('active'); openAuthGateModal(false); });
    onClick('btn-close-auth-gate', () => byId('modal-auth-gate')?.classList.remove('active'));
    onClick('auth-tab-login', () => toggleAuthModalTab('login'));
    onClick('auth-tab-register', () => toggleAuthModalTab('register'));
    byId('form-auth-login')?.addEventListener('submit', submitAccountLogin);
    byId('form-create-account')?.addEventListener('submit', submitAccountCreation);
    bindOptionGroup('#reg-avatar-picker .emoji-pick', () => {});
  }

  window.EscolaAuthSession = {
    initAuthSession, openAuthGateModal, openProfileCustomizerModal, saveAccountProfileCustomization,
    applyRoleVisibilityAndPermissions, getActiveRole, setupAuthSessionListeners
  };
})();
