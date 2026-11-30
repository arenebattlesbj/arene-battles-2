// Composants communs de la maquette Arène. Ne se modifie qu'avec Claude.
//   <arene-nav actif="accueil"></arene-nav>              barre du bas : accueil, saisons, publier, defis, moi
//   <arene-emblem rang="createur"></arene-emblem>         emblème à côté d'un nom : createur, votant, champion
//   <arene-avatar nom="Sèna" camp="a"></arene-avatar>     photo de profil (initiales) ; camp a ou b, taille en px

const ONGLETS = [
  { id: "accueil", nom: "Accueil", lien: "fil-des-duels.html", icone: '<path d="M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6h-6v6H4a1 1 0 0 1-1-1z"/>' },
  { id: "saisons", nom: "Saisons", lien: "saisons.html", icone: '<path d="M4 4h4v4H4zM4 16h4v4H4zM8 6h4v12H8M12 12h4M16 9h4v6h-4z"/>' },
  { id: "publier", nom: "Publier", lien: "publier.html", icone: '<path d="M12 5v14M5 12h14"/>' },
  { id: "defis", nom: "Défis", lien: "defis.html", icone: '<path d="M12 3c1.3 3.4 5 5.2 5 10a5 5 0 0 1-10 0c0-2 .8-3.4 2-4.5.2 1.7 1.2 2.8 2.5 3.1C11 8.7 10.8 5.6 12 3z"/>' },
  { id: "moi", nom: "Moi", lien: "profil.html", icone: '<circle cx="12" cy="8" r="4"/><path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6"/>' },
];

const svg = (corps, epaisseur = 2) =>
  `<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="${epaisseur}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${corps}</svg>`;

customElements.define("arene-nav", class extends HTMLElement {
  connectedCallback() {
    const actif = this.getAttribute("actif");
    const onglets = ONGLETS.map((o) => {
      if (o.id === "publier") {
        return `<a href="${o.lien}" aria-label="${o.nom}" class="flex justify-center"><span class="neon-action grid h-12 w-12 place-items-center rounded-full text-ivoire">${svg(o.icone, 2.6)}</span></a>`;
      }
      const couleur = o.id === actif ? "text-action" : "text-gris";
      const courant = o.id === actif ? ' aria-current="page"' : "";
      return `<a href="${o.lien}"${courant} class="flex flex-col items-center gap-1 ${couleur} font-titre text-xs font-semibold uppercase tracking-wider">${svg(o.icone)}${o.nom}</a>`;
    });
    this.innerHTML = `<nav aria-label="Navigation" class="grid grid-cols-5 items-end border-t border-ligne bg-nuit px-2 pt-2 pb-[calc(10px+env(safe-area-inset-bottom))]">${onglets.join("")}</nav>`;
  }
});

// Emblèmes provisoires, en attendant la décision sur les emblèmes et les badges : bouclier frappé d'un A
// pour un créateur, médaille frappée d'un V (voix) pour un votant, couronne d'or pour un champion.
const EMBLEMES = {
  createur: { nom: "Créateur", couleur: "text-ivoire", corps: '<path d="M12 2.5l7.5 3v6c0 4.6-3.2 8.6-7.5 10-4.3-1.4-7.5-5.4-7.5-10v-6z" fill="currentColor"/><path d="M8.8 15l3.2-6.5 3.2 6.5M10 12.6h4" stroke="#020C18" stroke-width="1.8" fill="none" stroke-linecap="round" stroke-linejoin="round"/>' },
  votant: { nom: "Votant", couleur: "text-ivoire", corps: '<circle cx="12" cy="12" r="9.5" fill="currentColor"/><path d="M8.6 9.2l3.4 6 3.4-6" stroke="#020C18" stroke-width="1.8" fill="none" stroke-linecap="round" stroke-linejoin="round"/>' },
  champion: { nom: "Champion de saison", couleur: "text-or", corps: '<path d="M3 8.5l4.6 3.8L12 5l4.4 7.3L21 8.5l-1.8 9.5H4.8z" fill="currentColor"/><path d="M5 20.5h14" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>' },
};

customElements.define("arene-emblem", class extends HTMLElement {
  connectedCallback() {
    const e = EMBLEMES[this.getAttribute("rang")] ?? EMBLEMES.votant;
    const taille = Number(this.getAttribute("taille") ?? 16);
    this.innerHTML = `<svg viewBox="0 0 24 24" width="${taille}" height="${taille}" role="img" aria-label="${e.nom}" class="inline-block align-[-0.15em] ${e.couleur}"><title>${e.nom}</title>${e.corps}</svg>`;
  }
});

customElements.define("arene-avatar", class extends HTMLElement {
  connectedCallback() {
    const nom = this.getAttribute("nom") ?? "?";
    const taille = Number(this.getAttribute("taille") ?? 40);
    const camp = this.getAttribute("camp");
    const anneau = camp === "a" ? "ring-2 ring-camp-a ring-offset-2 ring-offset-nuit" : camp === "b" ? "ring-2 ring-camp-b ring-offset-2 ring-offset-nuit" : "";
    const initiales = nom.split(/\s+/).map((mot) => mot[0]).join("").slice(0, 2).toUpperCase();
    this.innerHTML = `<span class="inline-grid place-items-center rounded-full bg-relief font-titre font-bold text-ivoire ${anneau}" style="width:${taille}px;height:${taille}px;font-size:${Math.round(taille * 0.4)}px" aria-hidden="true">${initiales}</span>`;
  }
});
