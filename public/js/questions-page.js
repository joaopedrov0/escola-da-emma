/**
 * Escola da Emma - Página Perguntas do app dos pais (window.EscolaQuestionsPage)
 * As perguntas que ela pregou no mural da casa, as pendentes primeiro. Uma pendente pode virar missão.
 */
(function () {
  'use strict';

  const CONVERTED_STATUS = 'transformada_em_missao';
  const esc = value => window.EscolaApp.escapeHtml(value);
  const isPending = question => question.status !== CONVERTED_STATUS;

  function countPendingQuestions() {
    return window.EscolaApp.State.questions.filter(isPending).length;
  }

  function buildQuestionRowHTML(question) {
    const { formatDate } = window.EscolaApp, pending = isPending(question);
    const action = pending ? `<button type="button" class="btn" data-convert-question="${esc(question.id)}">Transformar em missão</button>` : '';
    return `<li class="admin-list-row"><div class="admin-list-main"><p>"${esc(question.questionText || '')}"</p>
      <span class="text-muted">${esc(formatDate(question.createdAt))}</span></div>
      <span class="status-pill ${pending ? 'is-attention' : 'is-done'}">${pending ? 'No mural' : 'Virou missão'}</span>${action}</li>`;
  }

  function renderQuestionsPage() {
    const questions = [...window.EscolaApp.State.questions].reverse().sort((a, b) => isPending(b) - isPending(a));
    document.getElementById('questions-list').innerHTML = questions.map(buildQuestionRowHTML).join('')
      || '<li class="admin-list-empty">Nenhuma pergunta ainda. Ela prega perguntas no mural da casa.</li>';
  }

  function setupQuestionsPage() {
    document.getElementById('questions-list').addEventListener('click', event => {
      const button = event.target.closest('[data-convert-question]');
      if (!button) return;
      const question = window.EscolaApp.State.questions.find(item => item.id === button.dataset.convertQuestion);
      if (question) window.EscolaMissionsPage.startMissionFromQuestion(question);
    });
  }

  window.EscolaQuestionsPage = { setupQuestionsPage, renderQuestionsPage, countPendingQuestions };
})();
