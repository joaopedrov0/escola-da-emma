/**
 * Escola da Emma - Contas do app dos pais (window.EscolaAuthSession)
 * Só contas de pais e admin entram aqui (a aluna usa o jogo, sem login). Entrar é tocar na conta (sem PIN:
 * o app dos pais e o jogo são programas separados), criar conta e "Meu perfil". Separação de interface.
 */
(function () {
  'use strict';

  const STORAGE_KEY_ACCOUNT = 'escola_active_account_id';
  const ADULT_ROLES = { pais: 'Pais', admin: 'Admin' };
  const byId = id => document.getElementById(id);
  const onClick = (id, fn) => byId(id).addEventListener('click', fn);
  const isAdultAccount = account => Boolean(account && ADULT_ROLES[account.role]);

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
    const { escapeHtml, State } = window.EscolaApp, accounts = listAdultAccounts();
    byId('auth-accounts-grid').innerHTML = accounts.map(account => `<button type="button" class="auth-account-card ${account.id === State.currentAccount?.id ? 'selected' : ''}" data-account-id="${escapeHtml(account.id)}">
      <span class="auth-card-avatar">${escapeHtml(account.avatar || '')}</span><span class="auth-card-info"><strong>${escapeHtml(account.name)}</strong>
      <span class="role-badge-pill role-${escapeHtml(account.role)}">${ADULT_ROLES[account.role]}</span></span></button>`).join('')
      || '<p class="text-muted">Nenhuma conta de pais ainda. Crie uma na aba ao lado.</p>';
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

  async function enterAccount(accountId) {
    const { API, showToast } = window.EscolaApp;
    try {
      const result = await API.loginAccount(accountId);
      completeAuthSession(result, `Olá, ${result.account.name}.`);
    } catch (error) { showToast(error.message || 'Não foi possível entrar nesta conta.'); }
  }

  async function submitAccountCreation(event) {
    event.preventDefault();
    const { API, showToast } = window.EscolaApp;
    const name = byId('input-reg-name').value.trim(), role = byId('select-reg-role').value;
    const avatar = document.querySelector('#reg-avatar-picker .emoji-pick.selected')?.textContent.trim() || '🏡';
    if (!name) return showToast('Escreva o nome da conta.');
    try {
      const result = await API.createAccount({ name, role, avatar });
      byId('form-create-account').reset();
      completeAuthSession(result, `Conta criada. Olá, ${result.account.name}.`);
    } catch (error) { showToast(error.message || 'Não foi possível criar a conta.'); }
  }

  function openAccountProfileModal() {
    const account = window.EscolaApp.State.currentAccount;
    byId('input-edit-account-name').value = account.name;
    document.querySelectorAll('#avatar-picker-emojis .emoji-pick').forEach(item => item.classList.toggle('selected', item.textContent.trim() === account.avatar));
    byId('modal-account-profile').classList.add('active');
  }

  async function saveAccountProfile() {
    const { State, API, showToast, applySchoolState, renderUI } = window.EscolaApp, account = State.currentAccount;
    const name = byId('input-edit-account-name').value.trim();
    const avatar = document.querySelector('#avatar-picker-emojis .emoji-pick.selected')?.textContent.trim() || account.avatar;
    if (!name) return showToast('O nome não pode ficar vazio.');
    try {
      const result = await API.updateAccount(account.id, { name, avatar });
      if (result?.state) applySchoolState(result.state);
      if (result?.account) State.currentAccount = result.account;
      byId('modal-account-profile').classList.remove('active');
      renderUI();
      showToast('Perfil atualizado.');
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
      if (card) enterAccount(card.dataset.accountId);
    });
    byId('form-create-account').addEventListener('submit', submitAccountCreation);
    bindEmojiPicker('reg-avatar-picker');
    bindEmojiPicker('avatar-picker-emojis');
  }

  window.EscolaAuthSession = { initAuthSession, renderAccountHeader, setupAuthSessionListeners };
})();
