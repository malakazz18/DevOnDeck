// The original wordmark lives on the monitor, independently of the shared navigation logo.
export default function Desk({ night, toggle }) {
  return (
    <button className="desk" type="button" aria-label="Night mode for the illustration"
      aria-pressed={night} title={night ? "Switch to daylight" : "Switch to night"} onClick={toggle}>
      <svg viewBox="0 0 540 404" fill="none" stroke="currentColor" strokeWidth="3.1"
        strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <defs>
          <pattern id="ink-hatch" width="6" height="6" patternUnits="userSpaceOnUse">
            <path d="M0 6 6 0" strokeWidth="1.4" />
          </pattern>
          <path id="desk-star" d="M0-17Q2-2 13 0Q2 2 0 17Q-2 2-13 0Q-2-2 0-17Z"/>
          <path id="desk-key" d="m0 0 14 1-2 6-14-1z" strokeWidth="1.5" fill="var(--card)"/>
          <g id="desk-row">
            {Array.from({ length: 9 }, (_, index) => <use key={index} href="#desk-key" x={index * 18} y={index * 1.2}/>)}
          </g>
        </defs>

        <g className="desk-sky" stroke="none">
          <circle cx="277" cy="201" r="169" fill="var(--butter)" />
          <circle className="desk-eclipse" cx="207" cy="154" r="154" fill="var(--sky)" />
        </g>
        <g className="desk-sparkles" fill="var(--card)" strokeWidth="2.5">
          <use href="#desk-star" transform="translate(89 170) scale(1.2)"/>
          <use href="#desk-star" transform="translate(361 45) scale(.74)"/>
          <use href="#desk-star" transform="translate(475 177) scale(1.12)"/>
          <use href="#desk-star" transform="translate(451 206) scale(.47)"/>
          <use href="#desk-star" transform="translate(91 365) scale(.7)"/>
          <path d="M153 67l-13-17m1 29-20-5m46-14-3-13" />
        </g>
        <ellipse cx="272" cy="339" rx="217" ry="28" fill="currentColor" opacity=".16" stroke="none"/>
        <path d="M378 254c51 13 4 46 48 56 109 24 66-55 29-29-27 19 57 70-51 70" strokeWidth="5"/>
        <path d="M378 254c51 13 4 46 48 56 109 24 66-55 29-29-27 19 57 70-51 70" stroke="var(--card)" strokeWidth="1.8"/>

        {/* Case, rear vents and plinth */}
        <path d="M185 266v37l131 8 56-15v-40Z" fill="currentColor"/>
        <path d="m175 262 154 9v31l-154-8Z" fill="#e3c8a4"/>
        <path d="m168 84 80-14 133 14q15 2 16 19l-2 161q-1 11-10 14l-55 16-18-176Z" fill="#dbb992"/>
        <path d="M173 85l80-13 131 14q8 1 10 9l-64 11Z" fill="var(--card)" stroke="none"/>
        <path d="m344 108 46-10M348 275l39-10" strokeWidth="1.8"/>
        <path d="m346 271 44-11-2 14-46 14Z" fill="url(#ink-hatch)" stroke="none"/>
        {Array.from({ length: 7 }, (_, index) => (
          <path key={index} d={`M${352 + index * 5.4} ${126 - index}v32`} strokeWidth="3.4"/>
        ))}
        <path d="M156 102q0-21 20-20l147 14q18 1 18 20l-2 165q0 17-17 16l-151-9q-17-1-17-18Z" fill="#fff2d5"/>
        <path d="m164 277 157 10q9 1 10-9l2-163" stroke="#dbb992" strokeWidth="5"/>
        <g transform="matrix(1 .08 -.012 1 173 103)">
          <rect width="151" height="121" rx="15" fill="#d9bb9c"/>
          <path d="M6 111 22 91 131 98 146 115Q145 120 134 120H14Z" fill="var(--card)" stroke="none"/>
          <rect x="9" y="10" width="133" height="101" rx="16" fill="currentColor"/>
          <path d="M21 44V31q0-9 9-9h25" opacity=".55" stroke="var(--card)" strokeWidth="2.2"/>
          <text x="75" y="68" fill="var(--butter)" textAnchor="middle" stroke="none"
            fontSize="23" fontFamily="Georgia,serif" letterSpacing="-1">Dev<tspan fontStyle="italic">On</tspan>Deck</text>
          <path d="M69 82h13" stroke="var(--blue)" className="desk-caret"/>
          <path d="M82 139h64" strokeWidth="7"/>
          <path d="M87 138h56" stroke="var(--card)" strokeWidth="1"/>
          <circle cx="13" cy="142" r="6" fill="var(--blue)"/>
          <path d="M29 142h7" strokeWidth="5"/>
        </g>

        {/* Keyboard and mouse */}
        <path d="m123 343 16-31 192 12v14l-19 27-189-11Z" fill="#d9bb9c"/>
        <path d="m123 343 19-32 189 13-19 30Z" fill="#fff2d5"/>
        <use href="#desk-row" x="151" y="314"/>
        <use href="#desk-row" x="146" y="323"/>
        <path d="m142 333 29 2-4 6-29-2zm36 2 87 6-4 6-87-6zm94 6 29 2-4 6-29-2z" fill="var(--card)" strokeWidth="1.6"/>
        <path d="M312 355v8"/>
        <path d="M362 344q0-24 25-24 28 0 28 24l-4 10-43 2Z" fill="#fff2d5"/>
        <path d="M363 345q19 5 52-1m-31-23-3 11m-14 1 32-1q6-1 9-5" strokeWidth="2"/>

        {/* Coffee */}
        <path d="M80 278c-46-21-47 47 7 32l-1-12c-34 9-35-19-5-8Z" fill="#fff2d5"/>
        <path d="M71 268q28-12 70-1l-8 60q-20 14-53 0Z" fill="var(--butter)"/>
        <path d="M127 276l-7 54 12-4 7-55Z" fill="url(#ink-hatch)" stroke="none"/>
        <ellipse cx="106" cy="268" rx="35" ry="7" fill="#fff2d5"/>
        <ellipse cx="106" cy="270" rx="26" ry="4" fill="currentColor" stroke="none"/>
        <path d="m95 292-8 7 8 6m15-13 8 7-8 6m-5-16-5 20" strokeWidth="2.5"/>
        <g className="desk-steam" strokeWidth="2.6">
          <path d="M95 248c-14-12 16-18 0-31m19 30c-15-16 20-20 1-43"/>
        </g>

        {/* Floating terminal and cursor */}
        <g className="desk-window">
          <rect x="377" y="77" width="93" height="75" rx="10" fill="currentColor"/>
          <rect x="372" y="72" width="93" height="75" rx="10" fill="var(--card)"/>
          <path d="M372 91h93v-9q0-10-10-10h-73q-10 0-10 10Z" fill="var(--butter)"/>
          <path d="M383 82h.1m8 0h.1m8 0h.1" strokeWidth="4.5"/>
          <path d="m403 107-12 10 12 10m30-20 12 10-12 10m-10-24-10 29" strokeWidth="4"/>
        </g>
        <g className="desk-pointer">
          <path d="m387 212 50 28-22 4-12 20Z" fill="currentColor"/>
          <path d="m384 207 50 28-22 4-12 20Z" fill="var(--card)"/>
          <path d="m371 196-8-8m25 3 3-12m-24 32-13 3"/>
        </g>
      </svg>
      <span className="desk-switch" aria-hidden="true">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round">
          {night ? <><circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1 1m12 12 1 1M5 19l1-1M18 6l1-1"/></>
            : <path d="M21 14a9.5 9.5 0 0 1-11-11 9.5 9.5 0 1 0 11 11Z"/>}
        </svg>
      </span>
    </button>
  );
}
