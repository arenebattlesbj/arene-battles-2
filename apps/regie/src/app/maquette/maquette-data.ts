export type ScreenId =
  | "home"
  | "duels"
  | "tournaments"
  | "live"
  | "verdict"
  | "wallet"
  | "profile"
  | "auth"
  | "launch";

export interface ThemePalette {
  id: string;
  name: string;
  subtitle: string;
  mood: string;
  vars: {
    bg: string;
    deep: string;
    surface: string;
    raised: string;
    line: string;
    text: string;
    muted: string;
    action: string;
    campA: string;
    campB: string;
    gold: string;
    success: string;
    error: string;
  };
}

export const THEME_PALETTES: ThemePalette[] = [
  {
    id: "cotonou-neon",
    name: "Néon de Cotonou",
    subtitle: "Charte officielle D-027 · Contraste scène",
    mood: "Nuit océane profonde, orange incandescent et bleu électrique pour trancher sous le soleil béninois.",
    vars: {
      bg: "#020C18",
      deep: "#01070F",
      surface: "#071A2C",
      raised: "#0D2540",
      line: "#173352",
      text: "#F5F7FA",
      muted: "#93A4B8",
      action: "#F25F14",
      campA: "#F25F14",
      campB: "#2489E8",
      gold: "#FFC23D",
      success: "#3FBF8F",
      error: "#FF5A4E",
    },
  },
  {
    id: "obsidian-gold",
    name: "Obsidienne & Or Impérial",
    subtitle: "Prestige · Soirées & Trophées",
    mood: "Noir mat ultra-cinéma relevé d'ambre et d'or brossé, façon grande cérémonie de remise de trophée.",
    vars: {
      bg: "#0A090C",
      deep: "#050406",
      surface: "#141218",
      raised: "#1F1C25",
      line: "#2E2938",
      text: "#FAF7F2",
      muted: "#A69E95",
      action: "#F59E0B",
      campA: "#F59E0B",
      campB: "#38BDF8",
      gold: "#FFD666",
      success: "#34D399",
      error: "#FB7185",
    },
  },
  {
    id: "afro-sunset",
    name: "Coucher de Fidjrossè",
    subtitle: "Chaleur · Terracotta & Émeraude",
    mood: "Indigo chaud de fin de journée, corail vif et turquoise atlantique très organique.",
    vars: {
      bg: "#0F0D1A",
      deep: "#080710",
      surface: "#191529",
      raised: "#251F3B",
      line: "#362E54",
      text: "#F9F6F2",
      muted: "#AEA4C2",
      action: "#FF5C35",
      campA: "#FF5C35",
      campB: "#10B981",
      gold: "#FBBF24",
      success: "#34D399",
      error: "#F43F5E",
    },
  },
  {
    id: "midnight-prism",
    name: "Minuit Électrique",
    subtitle: "Haute tension · Scène Urbaine",
    mood: "Ardoise bleutée ultra-propre avec magenta-corail et cyan vif pour un rendu clip vidéo moderne.",
    vars: {
      bg: "#060B14",
      deep: "#03060B",
      surface: "#0E1726",
      raised: "#162236",
      line: "#223450",
      text: "#F8FAFC",
      muted: "#94A3B8",
      action: "#FB4B2C",
      campA: "#FB4B2C",
      campB: "#06B6D4",
      gold: "#FACC15",
      success: "#22C55E",
      error: "#EF4444",
    },
  },
];

export interface DuelItem {
  id: string;
  category: string;
  title: string;
  city: string;
  verdictAt: string;
  votersCount: number;
  durationSec: number;
  creatorA: {
    name: string;
    handle: string;
    district: string;
    photo: string;
    pct: number;
    tagline: string;
  };
  creatorB: {
    name: string;
    handle: string;
    district: string;
    photo: string;
    pct: number;
    tagline: string;
  };
}

export const DUEL_ITEMS: DuelItem[] = [
  {
    id: "dance",
    category: "Danse Afro · Quart de finale",
    title: "Coupé-Décalé vs Afrobeats Freestyle",
    city: "Cotonou · Fidjrossè",
    verdictAt: "21h00",
    votersCount: 14820,
    durationSec: 45,
    creatorA: {
      name: "Zenith",
      handle: "@zenith_229",
      district: "Akpakpa",
      photo: "/maquette/dancer-orange.jpg",
      pct: 54,
      tagline: "Jeu de jambes fulgurant",
    },
    creatorB: {
      name: "Nova",
      handle: "@nova_cotonou",
      district: "Cadjèhoun",
      photo: "/maquette/singer-blue.jpg",
      pct: 46,
      tagline: "Flow & présence scénique",
    },
  },
  {
    id: "voice",
    category: "Voix & Scène · Duel du jour",
    title: "Session acoustique · Qui te donne le frisson ?",
    city: "Porto-Novo",
    verdictAt: "21h00",
    votersCount: 8490,
    durationSec: 60,
    creatorA: {
      name: "Fifamè",
      handle: "@fifame_live",
      district: "Abomey-Calavi",
      photo: "/maquette/chef-stage.jpg",
      pct: 51,
      tagline: "Timbre soul & percussions",
    },
    creatorB: {
      name: "Kessi",
      handle: "@kessi_voix",
      district: "Porto-Novo",
      photo: "/maquette/singer-blue.jpg",
      pct: 49,
      tagline: "Aigus cristallins en direct",
    },
  },
];

export interface GiftItem {
  id: string;
  code: string;
  name: string;
  priceFcfa: number;
  energyGain: number;
  image: string;
}

export const LIVE_GIFTS: GiftItem[] = [
  {
    id: "applause",
    code: "applause",
    name: "Applaudissements",
    priceFcfa: 0,
    energyGain: 4,
    image: "/maquette/gifts/applaudissements.webp",
  },
  {
    id: "drum",
    code: "drum",
    name: "Tambour",
    priceFcfa: 500,
    energyGain: 10,
    image: "/maquette/gifts/tambour.webp",
  },
  {
    id: "flame",
    code: "flame",
    name: "Flamme",
    priceFcfa: 1000,
    energyGain: 14,
    image: "/maquette/gifts/flamme-du-camp.webp",
  },
  {
    id: "crown",
    code: "crown",
    name: "Couronne",
    priceFcfa: 1500,
    energyGain: 18,
    image: "/maquette/gifts/couronne.webp",
  },
  {
    id: "trophy",
    code: "trophy",
    name: "Grande Arène",
    priceFcfa: 3000,
    energyGain: 25,
    image: "/maquette/gifts/grande-arene.webp",
  },
];

export interface BracketMatch {
  id: string;
  stage: "Quarts" | "Demis" | "Finale";
  creatorA: string;
  creatorB: string;
  winner?: "A" | "B";
  status: "REVEALED" | "OPEN" | "UPCOMING";
  isLive?: boolean;
}

export const TOURNAMENT_BRACKET: BracketMatch[] = [
  { id: "q1", stage: "Quarts", creatorA: "Zenith", creatorB: "DakoStyle", winner: "A", status: "REVEALED" },
  { id: "q2", stage: "Quarts", creatorA: "Nova", creatorB: "Koffi Beat", winner: "A", status: "REVEALED" },
  { id: "q3", stage: "Quarts", creatorA: "Fifamè", creatorB: "Merveille", status: "OPEN" },
  { id: "q4", stage: "Quarts", creatorA: "Kessi", creatorB: "Sèna Flow", status: "OPEN" },
  { id: "d1", stage: "Demis", creatorA: "Zenith", creatorB: "Nova", status: "OPEN", isLive: true },
  { id: "d2", stage: "Demis", creatorA: "Vainqueur Q3", creatorB: "Vainqueur Q4", status: "UPCOMING" },
  { id: "f1", stage: "Finale", creatorA: "Finaliste A", creatorB: "Finaliste B", status: "UPCOMING", isLive: true },
];

export const TRIBE_LEADERBOARD = [
  { rank: 1, name: "Tribu Zenith", city: "Akpakpa", supporters: "12 480", badge: "Éclat d'Or" },
  { rank: 2, name: "Tribu Nova", city: "Cadjèhoun", supporters: "11 910", badge: "Flamme Bleue" },
  { rank: 3, name: "Tribu Fifamè", city: "Calavi", supporters: "8 640", badge: "Tambour d'Argent" },
  { rank: 4, name: "Tribu Kessi", city: "Porto-Novo", supporters: "7 120", badge: "Élan" },
];

export const SCREEN_OPTIONS: Array<{ id: ScreenId; label: string; group: "MVP" | "Accès" }> = [
  { id: "home", label: "Accueil", group: "MVP" },
  { id: "duels", label: "Duels Vidéo", group: "MVP" },
  { id: "tournaments", label: "Tournois", group: "MVP" },
  { id: "live", label: "Grand Direct", group: "MVP" },
  { id: "verdict", label: "Verdict 21h", group: "MVP" },
  { id: "wallet", label: "Mobile Money", group: "MVP" },
  { id: "profile", label: "Profil", group: "MVP" },
  { id: "launch", label: "Lancement", group: "Accès" },
  { id: "auth", label: "Connexion", group: "Accès" },
];

export const V1_EVOLUTION_POINTS = [
  {
    zone: "Barre du bas (5 emplacements)",
    mvp: "Accueil · Tournois · (+) Participer · Duels · Profil",
    v1: "Le bouton central (+) ouvre déjà le menu d'action : en V1 il active 'Publier un duel' et 'Lancer un défi' sans déplacer aucun onglet.",
  },
  {
    zone: "Filtres du fil d'accueil",
    mvp: "Pour toi · Tournois · Duels",
    v1: "Ajout naturel de l'onglet 'Tribus & Défis' et des cartes de pronostics sans toucher au design de la carte principale.",
  },
  {
    zone: "Profil créateur & supporter",
    mvp: "Trophées · Votes décisifs · Portefeuille Mobile Money",
    v1: "Débloque l'onglet 'Publications' et le rang de Tribu sur le même modèle de vitrine.",
  },
];

export function formatNumber(amount: number): string {
  return String(Math.round(amount)).replace(/\B(?=(\d{3})+(?!\d))/g, " ");
}

export function formatFcfa(amount: number): string {
  return `${formatNumber(amount)} FCFA`;
}
