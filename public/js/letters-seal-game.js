/**
 * Escola da Emma - Jogo do selo de cera (window.EscolaSealGame)
 * Segure o botão para derreter a cera; ao completar, o selo é pressionado no papel.
 * Funciona com mouse, toque e teclado (Enter ou Espaço selam automaticamente).
 */

(function () {
  'use strict';

  const HOLD_SECONDS = 1.1;
  const PAD_SIZE_PX = 92;

  function buildPuddleSVG(color) {
    return `<svg class="seal-puddle-svg" viewBox="0 0 100 100" aria-hidden="true">
      <defs><radialGradient id="puddle-fill" cx="38%" cy="32%" r="75%"><stop offset="0" stop-color="${color}" stop-opacity=".75"/><stop offset=".6" stop-color="${color}"/><stop offset="1" stop-color="#000" stop-opacity=".45"/></radialGradient></defs>
      <circle class="seal-ring" cx="50" cy="50" r="46" fill="none" stroke="#ffe28a" stroke-width="3.5" stroke-linecap="round" stroke-dasharray="289" stroke-dashoffset="289" transform="rotate(-90 50 50)" opacity=".9"/>
      <ellipse class="wax-puddle" cx="50" cy="50" rx="0" ry="0" fill="url(#puddle-fill)" stroke="rgba(0,0,0,.3)" stroke-width="1"/></svg>`;
  }

  function spawnStampSparks(host, centerX, centerY) {
    const gsap = window.gsap;
    if (!gsap) return;
    for (let i = 0; i < 8; i++) {
      const spark = document.createElement('div');
      spark.className = 'seal-sparkle';
      spark.innerHTML = '<svg viewBox="0 0 24 24" width="100%" height="100%"><path d="M12 1l2.6 8.4L23 12l-8.4 2.6L12 23l-2.6-8.4L1 12l8.4-2.6z" fill="currentColor"/></svg>';
      spark.style.left = `${centerX}px`;
      spark.style.top = `${centerY}px`;
      host.appendChild(spark);
      const angle = (i / 8) * Math.PI * 2;
      gsap.to(spark, { x: Math.cos(angle) * 70, y: Math.sin(angle) * 70, scale: 0.2, opacity: 0, rotation: 120, duration: 0.7, ease: 'power2.out', onComplete: () => spark.remove() });
    }
  }

  function playStampDown(pad, finalSealHtml, onStamped) {
    const gsap = window.gsap, Sound = window.EscolaApp.Sound;
    pad.classList.add('is-stamping');
    pad.innerHTML = finalSealHtml;
    Sound.playWaxPress();
    if (!gsap) return onStamped();
    gsap.fromTo(pad.firstElementChild, { scale: 1.7, y: -26, rotation: -14, opacity: 0.6 }, {
      scale: 1, y: 0, rotation: 0, opacity: 1, duration: 0.28, ease: 'back.in(1.4)',
      onComplete: () => {
        const rect = pad.getBoundingClientRect(), host = pad.offsetParent || document.body, hostRect = host.getBoundingClientRect();
        spawnStampSparks(host, rect.left - hostRect.left + rect.width / 2, rect.top - hostRect.top + rect.height / 2);
        gsap.fromTo(pad, { scale: 1.06 }, { scale: 1, duration: 0.25, ease: 'elastic.out(1,.5)', onComplete: onStamped });
      }
    });
  }

  function start({ host, centerX, centerY, color, emblem, seed, size = PAD_SIZE_PX, onStamped }) {
    const gsap = window.gsap, Art = window.EscolaLettersArt, pad = document.createElement('button');
    pad.type = 'button';
    pad.className = 'seal-pad';
    pad.setAttribute('aria-label', 'Segure para derreter a cera e fazer o selo');
    pad.style.cssText = `left:${centerX - size / 2}px;top:${centerY - size / 2}px;width:${size}px;height:${size}px`;
    pad.innerHTML = buildPuddleSVG(color);
    host.appendChild(pad);
    const progress = { value: 0 }, puddle = pad.querySelector('.wax-puddle'), ring = pad.querySelector('.seal-ring');
    let holdTween = null, finished = false;
    const render = () => {
      const wobble = Math.sin(performance.now() / 90) * 0.05, radius = 6 + progress.value * 34;
      puddle.setAttribute('rx', radius * (1 + wobble));
      puddle.setAttribute('ry', radius * (1 - wobble));
      ring.setAttribute('stroke-dashoffset', 289 * (1 - progress.value));
    };
    const finish = () => {
      if (finished) return;
      finished = true;
      playStampDown(pad, Art.buildWaxSealSVG({ emblem, color, seed, size }), () => onStamped(pad));
    };
    const begin = () => {
      if (finished || !gsap) return finish();
      window.EscolaApp.Sound.playWaxMelt();
      holdTween = gsap.to(progress, { value: 1, duration: HOLD_SECONDS, ease: 'none', onUpdate: render, onComplete: finish });
    };
    const release = () => { if (!finished && holdTween) holdTween.timeScale(-2.4); };
    pad.addEventListener('pointerdown', event => { event.preventDefault(); begin(); });
    ['pointerup', 'pointerleave', 'pointercancel'].forEach(name => pad.addEventListener(name, release));
    pad.addEventListener('keydown', event => { if (event.key === 'Enter' || event.key === ' ') { event.preventDefault(); finish(); } });
    pad.focus({ preventScroll: true });
    return { pad, cancel: () => { finished = true; holdTween?.kill(); pad.remove(); } };
  }

  window.EscolaSealGame = { start };
})();
