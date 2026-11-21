/**
 * Escola da Emma - Manutenção (sub-aba dos Pais/Admin)
 * Exposição global: window.EscolaMaintenanceStage = { setupMaintenanceListeners }
 * Importa o db.json do servidor Node legado (e as mídias da pasta uploads ao lado dele).
 */

(function () {
  'use strict';

  function describeLegacyImportSummary(res) {
    const parts = Object.entries(res.imported || {}).map(([collection, count]) => `${collection}: ${count}`);
    const media = `mídias copiadas: ${res.copiedMedia || 0}`;
    const skipped = res.skipped ? `, ignorados: ${res.skipped}` : '';
    return `${parts.join(', ')}; ${media}${skipped}`;
  }

  async function importLegacyDatabaseFromPicker() {
    const { API, Sound, showToast, applySchoolState, renderUI } = window.EscolaApp;
    const sourcePath = await API.pickLegacyDatabaseFile();
    if (!sourcePath) return;
    const resultEl = document.getElementById('legacy-import-result');
    try {
      const res = await API.importLegacyDatabase(sourcePath);
      if (res?.state) applySchoolState(res.state);
      renderUI();
      if (resultEl) resultEl.textContent = `✅ Importado — ${describeLegacyImportSummary(res)}`;
      Sound.playCelebration();
      showToast('📦 Dados antigos importados!');
    } catch (err) {
      if (resultEl) resultEl.textContent = `⚠️ ${err.message}`;
      showToast(`⚠️ Importação recusada: ${err.message}`);
    }
  }

  function setupMaintenanceListeners() {
    document.getElementById('btn-import-legacy-database')?.addEventListener('click', importLegacyDatabaseFromPicker);
  }

  window.EscolaMaintenanceStage = { setupMaintenanceListeners };
})();
