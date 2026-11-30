import type { BattleStatus, Moment, Side } from "@arene/contracts";

export type SlotsCount = 8 | 16;
export type OrganizerType = "ARENE" | "B2B_PARTNER";
export type StageName = "ROUND_OF_16" | "QUARTERFINAL" | "SEMIFINAL" | "FINAL";
export type PaymentProvider = "FEDAPAY" | "KKIAPAY" | "SANDBOX";
export type PaymentPurpose = "WALLET_TOPUP" | "TOURNAMENT_ENTRY" | "B2B_PACKAGE";

export interface RegieTournament {
  id: string;
  title: string;
  category: string;
  organizerName: string;
  organizerType: OrganizerType;
  slotsCount: SlotsCount;
  entryFeeFcfa: number;
  guaranteedPrizeFcfa: number;
  areneCommissionBps: number;
  b2bPackageFcfa: number;
  status: "REGISTRATION" | "LIVE" | "ENDED";
  currentRound: number;
  winnerUserId: string | null;
}

export interface RegieEntry {
  id: string;
  tournamentId: string;
  userId: string;
  displayName: string;
  seed: number | null;
  entryStatus: "PENDING" | "PAID" | "VALIDATED" | "ELIMINATED" | "CHAMPION";
}

export interface RegieMatch {
  id: string;
  tournamentId: string;
  roundNumber: number;
  matchOrder: number;
  stageName: StageName;
  mode: "RECORDED" | "LIVE";
  creatorA: string | null;
  creatorB: string | null;
  votesA: number;
  votesB: number;
  winnerSide: Side | null;
  winnerUserId: string | null;
  status: "PENDING" | "OPEN" | "REVEALED";
}

export interface RegiePayment {
  id: string;
  provider: PaymentProvider;
  purpose: PaymentPurpose;
  userName: string;
  phoneNumber: string;
  amountFcfa: number;
  areneRevenueFcfa: number;
  prizePoolFcfa: number;
  status: "PENDING" | "SUCCEEDED";
  createdAt: string;
}

export interface LiveBattleConsoleState {
  battleId: string;
  creatorA: string;
  creatorB: string;
  status: BattleStatus;
  round: number;
  scoreA: number;
  scoreB: number;
  voteOpen: boolean;
  hiddenVotesA: number;
  hiddenVotesB: number;
  jurySubmitted: boolean;
  lastRevealedWinner: Side | "DRAW" | null;
  eventLog: Array<{ seq: number; label: string; at: string }>;
}

export function formatFcfa(amount: number): string {
  return `${new Intl.NumberFormat("fr-FR").format(Math.round(amount))} FCFA`;
}

export function computeTournamentFinances(
  tournament: RegieTournament,
  entries: readonly RegieEntry[],
) {
  const activeCount = entries.filter((e) =>
    ["PAID", "VALIDATED", "ELIMINATED", "CHAMPION"].includes(e.entryStatus),
  ).length;
  const collected = tournament.entryFeeFcfa * activeCount;
  const commission = Math.floor((collected * tournament.areneCommissionBps) / 10_000);
  const entryPrizeShare = collected - commission;
  return {
    activeCount,
    totalPrizePoolFcfa: tournament.guaranteedPrizeFcfa + entryPrizeShare,
    totalAreneRevenueFcfa: tournament.b2bPackageFcfa + commission,
    entryCommissionFcfa: commission,
  };
}

export function stageLabel(stage: StageName): string {
  switch (stage) {
    case "ROUND_OF_16":
      return "Huitièmes";
    case "QUARTERFINAL":
      return "Quarts de finale";
    case "SEMIFINAL":
      return "Demi-finales";
    case "FINAL":
      return "Finale en direct";
  }
}

export function createInitialDemoData(): {
  tournaments: RegieTournament[];
  entries: RegieEntry[];
  matches: RegieMatch[];
  payments: RegiePayment[];
  liveBattle: LiveBattleConsoleState;
} {
  const t1Id = "11111111-1111-4111-8111-111111111111";
  const t2Id = "22222222-2222-4222-8222-222222222222";

  const tournaments: RegieTournament[] = [
    {
      id: t1Id,
      title: "Coupe Afrobeat Cotonou",
      category: "Danse & Musique",
      organizerName: "Arène Officiel",
      organizerType: "ARENE",
      slotsCount: 8,
      entryFeeFcfa: 2000,
      guaranteedPrizeFcfa: 100000,
      areneCommissionBps: 2500,
      b2bPackageFcfa: 0,
      status: "LIVE",
      currentRound: 2,
      winnerUserId: null,
    },
    {
      id: t2Id,
      title: "Campus Clash Abomey-Calavi",
      category: "Freestyle Rap",
      organizerName: "Promoteur Bénin Live",
      organizerType: "B2B_PARTNER",
      slotsCount: 8,
      entryFeeFcfa: 1500,
      guaranteedPrizeFcfa: 50000,
      areneCommissionBps: 2500,
      b2bPackageFcfa: 75000,
      status: "REGISTRATION",
      currentRound: 1,
      winnerUserId: null,
    },
  ];

  const t1Names = ["Nova", "Zenith", "Kenza", "Afi", "DakoStyle", "Lina", "Sèna", "Bio"];
  const entries: RegieEntry[] = [
    ...t1Names.map((name, idx) => ({
      id: `e1-${idx + 1}`,
      tournamentId: t1Id,
      userId: name.toLowerCase(),
      displayName: name,
      seed: idx + 1,
      entryStatus: (["Kenza", "Afi", "Lina", "Bio"].includes(name) ? "ELIMINATED" : "VALIDATED") as RegieEntry["entryStatus"],
    })),
    ...["Tchabi", "Mireille", "Koffi", "Awa", "Gilles", "Fadel", "Sonia", "Rayan"].map((name, idx) => ({
      id: `e2-${idx + 1}`,
      tournamentId: t2Id,
      userId: name.toLowerCase(),
      displayName: name,
      seed: idx + 1,
      entryStatus: (idx < 6 ? "VALIDATED" : "PAID") as RegieEntry["entryStatus"],
    })),
  ];

  const matches: RegieMatch[] = [
    {
      id: "m-q1",
      tournamentId: t1Id,
      roundNumber: 1,
      matchOrder: 1,
      stageName: "QUARTERFINAL",
      mode: "RECORDED",
      creatorA: "Nova",
      creatorB: "Bio",
      votesA: 642,
      votesB: 418,
      winnerSide: "A",
      winnerUserId: "Nova",
      status: "REVEALED",
    },
    {
      id: "m-q2",
      tournamentId: t1Id,
      roundNumber: 1,
      matchOrder: 2,
      stageName: "QUARTERFINAL",
      mode: "RECORDED",
      creatorA: "Afi",
      creatorB: "DakoStyle",
      votesA: 310,
      votesB: 489,
      winnerSide: "B",
      winnerUserId: "DakoStyle",
      status: "REVEALED",
    },
    {
      id: "m-q3",
      tournamentId: t1Id,
      roundNumber: 1,
      matchOrder: 3,
      stageName: "QUARTERFINAL",
      mode: "RECORDED",
      creatorA: "Zenith",
      creatorB: "Sèna",
      votesA: 530,
      votesB: 512,
      winnerSide: "A",
      winnerUserId: "Zenith",
      status: "REVEALED",
    },
    {
      id: "m-q4",
      tournamentId: t1Id,
      roundNumber: 1,
      matchOrder: 4,
      stageName: "QUARTERFINAL",
      mode: "RECORDED",
      creatorA: "Kenza",
      creatorB: "Lina",
      votesA: 405,
      votesB: 391,
      winnerSide: "A",
      winnerUserId: "Kenza",
      status: "REVEALED",
    },
    {
      id: "m-s1",
      tournamentId: t1Id,
      roundNumber: 2,
      matchOrder: 1,
      stageName: "SEMIFINAL",
      mode: "RECORDED",
      creatorA: "Nova",
      creatorB: "DakoStyle",
      votesA: 814,
      votesB: 695,
      winnerSide: null,
      winnerUserId: null,
      status: "OPEN",
    },
    {
      id: "m-s2",
      tournamentId: t1Id,
      roundNumber: 2,
      matchOrder: 2,
      stageName: "SEMIFINAL",
      mode: "RECORDED",
      creatorA: "Zenith",
      creatorB: "Kenza",
      votesA: 721,
      votesB: 759,
      winnerSide: null,
      winnerUserId: null,
      status: "OPEN",
    },
    {
      id: "m-f1",
      tournamentId: t1Id,
      roundNumber: 3,
      matchOrder: 1,
      stageName: "FINAL",
      mode: "LIVE",
      creatorA: null,
      creatorB: null,
      votesA: 0,
      votesB: 0,
      winnerSide: null,
      winnerUserId: null,
      status: "PENDING",
    },
  ];

  const payments: RegiePayment[] = [
    {
      id: "pay-101",
      provider: "FEDAPAY",
      purpose: "B2B_PACKAGE",
      userName: "Promoteur Bénin Live",
      phoneNumber: "+2290197221044",
      amountFcfa: 75000,
      areneRevenueFcfa: 75000,
      prizePoolFcfa: 0,
      status: "SUCCEEDED",
      createdAt: "Aujourd'hui 14:20",
    },
    {
      id: "pay-102",
      provider: "KKIAPAY",
      purpose: "WALLET_TOPUP",
      userName: "Aïcha M.",
      phoneNumber: "+2290166451890",
      amountFcfa: 5000,
      areneRevenueFcfa: 1500,
      prizePoolFcfa: 0,
      status: "SUCCEEDED",
      createdAt: "Aujourd'hui 16:05",
    },
    {
      id: "pay-103",
      provider: "FEDAPAY",
      purpose: "TOURNAMENT_ENTRY",
      userName: "Sonia D.",
      phoneNumber: "+2290196112233",
      amountFcfa: 1500,
      areneRevenueFcfa: 375,
      prizePoolFcfa: 1125,
      status: "PENDING",
      createdAt: "Aujourd'hui 17:42",
    },
    {
      id: "pay-104",
      provider: "KKIAPAY",
      purpose: "TOURNAMENT_ENTRY",
      userName: "Rayan K.",
      phoneNumber: "+2290195887766",
      amountFcfa: 1500,
      areneRevenueFcfa: 375,
      prizePoolFcfa: 1125,
      status: "PENDING",
      createdAt: "Aujourd'hui 17:50",
    },
  ];

  const liveBattle: LiveBattleConsoleState = {
    battleId: "finale-cotonou-01",
    creatorA: "Zenith",
    creatorB: "Nova",
    status: "LIVE",
    round: 2,
    scoreA: 1,
    scoreB: 0,
    voteOpen: true,
    hiddenVotesA: 1420,
    hiddenVotesB: 1510,
    jurySubmitted: false,
    lastRevealedWinner: "A",
    eventLog: [
      { seq: 1, label: "BATTLE_CREATED · Zenith vs Nova", at: "20:00:00" },
      { seq: 2, label: "ROUND_STARTED · Manche 1", at: "20:02:10" },
      { seq: 3, label: "ROUND_REVEALED · Camp Orange remporte la manche 1", at: "20:07:05" },
      { seq: 4, label: "VOTE_OPENED · Manche 2 (votes cachés jusqu'à révélation)", at: "20:11:30" },
    ],
  };

  return { tournaments, entries, matches, payments, liveBattle };
}

export async function callApi<T>(
  apiBaseUrl: string,
  regieToken: string,
  path: string,
  options: RequestInit = {},
): Promise<T> {
  const cleanBase = apiBaseUrl.replace(/\/$/, "");
  const headers: Record<string, string> = {
    "Content-Type": "application/json",
    ...(options.headers as Record<string, string> | undefined),
  };
  if (regieToken.trim()) {
    headers.Authorization = `Bearer ${regieToken.trim()}`;
  }
  const response = await fetch(`${cleanBase}${path}`, {
    ...options,
    headers,
  });
  if (!response.ok) {
    const text = await response.text().catch(() => "");
    throw new Error(text || `Erreur API (${response.status})`);
  }
  if (response.status === 204) return undefined as T;
  return (await response.json()) as T;
}

export const LIVE_MOMENTS: Array<{ code: Moment; label: string }> = [
  { code: "CREATORS_ENTRANCE", label: "Entrée des créateurs" },
  { code: "FINAL_COUNTDOWN", label: "Décompte final" },
  { code: "TRUTH", label: "Moment de vérité" },
];
