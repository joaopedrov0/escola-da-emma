/**
 * Escola da Emma - Módulo de Sprites: Astro (Robô) & Jardineiro Bento
 * Sprites vetoriais procedurais expressivos (SVG).
 */

(function () {
  'use strict';

  window.EscolaCharacterRenderers = window.EscolaCharacterRenderers || {};

  const SVG_DEFS = `
    <defs>
      <filter id="escola-soft-shadow" x="-15%" y="-15%" width="130%" height="130%">
        <feDropShadow dx="0" dy="4" stdDeviation="4" flood-color="#0f172a" flood-opacity="0.12" />
      </filter>
      <filter id="escola-glow-cyan" x="-25%" y="-25%" width="150%" height="150%">
        <feGaussianBlur stdDeviation="3" result="blur" />
        <feComposite in="SourceGraphic" in2="blur" operator="over" />
      </filter>
      <filter id="escola-glow-gold" x="-25%" y="-25%" width="150%" height="150%">
        <feGaussianBlur stdDeviation="2.5" result="blur" />
        <feComposite in="SourceGraphic" in2="blur" operator="over" />
      </filter>
      <linearGradient id="grad-astro-body" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" stop-color="#f8fafc" /><stop offset="100%" stop-color="#cbd5e1" />
      </linearGradient>
      <linearGradient id="grad-astro-visor" x1="0%" y1="0%" x2="0%" y2="100%">
        <stop offset="0%" stop-color="#0f172a" /><stop offset="100%" stop-color="#1e293b" />
      </linearGradient>
      <linearGradient id="grad-bento-hat" x1="0%" y1="0%" x2="0%" y2="100%">
        <stop offset="0%" stop-color="#fef08a" /><stop offset="100%" stop-color="#eab308" />
      </linearGradient>
    </defs>
  `;

  const ASTRO_EXPRESSIONS = ['neutro', 'curioso', 'surpreso', 'feliz'];
  const BENTO_EXPRESSIONS = ['sorrindo', 'curioso', 'surpreso'];

  function renderAstroRobo(expression) {
    const expr = ASTRO_EXPRESSIONS.includes(expression) ? expression : 'neutro';
    let visorContent = '';
    let antennaGlow = '#38bdf8';
    let antennaExtras = '';

    switch (expr) {
      case 'curioso':
        antennaGlow = '#facc15';
        antennaExtras = `<path d="M 120 22 Q 134 16 138 28" fill="none" stroke="#facc15" stroke-width="2" stroke-linecap="round" opacity="0.8" />`;
        visorContent = `
          <circle cx="95" cy="120" r="12" fill="#38bdf8" filter="url(#escola-glow-cyan)" />
          <circle cx="95" cy="120" r="6" fill="#0f172a" />
          <circle cx="138" cy="120" r="7" fill="#38bdf8" filter="url(#escola-glow-cyan)" />
          <circle cx="138" cy="120" r="3.5" fill="#0f172a" />
          <path d="M 112 136 L 126 134" stroke="#22d3ee" stroke-width="3" stroke-linecap="round" filter="url(#escola-glow-cyan)" />
          <text x="148" y="112" font-family="'Courier New', monospace" font-size="14" font-weight="bold" fill="#facc15">?</text>
        `;
        break;

      case 'surpreso':
        antennaGlow = '#ec4899';
        antennaExtras = `
          <circle cx="120" cy="28" r="14" fill="none" stroke="#ec4899" stroke-width="1.8" opacity="0.7" />
          <circle cx="120" cy="28" r="20" fill="none" stroke="#ec4899" stroke-width="1.2" opacity="0.4" />
        `;
        visorContent = `
          <g filter="url(#escola-glow-cyan)">
            <rect x="94" y="110" width="5" height="13" rx="2.5" fill="#22d3ee" />
            <circle cx="96.5" cy="128" r="2.5" fill="#22d3ee" />
            <rect x="139" y="110" width="5" height="13" rx="2.5" fill="#22d3ee" />
            <circle cx="141.5" cy="128" r="2.5" fill="#22d3ee" />
            <ellipse cx="119" cy="134" rx="5" ry="6" fill="none" stroke="#22d3ee" stroke-width="2.5" />
          </g>
        `;
        break;

      case 'feliz':
        antennaGlow = '#22c55e';
        antennaExtras = `
          <g filter="url(#escola-glow-gold)">
            <path d="M 120 10 L 122 14 L 126 15 L 122 16 L 120 20 L 118 16 L 114 15 L 118 14 Z" fill="#facc15" />
          </g>
        `;
        visorContent = `
          <g filter="url(#escola-glow-cyan)">
            <path d="M 88 124 Q 98 111 108 124" fill="none" stroke="#22d3ee" stroke-width="4.5" stroke-linecap="round" />
            <path d="M 130 124 Q 140 111 150 124" fill="none" stroke="#22d3ee" stroke-width="4.5" stroke-linecap="round" />
            <path d="M 110 132 Q 119 142 128 132" fill="none" stroke="#22d3ee" stroke-width="3.5" stroke-linecap="round" />
            <rect x="80" y="126" width="6" height="3" rx="1.5" fill="#f43f5e" />
            <rect x="152" y="126" width="6" height="3" rx="1.5" fill="#f43f5e" />
          </g>
        `;
        break;

      case 'neutro':
      default:
        antennaGlow = '#38bdf8';
        antennaExtras = '';
        visorContent = `
          <g filter="url(#escola-glow-cyan)">
            <rect x="91" y="112" width="14" height="18" rx="7" fill="#38bdf8" />
            <circle cx="95" cy="118" r="2.2" fill="#ffffff" />
            <rect x="135" y="112" width="14" height="18" rx="7" fill="#38bdf8" />
            <circle cx="139" cy="118" r="2.2" fill="#ffffff" />
            <path d="M 113 134 Q 120 139 127 134" fill="none" stroke="#38bdf8" stroke-width="3" stroke-linecap="round" />
          </g>
        `;
        break;
    }

    return `
      <svg viewBox="0 0 240 260" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Astro o Robô (${expr})">
        ${SVG_DEFS}
        <circle cx="120" cy="130" r="104" fill="#e0f2fe" opacity="0.65" />
        <g filter="url(#escola-soft-shadow)">
          <rect x="117" y="34" width="6" height="32" rx="3" fill="#94a3b8" />
          <ellipse cx="120" cy="56" rx="6" ry="2.5" fill="#64748b" />
          <ellipse cx="120" cy="44" rx="5" ry="2" fill="#64748b" />
          <circle cx="120" cy="28" r="10" fill="${antennaGlow}" filter="url(#escola-glow-cyan)" />
          <circle cx="117" cy="25" r="3" fill="#ffffff" opacity="0.8" />
        </g>
        ${antennaExtras}
        <g filter="url(#escola-soft-shadow)">
          <path d="M 66 260 L 66 215 C 66 186 90 178 120 178 C 150 178 174 186 174 215 L 174 260 Z" fill="url(#grad-astro-body)" stroke="#94a3b8" stroke-width="1.5" />
          <rect x="90" y="200" width="60" height="42" rx="8" fill="#0284c7" />
          <rect x="95" y="206" width="50" height="24" rx="4" fill="#0f172a" />
          <path d="M 98 218 L 108 218 L 112 211 L 117 225 L 122 214 L 126 220 L 142 218" fill="none" stroke="#22d3ee" stroke-width="2" stroke-linecap="round" />
          <circle cx="102" cy="236" r="2.5" fill="#22c55e" /><circle cx="112" cy="236" r="2.5" fill="#facc15" />
          <circle cx="122" cy="236" r="2.5" fill="#f43f5e" /><circle cx="137" cy="236" r="2" fill="#e2e8f0" />
        </g>
        <rect x="106" y="166" width="28" height="16" rx="4" fill="#475569" />
        <line x1="108" y1="172" x2="132" y2="172" stroke="#94a3b8" stroke-width="2" />
        <line x1="108" y1="177" x2="132" y2="177" stroke="#94a3b8" stroke-width="2" />
        <g filter="url(#escola-soft-shadow)">
          <rect x="52" y="108" width="12" height="26" rx="5" fill="#0284c7" />
          <rect x="54" y="113" width="8" height="16" rx="3" fill="#38bdf8" />
          <rect x="176" y="108" width="12" height="26" rx="5" fill="#0284c7" />
          <rect x="178" y="113" width="8" height="16" rx="3" fill="#38bdf8" />
        </g>
        <g filter="url(#escola-soft-shadow)">
          <rect x="62" y="64" width="116" height="106" rx="36" fill="url(#grad-astro-body)" stroke="#94a3b8" stroke-width="2" />
          <path d="M 68 88 C 76 74 96 66 120 66 C 144 66 164 74 172 88 Z" fill="#0284c7" />
        </g>
        <g filter="url(#escola-soft-shadow)">
          <rect x="74" y="92" width="92" height="64" rx="20" fill="url(#grad-astro-visor)" stroke="#334155" stroke-width="2.5" />
          <path d="M 84 98 C 104 94 136 94 156 98 C 158 104 152 110 148 106 C 130 102 110 102 92 106 Z" fill="#ffffff" opacity="0.16" />
        </g>
        ${visorContent}
      </svg>
    `;
  }

  function renderJardineiroBento(expression) {
    const expr = BENTO_EXPRESSIONS.includes(expression) ? expression : 'sorrindo';
    let eyesAndBrows = '';
    let mouth = '';
    let extras = '';

    switch (expr) {
      case 'curioso':
        eyesAndBrows = `
          <path d="M 88 104 Q 102 94 114 104" fill="none" stroke="#f8fafc" stroke-width="4.5" stroke-linecap="round" />
          <path d="M 126 109 Q 138 108 150 114" fill="none" stroke="#f8fafc" stroke-width="4.5" stroke-linecap="round" />
          <circle cx="102" cy="120" r="5" fill="#451a03" /><circle cx="104" cy="118" r="2" fill="#ffffff" />
          <circle cx="138" cy="120" r="5" fill="#451a03" /><circle cx="140" cy="118" r="2" fill="#ffffff" />
          <path d="M 88 118 L 94 120 L 89 123" fill="none" stroke="#d97706" stroke-width="1.2" stroke-linecap="round" />
          <path d="M 152 118 L 146 120 L 151 123" fill="none" stroke="#d97706" stroke-width="1.2" stroke-linecap="round" />
        `;
        mouth = `<path d="M 114 147 Q 120 152 126 147" fill="none" stroke="#9a3412" stroke-width="2.8" stroke-linecap="round" />`;
        extras = `
          <g filter="url(#escola-soft-shadow)" transform="translate(150, 140)">
            <path d="M 14 26 L 18 42 L 30 42 L 34 26 Z" fill="#b45309" />
            <path d="M 24 26 Q 24 14 30 10 Q 22 12 24 26" fill="#22c55e" />
            <path d="M 24 18 Q 16 12 18 6 Q 22 12 24 18" fill="#4ade80" />
            <circle cx="28" cy="8" r="1.5" fill="#facc15" />
          </g>
          <path d="M 72 86 C 66 80 62 88 72 92 C 78 88 78 82 72 86 Z" fill="#4ade80" opacity="0.8" />
        `;
        break;

      case 'surpreso':
        eyesAndBrows = `
          <path d="M 88 98 Q 102 90 114 98" fill="none" stroke="#f8fafc" stroke-width="5" stroke-linecap="round" />
          <path d="M 126 98 Q 138 90 150 98" fill="none" stroke="#f8fafc" stroke-width="5" stroke-linecap="round" />
          <circle cx="101" cy="119" r="6.5" fill="#451a03" /><circle cx="103" cy="116" r="2.8" fill="#ffffff" /><circle cx="98" cy="121" r="1.2" fill="#ffffff" />
          <circle cx="139" cy="119" r="6.5" fill="#451a03" /><circle cx="141" cy="116" r="2.8" fill="#ffffff" /><circle cx="136" cy="121" r="1.2" fill="#ffffff" />
        `;
        mouth = `<ellipse cx="120" cy="148" rx="6" ry="7" fill="#78350f" />`;
        extras = `
          <g filter="url(#escola-soft-shadow)" transform="translate(162, 60)">
            <ellipse cx="12" cy="12" rx="2" ry="7" fill="#1e293b" />
            <path d="M 12 10 C 6 2 0 8 8 16 Z" fill="#0284c7" />
            <path d="M 12 14 C 6 18 2 24 10 22 Z" fill="#38bdf8" />
            <path d="M 12 10 C 18 2 24 8 16 16 Z" fill="#ea580c" />
            <path d="M 12 14 C 18 18 22 24 14 22 Z" fill="#f97316" />
          </g>
        `;
        break;

      case 'sorrindo':
      default:
        eyesAndBrows = `
          <path d="M 88 103 Q 102 96 114 104" fill="none" stroke="#f8fafc" stroke-width="4.5" stroke-linecap="round" />
          <path d="M 126 104 Q 138 96 150 103" fill="none" stroke="#f8fafc" stroke-width="4.5" stroke-linecap="round" />
          <path d="M 94 120 Q 102 112 110 120" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <path d="M 130 120 Q 138 112 146 120" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <path d="M 88 116 L 94 118 L 89 122" fill="none" stroke="#d97706" stroke-width="1.2" stroke-linecap="round" />
          <path d="M 152 116 L 146 118 L 151 122" fill="none" stroke="#d97706" stroke-width="1.2" stroke-linecap="round" />
        `;
        mouth = `<path d="M 112 146 Q 120 154 128 146" fill="none" stroke="#9a3412" stroke-width="3" stroke-linecap="round" />`;
        extras = `
          <path d="M 64 120 C 58 114 56 124 64 126 C 70 124 70 118 64 120 Z" fill="#22c55e" opacity="0.7" />
          <path d="M 176 110 C 172 104 180 102 182 108 C 182 114 176 114 176 110 Z" fill="#16a34a" opacity="0.7" />
        `;
        break;
    }

    return `
      <svg viewBox="0 0 240 260" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Jardineiro Bento (${expr})">
        ${SVG_DEFS}
        <circle cx="120" cy="130" r="104" fill="#dcfce7" opacity="0.65" />
        <g filter="url(#escola-soft-shadow)">
          <path d="M 54 260 L 54 216 C 54 184 80 172 120 172 C 160 172 186 184 186 216 L 186 260 Z" fill="#f97316" />
          <line x1="72" y1="184" x2="72" y2="260" stroke="#ea580c" stroke-width="2" />
          <line x1="168" y1="184" x2="168" y2="260" stroke="#ea580c" stroke-width="2" />
          <line x1="54" y1="230" x2="186" y2="230" stroke="#ea580c" stroke-width="1.5" />
          <path d="M 80 260 L 80 216 L 90 190 L 150 190 L 160 216 L 160 260 Z" fill="#16a34a" />
          <path d="M 82 260 L 82 210 L 92 180 L 102 180 L 94 260 Z" fill="#15803d" />
          <path d="M 158 260 L 158 210 L 148 180 L 138 180 L 146 260 Z" fill="#15803d" />
          <rect x="88" y="196" width="10" height="8" rx="2" fill="#eab308" stroke="#ca8a04" stroke-width="1.5" />
          <rect x="142" y="196" width="10" height="8" rx="2" fill="#eab308" stroke="#ca8a04" stroke-width="1.5" />
          <path d="M 104 220 L 104 246 C 104 250 136 250 136 246 L 136 220 Z" fill="#15803d" stroke="#166534" stroke-width="1.5" />
          <rect x="117" y="210" width="6" height="15" rx="2" fill="#b45309" />
        </g>
        <rect x="108" y="152" width="24" height="24" fill="#fed7aa" />
        <ellipse cx="120" cy="130" rx="42" ry="38" fill="#fed7aa" filter="url(#escola-soft-shadow)" />
        <ellipse cx="76" cy="132" rx="6" ry="8" fill="#fed7aa" />
        <ellipse cx="164" cy="132" rx="6" ry="8" fill="#fed7aa" />
        <g filter="url(#escola-soft-shadow)">
          <path d="M 82 136 C 76 168 84 196 120 196 C 156 196 164 168 158 136 C 148 152 136 158 120 158 C 104 158 92 152 82 136 Z" fill="#f8fafc" />
          <path d="M 120 142 C 106 136 94 142 88 138 C 98 150 114 148 120 146 C 126 148 142 150 152 138 C 146 142 134 136 120 142 Z" fill="#ffffff" />
        </g>
        <circle cx="92" cy="134" r="8" fill="#fb7185" opacity="0.4" />
        <circle cx="148" cy="134" r="8" fill="#fb7185" opacity="0.4" />
        <ellipse cx="120" cy="131" rx="8" ry="6.5" fill="#f87171" opacity="0.75" />
        <path d="M 115 130 Q 120 134 125 130" fill="none" stroke="#ea580c" stroke-width="1.8" stroke-linecap="round" />
        <g filter="url(#escola-soft-shadow)">
          <ellipse cx="120" cy="95" rx="64" ry="18" fill="url(#grad-bento-hat)" stroke="#ca8a04" stroke-width="1.5" />
          <path d="M 86 92 C 86 64 96 52 120 52 C 144 52 154 64 154 92 Z" fill="url(#grad-bento-hat)" stroke="#ca8a04" stroke-width="1.5" />
          <path d="M 98 68 Q 120 62 142 68" fill="none" stroke="#ca8a04" stroke-width="1.2" opacity="0.6" />
          <path d="M 92 80 Q 120 74 148 80" fill="none" stroke="#ca8a04" stroke-width="1.2" opacity="0.6" />
          <path d="M 86 92 C 98 96 142 96 154 92 L 153 84 C 141 88 99 88 87 84 Z" fill="#15803d" />
          <g transform="translate(142, 74) rotate(20)">
            <path d="M 0 10 Q 8 2 16 0 Q 14 10 6 14 Z" fill="#22c55e" stroke="#15803d" stroke-width="0.8" />
            <circle cx="2" cy="12" r="3" fill="#ffffff" /><circle cx="2" cy="12" r="1.5" fill="#facc15" />
          </g>
        </g>
        ${eyesAndBrows}
        ${mouth}
        ${extras}
      </svg>
    `;
  }

  renderAstroRobo.expressions = ASTRO_EXPRESSIONS;
  renderJardineiroBento.expressions = BENTO_EXPRESSIONS;
  window.EscolaCharacterRenderers.astro_robo = renderAstroRobo;
  window.EscolaCharacterRenderers.jardineiro_bento = renderJardineiroBento;
})();
