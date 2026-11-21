/**
 * Escola da Emma - Desbloqueios do Correio (window.EscolaLettersUnlocks)
 * Avalia a regra `unlock` de cada item dos catálogos (papéis, tintas, letras, selos e adesivos).
 * Regra: null (livre) | { badge: "<id da medalha>" } | { reports: <quantidade de relatórios> }.
 */
(function () {
  'use strict';

  function hasUnlockedBadge(badgeId) {
    const badges = window.EscolaApp.State.badges || [];
    return badges.some(badge => badge.id === badgeId && badge.unlocked);
  }

  function isUnlocked(unlock) {
    if (!unlock) return true;
    const reportCount = (window.EscolaApp.State.reports || []).length;
    if (unlock.badge && !hasUnlockedBadge(unlock.badge)) return false;
    return !(unlock.reports && reportCount < unlock.reports);
  }

  function describeUnlock(unlock) {
    if (!unlock) return 'Livre desde o início';
    if (unlock.badge) {
      const badge = (window.EscolaApp.State.badges || []).find(item => item.id === unlock.badge);
      return `Ganhe a medalha ${badge?.title || 'especial'}`;
    }
    return `Publique ${unlock.reports} ${unlock.reports === 1 ? 'relatório' : 'relatórios'}`;
  }

  window.EscolaLettersUnlocks = { isUnlocked, describeUnlock };
})();
