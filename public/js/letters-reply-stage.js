/**
 * Escola da Emma - Resposta do personagem (window.EscolaLettersReply)
 * O admin escreve sobre o papel timbrado do personagem e sela segurando o botão.
 * Assinatura, brasão e selo de cera vêm do perfil de carta do personagem.
 */

(function () {
  'use strict';

  let current = null;

  function setLocked(locked) {
    current.actions.querySelectorAll('button').forEach(button => { button.disabled = locked && button.id !== 'reader-close'; });
    const textarea = current.stage.querySelector('#reply-body');
    if (textarea) textarea.readOnly = locked;
  }

  function revealSealSlot() {
    const slot = current.stage.querySelector('.sheet-seal-reply');
    if (slot) slot.style.visibility = 'visible';
  }

  async function finishSending(pad, replyText) {
    const { API, applySchoolState, showToast, Sound } = window.EscolaApp, { letter } = current;
    try {
      const res = await API.replyLetter(letter.id, replyText);
      if (res?.state) applySchoolState(res.state);
      pad.remove();
      revealSealSlot();
      window.EscolaStudioStage?.launchCelebrationConfetti?.();
      Sound.playCelebration();
      document.getElementById('reader-hint').textContent = 'Resposta lacrada e enviada!';
      showToast('Resposta enviada!');
      detach(false);
      window.EscolaLettersDesk.refreshAfterDataChange();
    } catch (err) {
      pad.remove();
      revealSealSlot();
      showToast(err.message || 'Não deu para enviar a resposta.');
      setLocked(false);
    }
  }

  function startSealing() {
    const replyText = current.stage.querySelector('#reply-body')?.value.trim();
    if (!replyText) return window.EscolaApp.showToast('Escreva a resposta antes de lacrar.');
    const profile = window.EscolaLettersCatalog.getCharacterLetterProfile(current.letter.toCharacterId || 'professora_emma');
    const slot = current.stage.querySelector('.sheet-seal-reply'), slotRect = slot.getBoundingClientRect(), stageRect = current.stage.getBoundingClientRect();
    slot.style.visibility = 'hidden';
    setLocked(true);
    document.getElementById('reader-hint').textContent = 'Segure o selo para derreter a cera!';
    window.EscolaSealGame.start({
      host: current.stage, centerX: slotRect.left - stageRect.left + slotRect.width / 2, centerY: slotRect.top - stageRect.top + slotRect.height / 2,
      size: slotRect.width, color: profile.sealColor, emblem: profile.sealEmblem, seed: current.letter.id, onStamped: pad => finishSending(pad, replyText)
    });
  }

  function onActionsClick(event) {
    if (event.target.closest('#reply-send')) startSealing();
  }

  function attach({ letter, role, stage, actions }) {
    detach(true);
    if (role !== 'admin' || letter.status === 'respondida') return;
    current = { letter, stage, actions };
    actions.insertAdjacentHTML('afterbegin', '<button type="button" class="mail-button" id="reply-send">Lacrar e enviar</button>');
    actions.addEventListener('click', onActionsClick);
  }

  function detach(removeControls = true) {
    if (!current) return;
    current.actions.removeEventListener('click', onActionsClick);
    const sendButton = current.actions.querySelector('#reply-send');
    if (removeControls) sendButton?.remove();
    else if (sendButton) sendButton.disabled = true;
    current = null;
  }

  window.EscolaLettersReply = { attach, detach };
})();
