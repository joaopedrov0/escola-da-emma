/**
 * Escola da Emma - Sintetizador de Efeitos Sonoros e Vozes
 * Implementação puramente baseada na Web Audio API (sem arquivos de áudio externos).
 * Exposição global: window.EscolaSound
 */

(function () {
  'use strict';

  let audioCtx = null;
  let masterGain = null;

  // Inicialização segura do AudioContext (sob demanda na primeira interação)
  function getContext() {
    if (!audioCtx) {
      const AudioContextClass = window.AudioContext || window.webkitAudioContext;
      if (!AudioContextClass) {
        return null;
      }
      audioCtx = new AudioContextClass();

      // Master Gain para calibrar volume suave para crianças
      masterGain = audioCtx.createGain();
      masterGain.gain.setValueAtTime(0.32, audioCtx.currentTime);
      masterGain.connect(audioCtx.destination);
    }

    if (audioCtx.state === 'suspended') {
      audioCtx.resume().catch(() => {});
    }

    return audioCtx;
  }

  function playFilteredNoise({ duration, from, to, gain }) {
    const ctx = getContext();
    if (!ctx) return;
    try {
      const now = ctx.currentTime, samples = Math.max(1, Math.floor(ctx.sampleRate * duration));
      const buffer = ctx.createBuffer(1, samples, ctx.sampleRate), data = buffer.getChannelData(0);
      for (let i = 0; i < samples; i++) data[i] = (Math.random() * 2 - 1) * (1 - i / samples);
      const source = ctx.createBufferSource(), filter = ctx.createBiquadFilter(), amp = ctx.createGain();
      filter.type = 'bandpass';
      filter.Q.value = 0.9;
      filter.frequency.setValueAtTime(from, now);
      filter.frequency.exponentialRampToValueAtTime(to, now + duration);
      amp.gain.setValueAtTime(gain, now);
      amp.gain.exponentialRampToValueAtTime(0.0001, now + duration);
      source.buffer = buffer;
      source.connect(filter).connect(amp).connect(masterGain);
      source.start(now);
    } catch (err) {}
  }

  function playLowThump(startFreq, endFreq, duration, gain) {
    const ctx = getContext();
    if (!ctx) return;
    try {
      const now = ctx.currentTime, osc = ctx.createOscillator(), amp = ctx.createGain();
      osc.frequency.setValueAtTime(startFreq, now);
      osc.frequency.exponentialRampToValueAtTime(endFreq, now + duration);
      amp.gain.setValueAtTime(gain, now);
      amp.gain.exponentialRampToValueAtTime(0.0001, now + duration);
      osc.connect(amp).connect(masterGain);
      osc.start(now);
      osc.stop(now + duration + 0.02);
    } catch (err) {}
  }

  // Gravações CC0 em /audio (ver CREDITS.md). Se um arquivo faltar, cada som cai na versão sintetizada.
  const PAPER_SAMPLES = { focus: 'paper-focus', reveal: 'paper-reveal', fold: 'paper-fold', swap: 'paper-focus' };
  const INK_SAMPLES = ['ink-1', 'ink-2', 'ink-3', 'ink-4', 'ink-5'];
  const INK_ORDER = ['azul', 'preto', 'marrom', 'verde', 'roxo', 'vermelho', 'dourado'];
  const BOOK_SAMPLES = {
    slide: ['book-slide'], place: ['book-place'], open: ['book-open'], close: ['book-close'],
    flip: ['book-flip-1', 'book-flip-2', 'book-flip-3', 'book-flip-4']
  };
  const MAIL_SAMPLE_NAMES = [...new Set(Object.values(PAPER_SAMPLES)), ...INK_SAMPLES, ...Object.values(BOOK_SAMPLES).flat(), 'paper-rub', 'wax-melt'];
  const sampleBuffers = new Map();

  function loadSampleBuffer(ctx, name) {
    if (!sampleBuffers.has(name)) {
      const loading = fetch('/audio/' + name + '.ogg')
        .then(response => (response.ok ? response.arrayBuffer() : Promise.reject(new Error('sem arquivo'))))
        .then(data => ctx.decodeAudioData(data))
        .catch(() => null);
      sampleBuffers.set(name, loading);
    }
    return sampleBuffers.get(name);
  }

  function playSample(name, { gain = 0.7, rateJitter = 0.06, within = 0, align = 'start' }, fallback) {
    const ctx = getContext();
    if (!ctx) return;
    loadSampleBuffer(ctx, name).then(buffer => {
      if (!buffer) return fallback();
      const source = ctx.createBufferSource(), amp = ctx.createGain();
      source.buffer = buffer;
      source.playbackRate.value = 1 + (Math.random() * 2 - 1) * rateJitter;
      amp.gain.value = gain;
      source.connect(amp).connect(masterGain);
      source.start(ctx.currentTime + sampleStartOffset(buffer.duration, within, align));
    });
  }

  function sampleStartOffset(duration, within, align) {
    if (!within || align === 'start') return 0;
    const spare = Math.max(0, within - duration);
    return align === 'end' ? spare : spare / 2;
  }

  function playSynthBlup() {
    playLowThump(260, 640, 0.11, 0.22);
  }

  // Carrega estado de áudio do localStorage (padrão ativo)
  let isSoundEnabled = true;
  try {
    const saved = localStorage.getItem('escola_sound_enabled');
    if (saved !== null) {
      isSoundEnabled = saved === 'true';
    }
  } catch (e) {
    isSoundEnabled = true;
  }

  const EscolaSound = {
    get enabled() {
      return isSoundEnabled;
    },
    set enabled(val) {
      isSoundEnabled = Boolean(val);
      try {
        localStorage.setItem('escola_sound_enabled', isSoundEnabled ? 'true' : 'false');
      } catch (e) {}
    },

    /**
     * Alterna som ativado/desativado e persiste no localStorage
     * @returns {boolean} Novo estado de enabled
     */
    toggle() {
      this.enabled = !this.enabled;
      if (this.enabled) {
        this.playClick();
      }
      return this.enabled;
    },

    /**
     * Blip de fala estilo Animal Crossing / Undertale com variação aleatória de tom
     * @param {string} characterId Identificador do personagem
     */
    playVoiceBlip(characterId) {
      if (!this.enabled) return;
      const ctx = getContext();
      if (!ctx) return;

      try {
        const profile = window.EscolaSprites.getVoiceProfile(characterId);
        const now = ctx.currentTime;

        // Variação orgânica de frequência ao redor do voicePitch
        const jitter = (Math.random() * 2 - 1) * profile.jitter;
        const targetFreq = Math.max(120, profile.pitch + jitter);
        const duration = profile.duration;

        // Oscilador
        const osc = ctx.createOscillator();
        osc.type = profile.type;
        osc.frequency.setValueAtTime(targetFreq, now);
        // Pequena inflexão de pitch (queda suave de 3% no final) dá musicalidade à fala
        osc.frequency.linearRampToValueAtTime(targetFreq * 0.96, now + duration);

        // Filtro Passa-Baixa para deixar o som macio
        const filter = ctx.createBiquadFilter();
        filter.type = 'lowpass';
        filter.frequency.setValueAtTime(profile.filterFreq, now);

        // Envelope ADSR rápido e anti-estalo
        const gainNode = ctx.createGain();
        gainNode.gain.setValueAtTime(0.0001, now);
        // Ataque rápido (~4ms)
        gainNode.gain.linearRampToValueAtTime(profile.gain, now + 0.005);
        // Decay/Release suave
        gainNode.gain.exponentialRampToValueAtTime(0.0001, now + duration);

        // Roteamento de nós
        osc.connect(filter);
        filter.connect(gainNode);
        gainNode.connect(masterGain);

        osc.start(now);
        osc.stop(now + duration + 0.01);
      } catch (err) {
        // Falhas silenciosas de áudio nunca devem interromper a UI
      }
    },

    /**
     * Som de clique suave de botão da interface
     */
    playPaperRustle(kind = 'focus') {
      if (this.enabled) playSample(PAPER_SAMPLES[kind] || PAPER_SAMPLES.focus, { gain: 0.9 }, () => playFilteredNoise({ duration: 0.3, from: 2600, to: 5400, gain: 0.17 }));
    },

    playPaperRub() {
      if (this.enabled) playSample('paper-rub', { gain: 0.9, rateJitter: 0.08 }, () => playFilteredNoise({ duration: 0.4, from: 1800, to: 3400, gain: 0.14 }));
    },

    playInkDrop(inkId) {
      const index = Math.max(0, INK_ORDER.indexOf(inkId)) % INK_SAMPLES.length;
      if (this.enabled) playSample(INK_SAMPLES[index], { gain: 0.8, rateJitter: 0.04 }, playSynthBlup);
    },

    playWaxMelt() {
      if (this.enabled) playSample('wax-melt', { gain: 0.8, rateJitter: 0.04 }, () => playFilteredNoise({ duration: 0.4, from: 500, to: 250, gain: 0.12 }));
    },

    playBookSound(kind, within = 0, align = 'start') {
      const names = BOOK_SAMPLES[kind];
      if (!this.enabled || !names) return;
      const name = names[Math.floor(Math.random() * names.length)];
      const options = { gain: kind === 'open' ? 1 : 0.9, rateJitter: 0.04, within, align };
      playSample(name, options, () => playFilteredNoise({ duration: 0.25, from: 1200, to: 400, gain: 0.14 }));
    },

    playSoftWhoosh() {
      if (this.enabled) playFilteredNoise({ duration: 0.4, from: 250, to: 900, gain: 0.07 });
    },

    preloadMailSounds() {
      const ctx = getContext();
      if (ctx) MAIL_SAMPLE_NAMES.forEach(name => loadSampleBuffer(ctx, name));
    },

    playWaxCrack() {
      if (!this.enabled) return;
      playSample('paper-rub', { gain: 1, rateJitter: 0.05 }, () => {
        playFilteredNoise({ duration: 0.1, from: 2200, to: 900, gain: 0.34 });
        playLowThump(320, 140, 0.08, 0.2);
      });
    },

    playWaxPress() {
      if (!this.enabled) return;
      playLowThump(120, 55, 0.16, 0.5);
      playFilteredNoise({ duration: 0.1, from: 900, to: 300, gain: 0.22 });
    },

    playWhoosh() {
      if (this.enabled) playFilteredNoise({ duration: 0.55, from: 350, to: 2600, gain: 0.2 });
    },

    playClick() {
      if (!this.enabled) return;
      const ctx = getContext();
      if (!ctx) return;

      try {
        const now = ctx.currentTime;
        const osc = ctx.createOscillator();
        const gainNode = ctx.createGain();

        osc.type = 'sine';
        // Queda rápida de frequência (500Hz -> 280Hz em 35ms)
        osc.frequency.setValueAtTime(500, now);
        osc.frequency.exponentialRampToValueAtTime(280, now + 0.035);

        gainNode.gain.setValueAtTime(0.0001, now);
        gainNode.gain.linearRampToValueAtTime(0.24, now + 0.004);
        gainNode.gain.exponentialRampToValueAtTime(0.0001, now + 0.035);

        osc.connect(gainNode);
        gainNode.connect(masterGain);

        osc.start(now);
        osc.stop(now + 0.04);
      } catch (err) {}
    },

    /**
     * Som de escolha alegre de diálogo (duas notas ascendentes Mi -> Lá)
     */
    playChoice() {
      if (!this.enabled) return;
      const ctx = getContext();
      if (!ctx) return;

      try {
        const now = ctx.currentTime;
        const notes = [
          { freq: 659.25, start: 0, dur: 0.08 },     // E5
          { freq: 880.00, start: 0.065, dur: 0.12 }  // A5
        ];

        notes.forEach((n) => {
          const osc = ctx.createOscillator();
          const gainNode = ctx.createGain();

          osc.type = 'triangle';
          osc.frequency.setValueAtTime(n.freq, now + n.start);

          gainNode.gain.setValueAtTime(0.0001, now + n.start);
          gainNode.gain.linearRampToValueAtTime(0.26, now + n.start + 0.008);
          gainNode.gain.exponentialRampToValueAtTime(0.0001, now + n.start + n.dur);

          osc.connect(gainNode);
          gainNode.connect(masterGain);

          osc.start(now + n.start);
          osc.stop(now + n.start + n.dur + 0.01);
        });
      } catch (err) {}
    },

    /**
     * Som satisfatório de carimbo batendo seguido de um brilho de confirmação
     */
    playStamp() {
      if (!this.enabled) return;
      const ctx = getContext();
      if (!ctx) return;

      try {
        const now = ctx.currentTime;

        // 1. Pancada/Impacto do carimbo (grave e macio: 170Hz -> 45Hz)
        const punchOsc = ctx.createOscillator();
        const punchGain = ctx.createGain();

        punchOsc.type = 'sine';
        punchOsc.frequency.setValueAtTime(170, now);
        punchOsc.frequency.exponentialRampToValueAtTime(45, now + 0.07);

        punchGain.gain.setValueAtTime(0.0001, now);
        punchGain.gain.linearRampToValueAtTime(0.42, now + 0.004);
        punchGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.08);

        punchOsc.connect(punchGain);
        punchGain.connect(masterGain);

        punchOsc.start(now);
        punchOsc.stop(now + 0.09);

        // 2. Brilho agudo de aprovação que surge logo em seguida (chime a ~1568Hz / Sol 6)
        const shimmerDelay = 0.045;
        const shimmerOsc = ctx.createOscillator();
        const shimmerGain = ctx.createGain();

        shimmerOsc.type = 'triangle';
        shimmerOsc.frequency.setValueAtTime(1567.98, now + shimmerDelay);
        shimmerOsc.frequency.linearRampToValueAtTime(1760.00, now + shimmerDelay + 0.18);

        shimmerGain.gain.setValueAtTime(0.0001, now + shimmerDelay);
        shimmerGain.gain.linearRampToValueAtTime(0.25, now + shimmerDelay + 0.01);
        shimmerGain.gain.exponentialRampToValueAtTime(0.0001, now + shimmerDelay + 0.22);

        shimmerOsc.connect(shimmerGain);
        shimmerGain.connect(masterGain);

        shimmerOsc.start(now + shimmerDelay);
        shimmerOsc.stop(now + shimmerDelay + 0.24);
      } catch (err) {}
    },

    /**
     * Fanfarra de comemoração alegre de 4 notas ascendentes (Dó - Mi - Sol - Dó oitava)
     * Tocada ao entregar relatórios, acertar descobertas ou ganhar medalhas da Professora Emma!
     */
    playCelebration() {
      if (!this.enabled) return;
      const ctx = getContext();
      if (!ctx) return;

      try {
        const now = ctx.currentTime;
        // Acorde maior brilhante ascendente: C5 -> E5 -> G5 -> C6
        const fanfareNotes = [
          { freq: 523.25, start: 0.00, dur: 0.11, vol: 0.25 }, // C5
          { freq: 659.25, start: 0.10, dur: 0.11, vol: 0.27 }, // E5
          { freq: 783.99, start: 0.20, dur: 0.13, vol: 0.29 }, // G5
          { freq: 1046.50, start: 0.32, dur: 0.45, vol: 0.34 } // C6 (nota sustentada festiva)
        ];

        fanfareNotes.forEach((n) => {
          const noteTime = now + n.start;

          // Oscilador principal
          const osc = ctx.createOscillator();
          const gainNode = ctx.createGain();

          osc.type = 'triangle';
          osc.frequency.setValueAtTime(n.freq, noteTime);

          // Pequeno vibrato alegre na última nota longa
          if (n.dur > 0.3) {
            osc.frequency.linearRampToValueAtTime(n.freq * 1.006, noteTime + 0.2);
            osc.frequency.linearRampToValueAtTime(n.freq, noteTime + 0.4);
          }

          gainNode.gain.setValueAtTime(0.0001, noteTime);
          gainNode.gain.linearRampToValueAtTime(n.vol, noteTime + 0.012);
          gainNode.gain.exponentialRampToValueAtTime(0.0001, noteTime + n.dur);

          osc.connect(gainNode);
          gainNode.connect(masterGain);

          osc.start(noteTime);
          osc.stop(noteTime + n.dur + 0.02);

          // Se for a última nota alta, adiciona uma oitava sutil como brilho de sininho
          if (n.dur > 0.3) {
            const bellOsc = ctx.createOscillator();
            const bellGain = ctx.createGain();

            bellOsc.type = 'sine';
            bellOsc.frequency.setValueAtTime(n.freq * 2, noteTime); // C7 harmônico cintilante

            bellGain.gain.setValueAtTime(0.0001, noteTime);
            bellGain.gain.linearRampToValueAtTime(0.12, noteTime + 0.008);
            bellGain.gain.exponentialRampToValueAtTime(0.0001, noteTime + 0.38);

            bellOsc.connect(bellGain);
            bellGain.connect(masterGain);

            bellOsc.start(noteTime);
            bellOsc.stop(noteTime + 0.4);
          }
        });
      } catch (err) {}
    }
  };

  // Exposição global
  window.EscolaSound = EscolaSound;
})();
