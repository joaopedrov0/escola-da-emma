/**
 * Escola da Emma - Contas do app dos pais (window.EscolaAuthSession)
 * Só contas de pais e admin entram aqui (a aluna usa o jogo, sem login). Login por PIN, criação de conta e
 * "Meu perfil". Separação de interface, não é segurança.
 */
(function () {
  'use strict';

  const STORAGE_KEY_ACCOUNT = 'escola_active_account_id';
  const ADULT_ROLES = { pais: 'Pais', admin: 'Admin' };
  const byId = id => document.getElementById(id);
  const onClick = (id, fn) => byId(id).addEventListener('click', fn);
  const isAdultAccount = account => Boolean(account && ADULT_ROLES[account.role]);
  let selectedAuthAccountId = null;

  function listAdultAccounts() {
    return (window.EscolaApp.State.accounts || []).filter(isAdultAccount);
  }

  function renderAccountHeader() {
    const account = window.EscolaApp.State.currentAccount, pill = byId('admin-account-role');
    byId('admin-account-avatar').textContent = account?.avatar || '';
    byId('admin-account-name').textContent = account?.name || 'Sem conta';
    pill.textContent = account ? ADULT_ROLES[account.role] : '';
    pill.className = `role-badge-pill ${account ? `role-${account.role}` : ''}`;
    byId('btn-edit-profile').hidden = !account;
    document.body.classList.toggle('is-signed-out', !account);
  }

  function initAuthSession() {
    const { State } = window.EscolaApp;
    const stored = listAdultAccounts().find(account => account.id === localStorage.getItem(STORAGE_KEY_ACCOUNT));
    State.currentAccount = stored || null;
    renderAccountHeader();
    if (!stored) openAuthGateModal();
  }

  function openAuthGateModal() {
    renderAuthAccountsList();
    toggleAuthModalTab('login');
    byId('btn-close-auth-gate').hidden = !window.EscolaApp.State.currentAccount;
    byId('modal-auth-gate').classList.add('active');
  }

  function toggleAuthModalTab(tab) {
    byId('auth-tab-login').classList.toggle('active', tab === 'login');
    byId('auth-tab-register').classList.toggle('active', tab === 'register');
    byId('auth-panel-login').hidden = tab !== 'login';
    byId('auth-panel-register').hidden = tab !== 'register';
  }

  function renderAuthAccountsList() {
    const { escapeHtml } = window.EscolaApp, accounts = listAdultAccounts();
    if (!accounts.some(account => account.id === selectedAuthAccountId)) selectedAuthAccountId = accounts[0]?.id || null;
    byId('auth-accounts-grid').innerHTML = accounts.map(account => `<button type="button" class="auth-account-card ${account.id === selectedAuthAccountId ? 'selected' : ''}" data-account-id="${escapeHtml(account.id)}">
      <span class="auth-card-avatar">${escapeHtml(account.avatar || '')}</span><span class="auth-card-info"><strong>${escapeHtml(account.name)}</strong>
      <span class="role-badge-pill role-${escapeHtml(account.role)}">${ADULT_ROLES[account.role]}</span></span></button>`).join('')
      || '<p class="text-muted">Nenhuma conta de pais ainda. Crie uma na aba ao lado.</p>';
    updateAuthSelectedLabel();
  }

  function selectAuthAccountCard(accountId) {
    selectedAuthAccountId = accountId;
    document.querySelectorAll('#auth-accounts-grid .auth-account-card').forEach(card => card.classList.toggle('selected', card.dataset.accountId === accountId));
    updateAuthSelectedLabel();
    byId('input-auth-pin').value = '';
    byId('input-auth-pin').focus();
  }

  function updateAuthSelectedLabel() {
    const account = listAdultAccounts().find(item => item.id === selectedAuthAccountId);
    byId('auth-selected-label').textContent = account ? `PIN de ${account.name}:` : 'Digite o PIN da conta:';
  }

  function completeAuthSession(result, message) {
    const { State, showToast, applySchoolState, renderUI } = window.EscolaApp;
    if (result?.state) applySchoolState(result.state);
    if (!isAdultAccount(result?.account)) return showToast('Esta conta não é de pais nem de admin.');
    State.currentAccount = result.account;
    localStorage.setItem(STORAGE_KEY_ACCOUNT, result.account.id);
    byId('modal-auth-gate').classList.remove('active');
    renderUI();
    showToast(message);
  }

  async function submitAccountLogin(event) {
    event.preventDefault();
    const { API, showToast } = window.EscolaApp;
    if (!selectedAuthAccountId) return showToast('Escolha uma conta primeiro.');
    try {
      const result = await API.loginAccount(selectedAuthAccountId, byId('input-auth-pin').value.trim());
      completeAuthSession(result, `Olá, ${result.account.name}.`);
    } catch (error) { showToast(error.message || 'PIN incorreto.'); }
  }

  async function submitAccountCreation(event) {
    event.preventDefault();
    const { API, showToast } = window.EscolaApp;
    const name = byId('input-reg-name').value.trim(), role = byId('select-reg-role').value, pin = byId('input-reg-pin').value.trim();
    const avatar = document.querySelector('#reg-avatar-picker .emoji-pick.selected')?.textContent.trim() || '🏡';
    if (!name || !pin) return showToast('Escreva o nome e o PIN da conta.');
    try {
      const result = await API.createAccount({ name, role, avatar, pin });
      byId('form-create-account').reset();
      completeAuthSession(result, `Conta criada. Olá, ${result.account.name}.`);
    } catch (error) { showToast(error.message || 'Não foi possível criar a conta.'); }
  }

  function openAccountProfileModal() {
    const account = window.EscolaApp.State.currentAccount;
    byId('input-edit-account-name').value = account.name;
    byId('input-edit-account-pin').value = '';
    document.querySelectorAll('#avatar-picker-emojis .emoji-pick').forEach(item => item.classList.toggle('selected', item.textContent.trim() === account.avatar));
    byId('modal-account-profile').classList.add('active');
  }

  async function saveAccountProfile() {
    const { State, API, showToast, applySchoolState, renderUI } = window.EscolaApp, account = State.currentAccount;
    const name = byId('input-edit-account-name').value.trim(), pin = byId('input-edit-account-pin').value.trim();
    const avatar = document.querySelector('#avatar-picker-emojis .emoji-pick.selected')?.textContent.trim() || account.avatar;
    if (!name) return showToast('O nome não pode ficar vazio.');
    try {
      const result = await API.updateAccount(account.id, { name, avatar, ...(pin ? { pin } : {}) });
      if (result?.state) applySchoolState(result.state);
      if (result?.account) State.currentAccount = result.account;
      byId('modal-account-profile').classList.remove('active');
      renderUI();
      showToast(pin ? 'Perfil e PIN atualizados.' : 'Perfil atualizado.');
    } catch (error) { showToast(error.message || 'Não foi possível salvar o perfil.'); }
  }

  function bindEmojiPicker(pickerId) {
    byId(pickerId).addEventListener('click', event => {
      const pick = event.target.closest('.emoji-pick');
      if (pick) byId(pickerId).querySelectorAll('.emoji-pick').forEach(item => item.classList.toggle('selected', item === pick));
    });
  }

  function setupAuthSessionListeners() {
    onClick('btn-switch-account', openAuthGateModal);
    onClick('btn-edit-profile', openAccountProfileModal);
    onClick('btn-save-account-profile', saveAccountProfile);
    onClick('btn-cancel-account-profile', () => byId('modal-account-profile').classList.remove('active'));
    onClick('btn-close-auth-gate', () => byId('modal-auth-gate').classList.remove('active'));
    onClick('auth-tab-login', () => toggleAuthModalTab('login'));
    onClick('auth-tab-register', () => toggleAuthModalTab('register'));
    byId('auth-accounts-grid').addEventListener('click', event => {
      const card = event.target.closest('.auth-account-card');
      if (card) selectAuthAccountCard(card.dataset.accountId);
    });
    byId('form-auth-login').addEventListener('submit', submitAccountLogin);
    byId('form-create-account').addEventListener('submit', submitAccountCreation);
    bindEmojiPicker('reg-avatar-picker');
    bindEmojiPicker('avatar-picker-emojis');
  }

  window.EscolaAuthSession = { initAuthSession, renderAccountHeader, setupAuthSessionListeners };
})();
