/**
 * Escola da Emma - Sincronização entre computadores (seção da sub-aba Manutenção)
 * Exposição global: window.EscolaSyncStage = { renderSyncStage, setupSyncListeners }
 * Pareamento por código de 6 dígitos (válido 3 min, uma tentativa) e sync manual ou automático.
 */

(function () {
  'use strict';

  const FORGET_CONFIRM_TIMEOUT_MS = 4000;
  let pairingCountdownTimer = null;

  function byId(id) { return document.getElementById(id); }

  function isInstalledApp() {
    return Boolean(window.__TAURI__?.core?.invoke);
  }

  function describePeerSyncResult(result) {
    if (!result.ok) return `${result.deviceName}: ${result.message}`;
    const r = result.report;
    const extraIn = r.receivedPackAssets ? ` + ${r.receivedPackAssets} arq. de personagem` : '';
    const extraOut = r.sentPackAssets ? ` + ${r.sentPackAssets} arq. de personagem` : '';
    return `${result.deviceName}: recebidos ${r.receivedRecords} registros e ${r.receivedMedia} mídias${extraIn}; enviados ${r.sentRecords} e ${r.sentMedia}${extraOut}`;
  }

  function renderSyncLastOutcome(outcome) {
    const el = byId('sync-last-outcome');
    if (!el) return;
    if (!outcome) { el.textContent = 'Ainda não sincronizou nesta sessão.'; return; }
    const when = window.EscolaApp.formatDate(outcome.finishedAt);
    const lines = outcome.peers.length ? outcome.peers.map(describePeerSyncResult) : ['Nenhum computador pareado.'];
    el.textContent = `Última sincronização (${when}): ${lines.join(' · ')}`;
  }

  function buildSyncPeerItemHTML(peer) {
    const { escapeHtml } = window.EscolaApp;
    const address = peer.lastAddress ? escapeHtml(peer.lastAddress) : 'endereço desconhecido';
    return `<li class="sync-peer-item">
      <span>💻 <strong>${escapeHtml(peer.deviceName)}</strong> <span class="text-muted">(${address})</span></span>
      <button type="button" class="character-pack-remove-btn" data-forget-peer="${escapeHtml(peer.deviceId)}">Esquecer</button>
    </li>`;
  }

  function renderSyncPeerList(peers) {
    const list = byId('sync-peer-list');
    if (!list) return;
    list.innerHTML = peers.length
      ? peers.map(buildSyncPeerItemHTML).join('')
      : '<li class="text-muted">Nenhum computador pareado ainda.</li>';
  }

  function stopPairingCountdown() {
    clearInterval(pairingCountdownTimer);
    pairingCountdownTimer = null;
  }

  function renderPairingCodeBox(overview) {
    const box = byId('sync-pairing-code-box');
    if (!box) return;
    stopPairingCountdown();
    if (!overview.pairing) { box.innerHTML = ''; return; }
    const { escapeHtml } = window.EscolaApp;
    const primary = overview.primaryAddress
      ? `<span class="sync-primary-address">${escapeHtml(overview.primaryAddress)}</span>`
      : 'deste computador (não encontrei automaticamente)';
    const others = overview.otherAddresses.length
      ? `<p class="text-muted">Se não funcionar, tente: ${overview.otherAddresses.map(ip => `<code>${escapeHtml(ip)}</code>`).join(', ')}</p>`
      : '';
    let remaining = overview.pairing.expiresInSeconds;
    box.innerHTML = `<div class="sync-pairing-code">${escapeHtml(overview.pairing.code)}</div>
      <p>No outro computador, digite o IP ${primary} e este código.</p>${others}
      <p class="text-muted" id="sync-pairing-countdown"></p>
      <button type="button" class="btn btn-quiet" id="btn-sync-cancel-code">Cancelar</button>`;
    const tick = () => {
      const el = byId('sync-pairing-countdown');
      if (remaining <= 0) { stopPairingCountdown(); renderSyncStage(); return; }
      if (el) el.textContent = `Válido por mais ${remaining}s`;
      remaining -= 1;
    };
    tick();
    pairingCountdownTimer = setInterval(tick, 1000);
  }

  function renderDiscoveredPeersList(peers) {
    const list = byId('sync-discovered-list');
    if (!list) return;
    const { escapeHtml } = window.EscolaApp;
    if (!peers || !peers.length) {
      list.innerHTML = '<p class="text-muted">Nenhum outro computador detectado automaticamente agora — atualize a busca ou digite o IP abaixo.</p>';
      return;
    }
    list.innerHTML = peers.map(peer => `<button type="button" class="sync-discovered-btn" data-discovered-address="${escapeHtml(peer.address)}">
      <span>💻 <strong>${escapeHtml(peer.deviceName)}</strong></span>
      <span class="text-muted">${escapeHtml(peer.address)} · ${escapeHtml(peer.fingerprintPreview)}…</span>
    </button>`).join('');
  }

  function renderSyncOverview(overview) {
    const nameInput = byId('input-sync-device-name');
    if (nameInput && document.activeElement !== nameInput) nameInput.value = overview.deviceName;
    const summary = byId('sync-device-summary');
    if (summary) summary.textContent = `Identidade deste computador: ${overview.fingerprint}… · porta ${overview.port}`;
    renderSyncPeerList(overview.peers);
    renderDiscoveredPeersList(overview.discoveredPeers);
    renderSyncLastOutcome(overview.lastOutcome);
    renderPairingCodeBox(overview);
  }

  function renderSyncNotice() {
    const notice = byId('sync-browser-notice');
    if (notice) notice.style.display = isInstalledApp() ? 'none' : 'block';
  }

  async function renderSyncStage() {
    renderSyncNotice();
    if (!isInstalledApp()) return;
    try {
      renderSyncOverview(await window.EscolaApp.API.getSyncOverview());
    } catch (err) {
      window.EscolaApp.showToast(`${err.message}`);
    }
  }

  async function runSyncAction(action, successToast) {
    const { showToast } = window.EscolaApp;
    try {
      const res = await action();
      renderSyncOverview(res.overview || res);
      if (successToast) showToast(successToast(res));
      return res;
    } catch (err) {
      showToast(`${err.message}`);
      return null;
    }
  }

  async function syncNowFromButton(button) {
    button.disabled = true;
    button.textContent = 'Sincronizando...';
    const res = await runSyncAction(() => window.EscolaApp.API.syncNow());
    button.disabled = false;
    button.textContent = 'Sincronizar agora';
    if (res?.outcome) window.EscolaApp.showToast(res.outcome.peers.every(p => p.ok) ? 'Sincronizado!' : 'Algum computador não respondeu.');
  }

  async function submitSyncPairing(event) {
    event.preventDefault();
    const address = byId('input-sync-peer-address')?.value || '';
    const code = byId('input-sync-pair-code')?.value || '';
    const res = await runSyncAction(() => window.EscolaApp.API.pairSyncDevice(address, code), r => `Pareado com ${r.peer.deviceName}!`);
    if (!res) return;
    event.target.reset();
    // A primeira sincronização já sai junto, para o jogo receber as missões sem outro clique.
    const syncButton = byId('btn-sync-now');
    if (syncButton) await syncNowFromButton(syncButton);
  }

  function forgetSyncPeerFromButton(button) {
    if (button.dataset.confirming !== 'true') {
      button.dataset.confirming = 'true';
      button.textContent = 'Clique de novo para esquecer';
      setTimeout(() => { if (button.isConnected) { delete button.dataset.confirming; button.textContent = 'Esquecer'; } }, FORGET_CONFIRM_TIMEOUT_MS);
      return;
    }
    runSyncAction(() => window.EscolaApp.API.forgetSyncPeer(button.dataset.forgetPeer));
  }

  function setupSyncListeners() {
    const { API } = window.EscolaApp;
    byId('btn-sync-now')?.addEventListener('click', event => syncNowFromButton(event.currentTarget));
    byId('btn-sync-show-code')?.addEventListener('click', () => runSyncAction(() => API.openSyncPairing()));
    byId('sync-pairing-code-box')?.addEventListener('click', event => {
      if (event.target.id === 'btn-sync-cancel-code') runSyncAction(() => API.closeSyncPairing());
    });
    byId('form-sync-pair')?.addEventListener('submit', submitSyncPairing);
    byId('form-sync-rename')?.addEventListener('submit', event => {
      event.preventDefault();
      runSyncAction(() => API.renameSyncDevice(byId('input-sync-device-name').value), () => 'Nome salvo!');
    });
    byId('sync-peer-list')?.addEventListener('click', event => {
      const button = event.target.closest('[data-forget-peer]');
      if (button) forgetSyncPeerFromButton(button);
    });
    byId('btn-sync-refresh-discovery')?.addEventListener('click', () => renderSyncStage());
    byId('sync-discovered-list')?.addEventListener('click', event => {
      const button = event.target.closest('[data-discovered-address]');
      const addressInput = byId('input-sync-peer-address'), codeInput = byId('input-sync-pair-code');
      if (!button || !addressInput) return;
      addressInput.value = button.dataset.discoveredAddress || '';
      codeInput?.focus();
    });
  }

  window.EscolaSyncStage = { renderSyncStage, setupSyncListeners };
})();
