/**
 * Escola da Emma - Atualizações assinadas (Tauri Updater) e tela de Créditos e Licenças
 * Exposição global: window.EscolaUpdaterCredits = { renderUpdaterSection, openCreditsModal, scheduleSilentUpdateCheck, setupUpdaterCreditsListeners }
 * O modal de créditos lê o CREDITS.md embutido no aplicativo; no navegador usa um texto de aviso.
 */

(function () {
  'use strict';

  const SILENT_CHECK_DELAY_MS = 6000;
  let cachedAppInfo = null;
  let silentCheckScheduled = false;

  function byId(id) { return document.getElementById(id); }
  function isInstalledApp() { return Boolean(window.__TAURI__?.core?.invoke); }

  async function fetchAppInfoSafe() {
    if (cachedAppInfo) return cachedAppInfo;
    try {
      cachedAppInfo = await window.EscolaApp.API.getAppInfo();
    } catch (_) {
      cachedAppInfo = {
        version: '0.1.0',
        license: 'MIT',
        creditsMarkdown: '# Créditos e licenças de terceiros\n\n> Abra pelo aplicativo instalado ou consulte o arquivo `CREDITS.md` na raiz do repositório.'
      };
    }
    return cachedAppInfo;
  }

  function formatInlineMarkdown(rawText) {
    const { escapeHtml } = window.EscolaApp;
    let html = escapeHtml(rawText);
    html = html.replace(/`([^`]+)`/g, '<code>$1</code>');
    html = html.replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>');
    html = html.replace(/\*([^*]+)\*/g, '<em>$1</em>');
    return html.replace(/\[([^\]]+)\]\((https?:\/\/[^)]+)\)/g, '<span class="credits-link"><strong>$1</strong> <small>($2)</small></span>');
  }

  function parseTableRow(line) {
    return line.trim().replace(/^\|/, '').replace(/\|$/, '').split('|').map(cell => cell.trim());
  }

  function isTableDivider(line) {
    const trimmed = line.trim();
    return trimmed.startsWith('|') && /^[\|\s:\-]+$/.test(trimmed);
  }

  function buildCreditsTableHTML(rows) {
    if (rows.length === 0) return '';
    const head = `<thead><tr>${rows[0].map(c => `<th>${formatInlineMarkdown(c)}</th>`).join('')}</tr></thead>`;
    const body = rows.slice(1).map(r => `<tr>${r.map(c => `<td>${formatInlineMarkdown(c)}</td>`).join('')}</tr>`).join('');
    return `<div class="credits-table-wrap"><table class="credits-table">${head}<tbody>${body}</tbody></table></div>`;
  }

  function renderMarkdownBlock(lines, startIndex) {
    const line = lines[startIndex].trim();
    if (!line) return { html: '', nextIndex: startIndex + 1 };
    if (line.startsWith('|')) {
      const rows = [];
      let idx = startIndex;
      while (idx < lines.length && lines[idx].trim().startsWith('|')) {
        if (!isTableDivider(lines[idx])) rows.push(parseTableRow(lines[idx]));
        idx += 1;
      }
      return { html: buildCreditsTableHTML(rows), nextIndex: idx };
    }
    if (line.startsWith('- ')) {
      const items = [];
      let idx = startIndex;
      while (idx < lines.length && lines[idx].trim().startsWith('- ')) {
        items.push(`<li>${formatInlineMarkdown(lines[idx].trim().slice(2))}</li>`);
        idx += 1;
      }
      return { html: `<ul class="credits-list">${items.join('')}</ul>`, nextIndex: idx };
    }
    if (line.startsWith('## ')) return { html: `<h4 class="credits-h2">${formatInlineMarkdown(line.slice(3))}</h4>`, nextIndex: startIndex + 1 };
    if (line.startsWith('# ')) return { html: `<h3 class="credits-h1">${formatInlineMarkdown(line.slice(2))}</h3>`, nextIndex: startIndex + 1 };
    if (line.startsWith('> ')) return { html: `<blockquote class="credits-blockquote">${formatInlineMarkdown(line.slice(2))}</blockquote>`, nextIndex: startIndex + 1 };
    return { html: `<p class="credits-paragraph">${formatInlineMarkdown(line)}</p>`, nextIndex: startIndex + 1 };
  }

  function renderCreditsMarkdown(markdown) {
    const lines = String(markdown || '').split(/\r?\n/);
    const chunks = [];
    for (let i = 0; i < lines.length;) {
      const result = renderMarkdownBlock(lines, i);
      if (result.html) chunks.push(result.html);
      i = result.nextIndex;
    }
    return chunks.join('');
  }

  function ensureCreditsModalElement() {
    let backdrop = byId('modal-credits');
    if (backdrop) return backdrop;
    backdrop = document.createElement('div');
    backdrop.id = 'modal-credits';
    backdrop.className = 'modal-backdrop';
    backdrop.innerHTML = `<div class="credits-modal-card">
      <div class="credits-modal-header">
        <div><h3>📜 Créditos e Licenças</h3><p class="text-muted" id="credits-app-meta"></p></div>
        <button type="button" class="btn-icon-soft" id="btn-close-credits">Fechar</button>
      </div>
      <div class="credits-modal-body" id="credits-modal-body"></div>
    </div>`;
    document.body.appendChild(backdrop);
    backdrop.addEventListener('click', event => {
      if (event.target === backdrop || event.target.id === 'btn-close-credits') closeCreditsModal();
    });
    return backdrop;
  }

  function closeCreditsModal() {
    byId('modal-credits')?.classList.remove('active');
  }

  async function openCreditsModal() {
    window.EscolaApp.Sound.playClick();
    const modal = ensureCreditsModalElement();
    const info = await fetchAppInfoSafe();
    const meta = byId('credits-app-meta'), body = byId('credits-modal-body');
    if (meta) meta.textContent = `Escola da Emma v${info.version} · Licença ${info.license}`;
    if (body) body.innerHTML = renderCreditsMarkdown(info.creditsMarkdown);
    modal.classList.add('active');
  }

  async function renderUpdaterSection() {
    const label = byId('app-version-label'), checkBtn = byId('btn-check-update');
    if (checkBtn) checkBtn.disabled = !isInstalledApp();
    if (!label) return;
    const info = await fetchAppInfoSafe();
    label.textContent = `Versão atual: v${info.version} · Licença ${info.license}`;
  }

  function formatBytesProgress(downloaded, total) {
    const mbDone = (downloaded / (1024 * 1024)).toFixed(1);
    if (!total) return `${mbDone} MB baixados...`;
    const pct = Math.min(100, Math.round((downloaded / total) * 100));
    return `Baixando atualização: ${pct}% (${mbDone} MB)`;
  }

  async function installUpdateFromButton(button) {
    const statusBox = byId('updater-status-box');
    const listen = window.__TAURI__?.event?.listen;
    let unlisten = null;
    button.disabled = true;
    button.textContent = '⏳ Baixando atualização...';
    try {
      if (listen) {
        unlisten = await listen('update-download-progress', event => {
          if (statusBox) statusBox.textContent = formatBytesProgress(event.payload.downloaded || 0, event.payload.total);
        });
      }
      await window.EscolaApp.API.installAppUpdate();
    } catch (err) {
      button.disabled = false;
      button.textContent = '⬇️ Tentar instalar novamente';
      window.EscolaApp.showToast(`⚠️ ${err.message}`);
    } finally {
      if (typeof unlisten === 'function') unlisten();
    }
  }

  function renderAvailableUpdate(statusBox, result) {
    const { escapeHtml } = window.EscolaApp;
    const notes = result.notes ? `<p class="text-muted">${escapeHtml(result.notes)}</p>` : '';
    statusBox.innerHTML = `<div class="updater-available-box">
      <strong>✨ Nova versão disponível: v${escapeHtml(result.version)}</strong>${notes}
      <button type="button" class="btn-auto-dialog" id="btn-install-update">⬇️ Baixar e instalar v${escapeHtml(result.version)}</button>
    </div>`;
    byId('btn-install-update')?.addEventListener('click', event => installUpdateFromButton(event.currentTarget));
  }

  async function checkForUpdatesFromButton(button) {
    const statusBox = byId('updater-status-box');
    if (!statusBox) return;
    button.disabled = true;
    button.textContent = '⏳ Verificando...';
    statusBox.textContent = 'Consultando o servidor de atualizações...';
    try {
      const result = await window.EscolaApp.API.checkAppUpdate();
      if (result.available) renderAvailableUpdate(statusBox, result);
      else statusBox.textContent = `✅ O aplicativo já está na versão mais recente (v${result.currentVersion}).`;
    } catch (err) {
      statusBox.textContent = `⚠️ ${err.message}`;
    } finally {
      button.disabled = !isInstalledApp();
      button.textContent = '🔍 Procurar atualização';
    }
  }

  function scheduleSilentUpdateCheck() {
    if (!isInstalledApp() || silentCheckScheduled) return;
    silentCheckScheduled = true;
    setTimeout(async () => {
      try {
        const res = await window.EscolaApp.API.checkAppUpdate();
        if (res?.available) {
          window.EscolaApp.showToast(`✨ Nova versão v${res.version} disponível em Pais → Manutenção.`);
        }
      } catch (_) {}
    }, SILENT_CHECK_DELAY_MS);
  }

  function setupUpdaterCreditsListeners() {
    byId('btn-check-update')?.addEventListener('click', event => checkForUpdatesFromButton(event.currentTarget));
    byId('btn-open-credits-maintenance')?.addEventListener('click', openCreditsModal);
    byId('btn-open-credits-auth')?.addEventListener('click', openCreditsModal);
    window.addEventListener('keydown', event => {
      if (event.key === 'Escape') closeCreditsModal();
    });
  }

  window.EscolaUpdaterCredits = {
    renderUpdaterSection,
    openCreditsModal,
    scheduleSilentUpdateCheck,
    setupUpdaterCreditsListeners
  };
})();
