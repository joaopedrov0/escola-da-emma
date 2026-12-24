/**
 * Escola da Emma - Manutenção (sub-aba dos Pais/Admin)
 * Exposição global: window.EscolaMaintenanceStage = { setupMaintenanceListeners, renderMaintenanceStage }
 * O nome da exploradora (vai para o jogo na sincronização) e a importação do db.json do servidor Node
 * legado (e das mídias da pasta uploads ao lado dele).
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
    const { API, showToast, applySchoolState, renderUI } = window.EscolaApp;
    const sourcePath = await API.pickLegacyDatabaseFile();
    if (!sourcePath) return;
    const resultEl = document.getElementById('legacy-import-result');
    try {
      const res = await API.importLegacyDatabase(sourcePath);
      if (res?.state) applySchoolState(res.state);
      renderUI();
      if (resultEl) resultEl.textContent = `Importado — ${describeLegacyImportSummary(res)}`;
      showToast('Dados antigos importados!');
    } catch (err) {
      if (resultEl) resultEl.textContent = `${err.message}`;
      showToast(`Importação recusada: ${err.message}`);
    }
  }

  /** Não troca o que os pais estão digitando: só enche o campo quando ele não está em uso. */
  function renderMaintenanceStage() {
    const input = document.getElementById('input-student-name');
    if (input && document.activeElement !== input) input.value = window.EscolaApp.State.student?.name || '';
  }

  async function saveStudentName(event) {
    event.preventDefault();
    const { API, showToast, applySchoolState, renderUI } = window.EscolaApp;
    const name = document.getElementById('input-student-name').value.trim();
    if (!name) return showToast('Escreva o nome dela.');
    try {
      const res = await API.updateStudentName(name);
      if (res?.state) applySchoolState(res.state);
      document.getElementById('input-student-name').blur();
      renderUI();
      showToast(`Nome salvo: ${name}. Ele chega ao jogo na próxima sincronização.`);
    } catch (err) {
      showToast(`Não deu para salvar o nome: ${err.message || err}`);
    }
  }

  function setupMaintenanceListeners() {
    document.getElementById('btn-import-legacy-database')?.addEventListener('click', importLegacyDatabaseFromPicker);
    document.getElementById('form-student-name')?.addEventListener('submit', saveStudentName);
  }

  window.EscolaMaintenanceStage = { setupMaintenanceListeners, renderMaintenanceStage };
})();
