/**
 * Escola da Emma - Módulo de Sprites: Professora Emma & Chef Léo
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
      <linearGradient id="grad-emma-hair" x1="0%" y1="0%" x2="0%" y2="100%">
        <stop offset="0%" stop-color="#9a3412" /><stop offset="100%" stop-color="#7c2d12" />
      </linearGradient>
      <linearGradient id="grad-emma-coat" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" stop-color="#ffffff" /><stop offset="100%" stop-color="#f1f5f9" />
      </linearGradient>
      <linearGradient id="grad-chef-hat" x1="0%" y1="0%" x2="0%" y2="100%">
        <stop offset="0%" stop-color="#ffffff" /><stop offset="100%" stop-color="#f1f5f9" />
      </linearGradient>
    </defs>
  `;

  const EMMA_EXPRESSIONS = ['neutra', 'curiosa', 'investigadora', 'surpresa', 'comemorando'];
  const CHEF_LEO_EXPRESSIONS = ['animado', 'confuso', 'pensativo', 'rindo'];

  function renderEmma(expression) {
    const expr = EMMA_EXPRESSIONS.includes(expression) ? expression : 'neutra';
    let eyesAndBrows = '';
    let mouth = '';
    let extras = '';

    switch (expr) {
      case 'curiosa':
        eyesAndBrows = `
          <path d="M 88 100 Q 102 92 114 99" fill="none" stroke="#7c2d12" stroke-width="3" stroke-linecap="round" />
          <path d="M 126 104 Q 138 103 152 108" fill="none" stroke="#7c2d12" stroke-width="3" stroke-linecap="round" />
          <circle cx="103" cy="119" r="6" fill="#451a03" />
          <circle cx="105" cy="117" r="2.2" fill="#ffffff" />
          <circle cx="139" cy="119" r="6" fill="#451a03" />
          <circle cx="141" cy="117" r="2.2" fill="#ffffff" />
        `;
        mouth = `<path d="M 114 144 Q 122 147 129 142" fill="none" stroke="#be185d" stroke-width="3" stroke-linecap="round" />`;
        extras = `
          <g filter="url(#escola-soft-shadow)">
            <ellipse cx="146" cy="154" rx="9" ry="11" fill="#fed7aa" transform="rotate(-15 146 154)" />
            <circle cx="140" cy="150" r="5" fill="#fbcfe8" opacity="0.6" />
          </g>
          <g filter="url(#escola-glow-gold)" opacity="0.95">
            <text x="180" y="86" font-family="'Comic Sans MS', 'Nunito', sans-serif" font-size="28" font-weight="bold" fill="#f59e0b">?</text>
            <circle cx="172" cy="70" r="2" fill="#fbbf24" /><circle cx="196" cy="88" r="1.5" fill="#fbbf24" />
          </g>
        `;
        break;

      case 'investigadora':
        eyesAndBrows = `
          <path d="M 88 102 Q 102 96 114 103" fill="none" stroke="#7c2d12" stroke-width="3.2" stroke-linecap="round" />
          <path d="M 126 103 Q 138 96 152 102" fill="none" stroke="#7c2d12" stroke-width="3.2" stroke-linecap="round" />
          <circle cx="101" cy="120" r="6" fill="#451a03" /><circle cx="103" cy="118" r="2.2" fill="#ffffff" />
          <circle cx="140" cy="119" r="8" fill="#451a03" /><circle cx="143" cy="116" r="3" fill="#ffffff" />
          <circle cx="137" cy="122" r="1.5" fill="#ffffff" />
        `;
        mouth = `
          <path d="M 111 143 Q 120 152 129 143" fill="none" stroke="#be185d" stroke-width="3.2" stroke-linecap="round" />
          <path d="M 112 143 Q 120 151 128 143 Z" fill="#fda4af" opacity="0.6" />
        `;
        extras = `
          <g filter="url(#escola-soft-shadow)">
            <line x1="162" y1="148" x2="182" y2="180" stroke="#b45309" stroke-width="6" stroke-linecap="round" />
            <circle cx="140" cy="119" r="22" fill="#38bdf8" fill-opacity="0.22" stroke="#f59e0b" stroke-width="4.5" />
            <path d="M 126 110 A 18 18 0 0 1 152 106" fill="none" stroke="#ffffff" stroke-width="2.5" stroke-linecap="round" opacity="0.85" />
          </g>
          <g filter="url(#escola-glow-gold)">
            <path d="M 172 106 L 174 112 L 180 114 L 174 116 L 172 122 L 170 116 L 164 114 L 170 112 Z" fill="#facc15" />
            <path d="M 68 116 L 70 120 L 74 121 L 70 122 L 68 126 L 66 122 L 62 121 L 66 120 Z" fill="#facc15" />
          </g>
        `;
        break;

      case 'surpresa':
        eyesAndBrows = `
          <path d="M 88 94 Q 102 88 114 96" fill="none" stroke="#7c2d12" stroke-width="3" stroke-linecap="round" />
          <path d="M 126 96 Q 138 88 152 94" fill="none" stroke="#7c2d12" stroke-width="3" stroke-linecap="round" />
          <circle cx="101" cy="120" r="7.5" fill="#451a03" /><circle cx="103" cy="117" r="3.2" fill="#ffffff" /><circle cx="98" cy="123" r="1.5" fill="#ffffff" />
          <circle cx="139" cy="120" r="7.5" fill="#451a03" /><circle cx="141" cy="117" r="3.2" fill="#ffffff" /><circle cx="136" cy="123" r="1.5" fill="#ffffff" />
        `;
        mouth = `
          <ellipse cx="120" cy="145" rx="7" ry="9" fill="#9d174d" />
          <ellipse cx="120" cy="147" rx="4.5" ry="5.5" fill="#f43f5e" />
        `;
        extras = `
          <g filter="url(#escola-glow-gold)">
            <path d="M 52 94 L 55 101 L 62 103 L 55 105 L 52 112 L 49 105 L 42 103 L 49 101 Z" fill="#fbbf24" />
            <path d="M 188 90 L 191 97 L 198 99 L 191 101 L 188 108 L 185 101 L 178 99 L 185 97 Z" fill="#fbbf24" />
            <circle cx="64" cy="80" r="2.5" fill="#ec4899" /><circle cx="178" cy="74" r="2.5" fill="#38bdf8" />
          </g>
        `;
        break;

      case 'comemorando':
        eyesAndBrows = `
          <path d="M 88 98 Q 102 91 114 98" fill="none" stroke="#7c2d12" stroke-width="3" stroke-linecap="round" />
          <path d="M 126 98 Q 138 91 152 98" fill="none" stroke="#7c2d12" stroke-width="3" stroke-linecap="round" />
          <path d="M 93 121 Q 102 111 111 121" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <path d="M 129 121 Q 138 111 147 121" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
        `;
        mouth = `
          <path d="M 108 139 Q 120 158 132 139 Z" fill="#9d174d" stroke="#be185d" stroke-width="1.5" />
          <path d="M 112 139 Q 120 144 128 139 Z" fill="#ffffff" />
          <path d="M 114 148 Q 120 156 126 148 Z" fill="#fb7185" />
        `;
        extras = `
          <g>
            <path d="M 44 80 L 46 86 L 52 87 L 46 89 L 44 95 L 42 89 L 36 87 L 42 86 Z" fill="#facc15" filter="url(#escola-glow-gold)" />
            <path d="M 194 72 L 196 78 L 202 79 L 196 81 L 194 87 L 192 81 L 186 79 L 192 78 Z" fill="#facc15" filter="url(#escola-glow-gold)" />
            <rect x="58" y="66" width="6" height="6" rx="1.5" fill="#ec4899" transform="rotate(25 61 69)" />
            <rect x="176" y="60" width="7" height="5" rx="1.5" fill="#38bdf8" transform="rotate(-30 179 62)" />
            <circle cx="78" cy="52" r="3" fill="#22c55e" /><circle cx="162" cy="46" r="3" fill="#eab308" />
            <path d="M 116 38 L 120 44 L 126 42 L 122 48 L 124 54 L 118 50 L 114 54 L 116 48 Z" fill="#ec4899" />
          </g>
        `;
        break;

      case 'neutra':
      default:
        eyesAndBrows = `
          <path d="M 88 101 Q 102 95 114 102" fill="none" stroke="#7c2d12" stroke-width="3" stroke-linecap="round" />
          <path d="M 126 102 Q 138 95 152 101" fill="none" stroke="#7c2d12" stroke-width="3" stroke-linecap="round" />
          <circle cx="101" cy="120" r="6.5" fill="#451a03" /><circle cx="103" cy="117" r="2.5" fill="#ffffff" /><circle cx="98" cy="122" r="1.2" fill="#ffffff" />
          <circle cx="139" cy="120" r="6.5" fill="#451a03" /><circle cx="141" cy="117" r="2.5" fill="#ffffff" /><circle cx="136" cy="122" r="1.2" fill="#ffffff" />
        `;
        mouth = `<path d="M 112 142 Q 120 151 128 142" fill="none" stroke="#be185d" stroke-width="3" stroke-linecap="round" />`;
        extras = '';
        break;
    }

    return `
      <svg viewBox="0 0 240 260" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Professora Emma (${expr})">
        ${SVG_DEFS}
        <circle cx="120" cy="130" r="104" fill="#fce7f3" opacity="0.6" />
        <path d="M 66 110 C 50 140 52 195 78 220 C 88 200 90 170 85 140 Z" fill="url(#grad-emma-hair)" />
        <path d="M 174 110 C 190 140 188 195 162 220 C 152 200 150 170 155 140 Z" fill="url(#grad-emma-hair)" />
        <g filter="url(#escola-soft-shadow)">
          <path d="M 60 260 L 60 215 C 60 185 85 170 120 170 C 155 170 180 185 180 215 L 180 260 Z" fill="#ec4899" />
          <path d="M 104 170 Q 120 188 136 170 Z" fill="#db2777" />
          <path d="M 52 260 L 52 215 C 52 188 78 174 96 174 L 102 260 Z" fill="url(#grad-emma-coat)" />
          <path d="M 188 260 L 188 215 C 188 188 162 174 144 174 L 138 260 Z" fill="url(#grad-emma-coat)" />
          <path d="M 96 174 L 112 210 L 98 218 Z" fill="#e2e8f0" />
          <path d="M 144 174 L 128 210 L 142 218 Z" fill="#e2e8f0" />
          <g transform="translate(84, 206) scale(0.65)" filter="url(#escola-glow-gold)">
            <ellipse cx="12" cy="12" rx="11" ry="4" fill="none" stroke="#fbbf24" stroke-width="2" transform="rotate(30 12 12)" />
            <ellipse cx="12" cy="12" rx="11" ry="4" fill="none" stroke="#fbbf24" stroke-width="2" transform="rotate(-30 12 12)" />
            <circle cx="12" cy="12" r="3.5" fill="#f59e0b" />
          </g>
        </g>
        <path d="M 108 152 L 108 176 Q 120 182 132 176 L 132 152 Z" fill="#fed7aa" />
        <path d="M 108 152 Q 120 162 132 152 Q 120 156 108 152 Z" fill="#fdba74" opacity="0.6" />
        <ellipse cx="120" cy="126" rx="42" ry="40" fill="#fed7aa" filter="url(#escola-soft-shadow)" />
        <ellipse cx="78" cy="128" rx="6" ry="8" fill="#fed7aa" /><circle cx="77" cy="132" r="2.2" fill="#ffffff" />
        <ellipse cx="162" cy="128" rx="6" ry="8" fill="#fed7aa" /><circle cx="163" cy="132" r="2.2" fill="#ffffff" />
        <circle cx="92" cy="133" r="8" fill="#fb7185" opacity="0.45" />
        <circle cx="148" cy="133" r="8" fill="#fb7185" opacity="0.45" />
        <path d="M 118 128 Q 120 132 123 131" fill="none" stroke="#f97316" stroke-width="2" stroke-linecap="round" />
        <g>
          <circle cx="101" cy="120" r="16.5" fill="#e0f2fe" fill-opacity="0.25" stroke="#db2777" stroke-width="3" />
          <circle cx="139" cy="120" r="16.5" fill="#e0f2fe" fill-opacity="0.25" stroke="#db2777" stroke-width="3" />
          <path d="M 117.5 119 Q 120 116 122.5 119" fill="none" stroke="#db2777" stroke-width="3" stroke-linecap="round" />
          <path d="M 84.5 119 L 78 122" fill="none" stroke="#db2777" stroke-width="2.5" stroke-linecap="round" />
          <path d="M 155.5 119 L 162 122" fill="none" stroke="#db2777" stroke-width="2.5" stroke-linecap="round" />
          <path d="M 91 112 A 13 13 0 0 1 108 110" fill="none" stroke="#ffffff" stroke-width="2" stroke-linecap="round" opacity="0.7" />
          <path d="M 129 112 A 13 13 0 0 1 146 110" fill="none" stroke="#ffffff" stroke-width="2" stroke-linecap="round" opacity="0.7" />
        </g>
        ${eyesAndBrows}
        ${mouth}
        <path d="M 76 114 C 74 76 100 64 120 64 C 146 64 166 76 164 114 C 158 92 144 88 126 92 C 108 96 90 90 76 114 Z" fill="url(#grad-emma-hair)" />
        <path d="M 118 64 C 132 64 150 72 156 94 C 146 88 136 86 126 90 Z" fill="#9a3412" opacity="0.5" />
        <g transform="translate(150, 78) rotate(15)" filter="url(#escola-glow-gold)">
          <rect x="-2" y="-12" width="5" height="22" rx="1.5" fill="#facc15" />
          <polygon points="-2,10 0.5,16 3,10" fill="#fed7aa" /><polygon points="-0.5,13 0.5,16 1.5,13" fill="#1e293b" />
          <rect x="-2" y="-15" width="5" height="4" rx="1" fill="#fb7185" />
          <path d="M 12 -4 L 14 0 L 19 1 L 15 5 L 16 10 L 12 7 L 8 10 L 9 5 L 5 1 L 10 0 Z" fill="#fbbf24" stroke="#d97706" stroke-width="0.8" />
        </g>
        ${extras}
      </svg>
    `;
  }

  function renderChefLeo(expression) {
    const expr = CHEF_LEO_EXPRESSIONS.includes(expression) ? expression : 'animado';
    let eyesAndBrows = '';
    let mouth = '';
    let mustache = '';
    let extras = '';

    switch (expr) {
      case 'confuso':
        eyesAndBrows = `
          <path d="M 88 108 Q 100 98 112 108" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <path d="M 128 112 Q 140 118 152 108" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <circle cx="100" cy="120" r="5.5" fill="#451a03" /><circle cx="102" cy="118" r="2" fill="#ffffff" />
          <circle cx="138" cy="122" r="5.5" fill="#451a03" /><circle cx="140" cy="120" r="2" fill="#ffffff" />
        `;
        mouth = `<path d="M 112 153 Q 120 148 128 154" fill="none" stroke="#9a3412" stroke-width="3" stroke-linecap="round" />`;
        mustache = `
          <path d="M 120 143 Q 106 142 94 148 Q 98 140 112 140 Z" fill="#3f2212" />
          <path d="M 120 143 Q 134 144 146 138 Q 142 146 128 141 Z" fill="#3f2212" />
        `;
        extras = `
          <g filter="url(#escola-soft-shadow)">
            <path d="M 166 100 C 166 94 172 88 172 88 C 172 88 178 94 178 100 A 6 6 0 1 1 166 100 Z" fill="#38bdf8" />
            <circle cx="170" cy="98" r="1.5" fill="#ffffff" opacity="0.8" />
          </g>
          <text x="64" y="92" font-family="'Comic Sans MS', 'Nunito', sans-serif" font-size="26" font-weight="bold" fill="#ea580c">?</text>
        `;
        break;

      case 'pensativo':
        eyesAndBrows = `
          <path d="M 88 104 Q 100 96 112 105" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <path d="M 128 108 Q 140 106 152 110" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <circle cx="102" cy="116" r="5.5" fill="#451a03" /><circle cx="104" cy="114" r="2.2" fill="#ffffff" />
          <circle cx="140" cy="116" r="5.5" fill="#451a03" /><circle cx="142" cy="114" r="2.2" fill="#ffffff" />
        `;
        mouth = `<circle cx="126" cy="152" r="4" fill="#9a3412" />`;
        mustache = `<path d="M 120 142 C 104 136 92 144 86 138 C 96 148 114 146 120 144 C 126 146 144 148 154 138 C 148 144 136 136 120 142 Z" fill="#3f2212" />`;
        extras = `
          <g filter="url(#escola-glow-gold)">
            <circle cx="180" cy="74" r="7" fill="#ef4444" />
            <polygon points="178,66 182,66 180,64" fill="#22c55e" />
            <circle cx="178" cy="73" r="1" fill="#ffffff" />
            <path d="M 166 60 L 168 64 L 172 65 L 168 66 L 166 70 L 164 66 L 160 65 L 164 64 Z" fill="#facc15" />
          </g>
        `;
        break;

      case 'rindo':
        eyesAndBrows = `
          <path d="M 88 102 Q 100 94 112 102" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <path d="M 128 102 Q 140 94 152 102" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <path d="M 92 120 Q 101 110 110 120" fill="none" stroke="#451a03" stroke-width="4" stroke-linecap="round" />
          <path d="M 130 120 Q 139 110 148 120" fill="none" stroke="#451a03" stroke-width="4" stroke-linecap="round" />
        `;
        mouth = `
          <path d="M 108 148 Q 120 166 132 148 Z" fill="#991b1b" />
          <path d="M 112 148 Q 120 152 128 148 Z" fill="#ffffff" />
          <path d="M 114 156 Q 120 164 126 156 Z" fill="#f87171" />
        `;
        mustache = `<path d="M 120 142 C 102 134 90 138 84 132 C 94 144 112 144 120 143 C 128 144 146 144 156 132 C 150 138 138 134 120 142 Z" fill="#3f2212" />`;
        extras = `
          <g filter="url(#escola-glow-gold)">
            <text x="176" y="90" font-family="'Nunito', sans-serif" font-size="18" font-weight="900" fill="#f97316">Haha!</text>
            <circle cx="58" cy="100" r="3" fill="#facc15" />
          </g>
        `;
        break;

      case 'animado':
      default:
        eyesAndBrows = `
          <path d="M 88 106 Q 100 98 112 106" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <path d="M 128 106 Q 140 98 152 106" fill="none" stroke="#451a03" stroke-width="3.5" stroke-linecap="round" />
          <circle cx="101" cy="120" r="6" fill="#451a03" /><circle cx="103" cy="118" r="2.4" fill="#ffffff" />
          <circle cx="139" cy="120" r="6" fill="#451a03" /><circle cx="141" cy="118" r="2.4" fill="#ffffff" />
        `;
        mouth = `
          <path d="M 110 148 Q 120 160 130 148 Z" fill="#991b1b" />
          <path d="M 113 148 Q 120 151 127 148 Z" fill="#ffffff" />
        `;
        mustache = `
          <path d="M 120 143 C 104 136 92 144 86 136 C 96 148 114 146 120 144 C 126 146 144 148 154 136 C 148 144 136 136 120 143 Z" fill="#3f2212" />
          <circle cx="85" cy="136" r="2.5" fill="#3f2212" /><circle cx="155" cy="136" r="2.5" fill="#3f2212" />
        `;
        extras = `
          <path d="M 180 114 Q 186 104 180 96 Q 174 88 182 80" fill="none" stroke="#fdba74" stroke-width="2.5" stroke-linecap="round" opacity="0.6" />
          <path d="M 190 120 Q 196 110 190 102 Q 184 94 192 86" fill="none" stroke="#fdba74" stroke-width="2" stroke-linecap="round" opacity="0.4" />
        `;
        break;
    }

    return `
      <svg viewBox="0 0 240 260" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Chef Léo (${expr})">
        ${SVG_DEFS}
        <circle cx="120" cy="130" r="104" fill="#ffedd5" opacity="0.65" />
        <g filter="url(#escola-soft-shadow)">
          <path d="M 50 260 L 50 215 C 50 180 80 166 120 166 C 160 166 190 180 190 215 L 190 260 Z" fill="#ea580c" />
          <path d="M 72 260 L 72 205 L 86 172 L 154 172 L 168 205 L 168 260 Z" fill="#ffffff" />
          <path d="M 86 172 L 96 260 M 154 172 L 144 260" stroke="#f1f5f9" stroke-width="1.5" />
          <circle cx="112" cy="198" r="3.5" fill="#9a3412" /><circle cx="128" cy="198" r="3.5" fill="#9a3412" />
          <circle cx="112" cy="224" r="3.5" fill="#9a3412" /><circle cx="128" cy="224" r="3.5" fill="#9a3412" />
        </g>
        <g filter="url(#escola-soft-shadow)">
          <path d="M 98 162 C 108 172 132 172 142 162 L 126 178 L 120 184 L 114 178 Z" fill="#dc2626" />
          <circle cx="120" cy="170" r="4.5" fill="#b91c1c" />
        </g>
        <ellipse cx="120" cy="130" rx="46" ry="38" fill="#fed7aa" filter="url(#escola-soft-shadow)" />
        <ellipse cx="73" cy="130" rx="6.5" ry="8.5" fill="#fed7aa" /><ellipse cx="74" cy="130" rx="3.5" ry="4.5" fill="#fbcfe8" />
        <ellipse cx="167" cy="130" rx="6.5" ry="8.5" fill="#fed7aa" /><ellipse cx="166" cy="130" rx="3.5" ry="4.5" fill="#fbcfe8" />
        <circle cx="88" cy="135" r="9" fill="#fb7185" opacity="0.45" />
        <circle cx="152" cy="135" r="9" fill="#fb7185" opacity="0.45" />
        <ellipse cx="120" cy="131" rx="8" ry="6.5" fill="#fca5a5" opacity="0.8" />
        <path d="M 115 130 Q 120 134 125 130" fill="none" stroke="#ea580c" stroke-width="1.8" stroke-linecap="round" />
        <g filter="url(#escola-soft-shadow)">
          <rect x="78" y="94" width="84" height="12" rx="4" fill="#dc2626" />
          <path d="M 80 94 C 60 76 66 38 92 34 C 100 22 138 20 148 34 C 174 38 180 76 160 94 Z" fill="url(#grad-chef-hat)" />
          <path d="M 98 40 Q 96 70 94 94" fill="none" stroke="#e2e8f0" stroke-width="2.5" />
          <path d="M 120 30 Q 120 64 120 94" fill="none" stroke="#e2e8f0" stroke-width="2.5" />
          <path d="M 142 40 Q 144 70 146 94" fill="none" stroke="#e2e8f0" stroke-width="2.5" />
        </g>
        ${eyesAndBrows}
        ${mouth}
        ${mustache}
        ${extras}
      </svg>
    `;
  }

  renderEmma.expressions = EMMA_EXPRESSIONS;
  renderChefLeo.expressions = CHEF_LEO_EXPRESSIONS;
  window.EscolaCharacterRenderers.professora_emma = renderEmma;
  window.EscolaCharacterRenderers.chef_leo = renderChefLeo;
})();
