"use client";

import type { Moment, Side } from "@arene/contracts";
import Link from "next/link";
import { useMemo, useState } from "react";
import {
  callApi,
  computeTournamentFinances,
  createInitialDemoData,
  formatFcfa,
  LIVE_MOMENTS,
  stageLabel,
  type LiveBattleConsoleState,
  type OrganizerType,
  type PaymentProvider,
  type RegieEntry,
  type RegieMatch,
  type RegiePayment,
  type RegieTournament,
  type SlotsCount,
  type StageName,
} from "../lib/regie-api.ts";

type ActiveTab = "tournaments" | "live" | "payments";

const TAB_TITLES: Record<ActiveTab, string> = {
  tournaments: "Tournois & Tableau",
  live: "Direct & Arbitrage",
  payments: "Mobile Money & Revenus",
};

export function RegieDashboard() {
  const initial = useMemo(() => createInitialDemoData(), []);
  const [activeTab, setActiveTab] = useState<ActiveTab>("tournaments");
  const [tournaments, setTournaments] = useState<RegieTournament[]>(initial.tournaments);
  const [entries, setEntries] = useState<RegieEntry[]>(initial.entries);
  const [matches, setMatches] = useState<RegieMatch[]>(initial.matches);
  const [payments, setPayments] = useState<RegiePayment[]>(initial.payments);
  const [liveBattle, setLiveBattle] = useState<LiveBattleConsoleState>(initial.liveBattle);

  const [selectedTournamentId, setSelectedTournamentId] = useState<string>(initial.tournaments[0]!.id);
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [showConnectionModal, setShowConnectionModal] = useState(false);
  const [apiMode, setApiMode] = useState<"demo" | "connected">("demo");
  const [apiBaseUrl, setApiBaseUrl] = useState("http://localhost:3001");
  const [regieToken, setRegieToken] = useState("");
  const [notice, setNotice] = useState<string | null>(null);

  // Filtre Mobile Money
  const [providerFilter, setProviderFilter] = useState<"ALL" | PaymentProvider>("ALL");
  const [paymentQuery, setPaymentQuery] = useState("");

  // Jury direct
  const [juryScoreA, setJuryScoreA] = useState(8);
  const [juryScoreB, setJuryScoreB] = useState(7);

  // Formulaire nouveau tournoi
  const [formTitle, setFormTitle] = useState("");
  const [formCategory, setFormCategory] = useState("Danse");
  const [formOrganizerType, setFormOrganizerType] = useState<OrganizerType>("ARENE");
  const [formOrganizerName, setFormOrganizerName] = useState("Arène Officiel");
  const [formSlots, setFormSlots] = useState<SlotsCount>(8);
  const [formEntryFee, setFormEntryFee] = useState(2000);
  const [formPrize, setFormPrize] = useState(100000);
  const [formB2bFee, setFormB2bFee] = useState(0);

  const selectedTournament =
    tournaments.find((t) => t.id === selectedTournamentId) ?? tournaments[0]!;
  const selectedEntries = entries.filter((e) => e.tournamentId === selectedTournament.id);
  const selectedMatches = matches
    .filter((m) => m.tournamentId === selectedTournament.id)
    .sort((a, b) => a.roundNumber - b.roundNumber || a.matchOrder - b.matchOrder);

  const finances = computeTournamentFinances(selectedTournament, selectedEntries);

  const globalRevenue = useMemo(() => {
    const succeeded = payments.filter((p) => p.status === "SUCCEEDED");
    return {
      totalCollected: succeeded.reduce((acc, p) => acc + p.amountFcfa, 0),
      areneRevenue: succeeded.reduce((acc, p) => acc + p.areneRevenueFcfa, 0),
      b2bTotal: succeeded
        .filter((p) => p.purpose === "B2B_PACKAGE")
        .reduce((acc, p) => acc + p.amountFcfa, 0),
      pendingCount: payments.filter((p) => p.status === "PENDING").length,
    };
  }, [payments]);

  const filteredPayments = useMemo(() => {
    const q = paymentQuery.trim().toLowerCase();
    return payments.filter((p) => {
      if (providerFilter !== "ALL" && p.provider !== providerFilter) return false;
      if (!q) return true;
      return (
        p.userName.toLowerCase().includes(q) ||
        p.phoneNumber.toLowerCase().includes(q) ||
        p.id.toLowerCase().includes(q)
      );
    });
  }, [payments, providerFilter, paymentQuery]);

  async function handleConnectApi() {
    try {
      const list = await callApi<RegieTournament[]>(apiBaseUrl, regieToken, "/tournaments");
      if (Array.isArray(list) && list.length > 0) {
        setTournaments(list);
        setSelectedTournamentId(list[0]!.id);
      }
      setApiMode("connected");
      setShowConnectionModal(false);
      setNotice("Connexion à l'API Arène établie.");
    } catch (error) {
      setNotice(
        error instanceof Error
          ? `API inaccessible (${error.message}). Simulation locale maintenue.`
          : "API inaccessible. Simulation locale maintenue.",
      );
      setApiMode("demo");
      setShowConnectionModal(false);
    }
  }

  async function handleCreateTournament(e: React.FormEvent) {
    e.preventDefault();
    const title = formTitle.trim();
    if (title.length < 3) {
      setNotice("Le titre du tournoi doit contenir au moins 3 caractères.");
      return;
    }
    const newId = crypto.randomUUID();
    const b2b = formOrganizerType === "B2B_PARTNER" ? formB2bFee : 0;

    if (apiMode === "connected") {
      try {
        const created = await callApi<RegieTournament>(apiBaseUrl, regieToken, "/tournaments", {
          method: "POST",
          body: JSON.stringify({
            title,
            category: formCategory,
            organizerName: formOrganizerName.trim() || "Arène",
            organizerType: formOrganizerType,
            slotsCount: formSlots,
            entryFeeFcfa: formEntryFee,
            guaranteedPrizeFcfa: formPrize,
            b2bPackageFcfa: b2b,
          }),
        });
        setTournaments((prev) => [created, ...prev]);
        setSelectedTournamentId(created.id);
        setShowCreateModal(false);
        setFormTitle("");
        setNotice(`Tournoi « ${created.title} » créé sur le serveur.`);
        return;
      } catch (error) {
        setNotice(error instanceof Error ? error.message : "Erreur lors de la création.");
        return;
      }
    }

    const created: RegieTournament = {
      id: newId,
      title,
      category: formCategory,
      organizerName: formOrganizerName.trim() || "Arène",
      organizerType: formOrganizerType,
      slotsCount: formSlots,
      entryFeeFcfa: formEntryFee,
      guaranteedPrizeFcfa: formPrize,
      areneCommissionBps: 2500,
      b2bPackageFcfa: b2b,
      status: "REGISTRATION",
      currentRound: 1,
      winnerUserId: null,
    };

    const sampleNames = [
      "Moussa",
      "Chantal",
      "Hervé",
      "Nadia",
      "Brice",
      "Félicité",
      "Kévin",
      "Yasmine",
      "Ousmane",
      "Clarisse",
      "Wilfried",
      "Estelle",
      "Rodrigue",
      "Bénédicte",
      "Tanguy",
      "Aminata",
    ].slice(0, formSlots);

    const generatedEntries: RegieEntry[] = sampleNames.map((name, idx) => ({
      id: `${newId}-e-${idx + 1}`,
      tournamentId: newId,
      userId: name.toLowerCase(),
      displayName: name,
      seed: idx + 1,
      entryStatus: idx < formSlots - 2 ? "VALIDATED" : "PAID",
    }));

    setTournaments((prev) => [created, ...prev]);
    setEntries((prev) => [...prev, ...generatedEntries]);
    setSelectedTournamentId(newId);
    setShowCreateModal(false);
    setFormTitle("");
    setNotice(`Tournoi « ${title} » (${formSlots} places) créé et prêt pour validation.`);
  }

  async function handleValidateEntry(entryId: string) {
    if (apiMode === "connected") {
      try {
        await callApi(
          apiBaseUrl,
          regieToken,
          `/tournaments/${selectedTournament.id}/entries/${entryId}/validate`,
          { method: "POST", body: JSON.stringify({}) },
        );
      } catch (error) {
        setNotice(error instanceof Error ? error.message : "Erreur de validation.");
        return;
      }
    }
    setEntries((prev) =>
      prev.map((e) => (e.id === entryId ? { ...e, entryStatus: "VALIDATED" } : e)),
    );
    setNotice("Candidat validé dans le tableau.");
  }

  async function handleStartBracket() {
    const validated = selectedEntries.filter((e) => e.entryStatus === "VALIDATED");
    if (validated.length !== selectedTournament.slotsCount) {
      setNotice(
        `Il faut exactement ${selectedTournament.slotsCount} candidats validés (${validated.length} prêts).`,
      );
      return;
    }

    if (apiMode === "connected") {
      try {
        const res = await callApi<{ matches: RegieMatch[] }>(
          apiBaseUrl,
          regieToken,
          `/tournaments/${selectedTournament.id}/start`,
          { method: "POST" },
        );
        setMatches((prev) => [
          ...prev.filter((m) => m.tournamentId !== selectedTournament.id),
          ...res.matches,
        ]);
        setTournaments((prev) =>
          prev.map((t) => (t.id === selectedTournament.id ? { ...t, status: "LIVE" } : t)),
        );
        setNotice("Arbre du tournoi généré et premier tour ouvert.");
        return;
      } catch (error) {
        setNotice(error instanceof Error ? error.message : "Impossible de lancer le tableau.");
        return;
      }
    }

    const totalRounds = selectedTournament.slotsCount === 8 ? 3 : 4;
    const newMatches: RegieMatch[] = [];
    const firstRoundCount = selectedTournament.slotsCount / 2;
    for (let i = 0; i < firstRoundCount; i++) {
      const a = validated[i * 2]!;
      const b = validated[i * 2 + 1]!;
      newMatches.push({
        id: `${selectedTournament.id}-r1-m${i + 1}`,
        tournamentId: selectedTournament.id,
        roundNumber: 1,
        matchOrder: i + 1,
        stageName: selectedTournament.slotsCount === 8 ? "QUARTERFINAL" : "ROUND_OF_16",
        mode: "RECORDED",
        creatorA: a.displayName,
        creatorB: b.displayName,
        votesA: Math.floor(Math.random() * 90) + 20,
        votesB: Math.floor(Math.random() * 90) + 20,
        winnerSide: null,
        winnerUserId: null,
        status: "OPEN",
      });
    }
    for (let r = 2; r <= totalRounds; r++) {
      const count = selectedTournament.slotsCount / Math.pow(2, r);
      const stageName: StageName =
        r === totalRounds ? "FINAL" : r === totalRounds - 1 ? "SEMIFINAL" : "QUARTERFINAL";
      for (let order = 1; order <= count; order++) {
        newMatches.push({
          id: `${selectedTournament.id}-r${r}-m${order}`,
          tournamentId: selectedTournament.id,
          roundNumber: r,
          matchOrder: order,
          stageName,
          mode: stageName === "FINAL" ? "LIVE" : "RECORDED",
          creatorA: null,
          creatorB: null,
          votesA: 0,
          votesB: 0,
          winnerSide: null,
          winnerUserId: null,
          status: "PENDING",
        });
      }
    }

    setMatches((prev) => [
      ...prev.filter((m) => m.tournamentId !== selectedTournament.id),
      ...newMatches,
    ]);
    setTournaments((prev) =>
      prev.map((t) =>
        t.id === selectedTournament.id ? { ...t, status: "LIVE", currentRound: 1 } : t,
      ),
    );
    setNotice("Arbre d'élimination lancé : le 1er tour est ouvert au vote gratuit.");
  }

  async function handleRevealMatch(match: RegieMatch) {
    if (match.status !== "OPEN" || !match.creatorA || !match.creatorB) return;

    const winnerSide: Side = match.votesA >= match.votesB ? "A" : "B";
    const winnerName = winnerSide === "A" ? match.creatorA : match.creatorB;
    const loserName = winnerSide === "A" ? match.creatorB : match.creatorA;

    if (apiMode === "connected") {
      try {
        await callApi(
          apiBaseUrl,
          regieToken,
          `/tournaments/${selectedTournament.id}/matches/${match.id}/reveal`,
          { method: "POST", body: JSON.stringify({ tiebreakWinnerSide: winnerSide }) },
        );
      } catch (error) {
        setNotice(error instanceof Error ? error.message : "Impossible de révéler le verdict.");
        return;
      }
    }

    const totalRounds = selectedTournament.slotsCount === 8 ? 3 : 4;
    const isFinal = match.roundNumber >= totalRounds;
    const nextRound = match.roundNumber + 1;
    const nextOrder = Math.ceil(match.matchOrder / 2);
    const slotSide: Side = match.matchOrder % 2 === 1 ? "A" : "B";

    setMatches((prev) =>
      prev.map((m) => {
        if (m.id === match.id) {
          return { ...m, status: "REVEALED", winnerSide, winnerUserId: winnerName };
        }
        if (
          !isFinal &&
          m.tournamentId === match.tournamentId &&
          m.roundNumber === nextRound &&
          m.matchOrder === nextOrder
        ) {
          const updatedA = slotSide === "A" ? winnerName : m.creatorA;
          const updatedB = slotSide === "B" ? winnerName : m.creatorB;
          const bothReady = Boolean(updatedA && updatedB);
          return {
            ...m,
            creatorA: updatedA,
            creatorB: updatedB,
            status: bothReady ? "OPEN" : "PENDING",
          };
        }
        return m;
      }),
    );

    setEntries((prev) =>
      prev.map((e) => {
        if (e.tournamentId !== match.tournamentId) return e;
        if (e.displayName === loserName) return { ...e, entryStatus: "ELIMINATED" };
        if (isFinal && e.displayName === winnerName) return { ...e, entryStatus: "CHAMPION" };
        return e;
      }),
    );

    if (isFinal) {
      setTournaments((prev) =>
        prev.map((t) =>
          t.id === match.tournamentId
            ? { ...t, status: "ENDED", winnerUserId: winnerName }
            : t,
        ),
      );
      setNotice(`Verdict final : ${winnerName} remporte ${selectedTournament.title} !`);
    } else {
      setTournaments((prev) =>
        prev.map((t) =>
          t.id === match.tournamentId
            ? { ...t, currentRound: Math.max(t.currentRound, nextRound) }
            : t,
        ),
      );
      setNotice(`${winnerName} qualifié(e) pour le tour suivant.`);
    }
  }

  function pushLiveEvent(label: string) {
    const time = new Date().toLocaleTimeString("fr-FR", { hour12: false });
    setLiveBattle((prev) => ({
      ...prev,
      eventLog: [{ seq: prev.eventLog.length + 1, label, at: time }, ...prev.eventLog],
    }));
  }

  function handleLiveAction(action: "START_ROUND" | "OPEN_VOTE" | "PAUSE" | "RESUME" | "REPLAY" | "REVEAL" | "END") {
    if (action === "START_ROUND") {
      setLiveBattle((prev) => ({
        ...prev,
        status: "LIVE",
        round: prev.round + 1,
        voteOpen: false,
        jurySubmitted: false,
      }));
      pushLiveEvent(`ROUND_STARTED · Manche ${liveBattle.round + 1}`);
      return;
    }
    if (action === "OPEN_VOTE") {
      setLiveBattle((prev) => ({ ...prev, voteOpen: true }));
      pushLiveEvent(`VOTE_OPENED · Manche ${liveBattle.round} (votes cachés D-010)`);
      return;
    }
    if (action === "PAUSE") {
      setLiveBattle((prev) => ({ ...prev, status: "INTERRUPTED", voteOpen: false }));
      pushLiveEvent("BATTLE_PAUSED · Incident technique signalé par la régie");
      return;
    }
    if (action === "RESUME") {
      setLiveBattle((prev) => ({ ...prev, status: "LIVE", voteOpen: true }));
      pushLiveEvent("BATTLE_RESUMED · Reprise synchronisée du direct");
      return;
    }
    if (action === "REPLAY") {
      setLiveBattle((prev) => ({
        ...prev,
        voteOpen: false,
        hiddenVotesA: 0,
        hiddenVotesB: 0,
        jurySubmitted: false,
      }));
      pushLiveEvent(`ROUND_REPLAYED · Manche ${liveBattle.round} annulée et rejouée (D-019)`);
      return;
    }
    if (action === "REVEAL") {
      const publicA = liveBattle.hiddenVotesA;
      const publicB = liveBattle.hiddenVotesB;
      const winner: Side =
        publicA + juryScoreA * 100 >= publicB + juryScoreB * 100 ? "A" : "B";
      const pts = liveBattle.round >= 3 ? 2 : 1;
      setLiveBattle((prev) => ({
        ...prev,
        voteOpen: false,
        lastRevealedWinner: winner,
        scoreA: winner === "A" ? prev.scoreA + pts : prev.scoreA,
        scoreB: winner === "B" ? prev.scoreB + pts : prev.scoreB,
      }));
      pushLiveEvent(
        `ROUND_REVEALED · Camp ${winner === "A" ? "Orange" : "Bleu"} gagne la manche ${liveBattle.round} (+${pts} pt)`,
      );
      return;
    }
    setLiveBattle((prev) => ({ ...prev, status: "ENDED", voteOpen: false }));
    pushLiveEvent("BATTLE_ENDED · Cérémonie du Verdict et Coupe des Supporters attribuées");
  }

  function handleTriggerMoment(moment: Moment) {
    pushLiveEvent(`MOMENT_TRIGGERED · ${moment}`);
    setNotice(`Moment déclenché : ${moment}`);
  }

  async function handleConfirmSandboxPayment(paymentId: string) {
    if (apiMode === "connected") {
      try {
        await callApi(apiBaseUrl, regieToken, `/payments/sandbox/${paymentId}/confirm`, {
          method: "POST",
        });
      } catch (error) {
        setNotice(error instanceof Error ? error.message : "Confirmation impossible.");
        return;
      }
    }
    setPayments((prev) =>
      prev.map((p) => (p.id === paymentId ? { ...p, status: "SUCCEEDED" } : p)),
    );
    setNotice("Paiement Mobile Money confirmé (mode sandbox) et inscrit au journal.");
  }

  const rounds = useMemo(() => {
    const grouped = new Map<number, RegieMatch[]>();
    for (const match of selectedMatches) {
      const arr = grouped.get(match.roundNumber) ?? [];
      arr.push(match);
      grouped.set(match.roundNumber, arr);
    }
    return [...grouped.entries()].sort((a, b) => a[0] - b[0]);
  }, [selectedMatches]);

  return (
    <div className="regie-shell">
      <aside className="regie-sidebar">
        <div>
          <div className="regie-brand">
            <div className="regie-brand-mark" aria-hidden="true">
              A
            </div>
            <span className="regie-brand-title">Arène Régie</span>
          </div>

          <nav className="regie-nav" aria-label="Navigation principale">
            <button
              type="button"
              className={`regie-nav-btn ${activeTab === "tournaments" ? "is-active" : ""}`}
              onClick={() => setActiveTab("tournaments")}
            >
              <span>Tournois &amp; Tableau</span>
            </button>
            <button
              type="button"
              className={`regie-nav-btn ${activeTab === "live" ? "is-active" : ""}`}
              onClick={() => setActiveTab("live")}
            >
              <span>Direct &amp; Arbitrage</span>
            </button>
            <button
              type="button"
              className={`regie-nav-btn ${activeTab === "payments" ? "is-active" : ""}`}
              onClick={() => setActiveTab("payments")}
            >
              <span>Mobile Money &amp; Revenus</span>
            </button>
          </nav>
        </div>

        <div className="regie-sidebar-footer">
          <Link
            href="/maquette"
            className="btn-secondary"
            style={{ textAlign: "center", textDecoration: "none" }}
          >
            Maquette Mobile UI
          </Link>
          <div className="regie-mode-meta">
            Source :{" "}
            <strong style={{ color: apiMode === "connected" ? "var(--success)" : "var(--gold)" }}>
              {apiMode === "connected" ? "API Connectée" : "Simulation Locale"}
            </strong>
          </div>
          <button
            type="button"
            className="btn-secondary"
            onClick={() => setShowConnectionModal(true)}
          >
            Configurer l&apos;API
          </button>
        </div>
      </aside>

      <div className="regie-main">
        {/* Top bar strict 3-zone contract */}
        <header className="regie-topbar">
          <div className="regie-breadcrumb">
            <span>Régie</span>
            <span aria-hidden="true">/</span>
            <strong>{TAB_TITLES[activeTab]}</strong>
          </div>

          <nav className="regie-top-links" aria-label="Accès rapide">
            <button
              type="button"
              className={`regie-top-link ${activeTab === "tournaments" ? "is-active" : ""}`}
              onClick={() => setActiveTab("tournaments")}
            >
              Tableau
            </button>
            <button
              type="button"
              className={`regie-top-link ${activeTab === "live" ? "is-active" : ""}`}
              onClick={() => setActiveTab("live")}
            >
              Direct
            </button>
            <button
              type="button"
              className={`regie-top-link ${activeTab === "payments" ? "is-active" : ""}`}
              onClick={() => setActiveTab("payments")}
            >
              Mobile Money
            </button>
          </nav>

          <div>
            <button
              type="button"
              className="btn-primary"
              onClick={() => setShowCreateModal(true)}
            >
              Nouveau tournoi
            </button>
          </div>
        </header>

        <main className="regie-content">
          {notice && (
            <div className="toast-banner" role="status">
              <span>{notice}</span>
              <button
                type="button"
                className="btn-secondary"
                onClick={() => setNotice(null)}
              >
                Fermer
              </button>
            </div>
          )}

          {/* KPI Summary Row */}
          <section className="kpi-grid" aria-label="Indicateurs clés">
            <div className="kpi-card">
              <span className="kpi-label">Cagnotte du tournoi actif</span>
              <span className="kpi-value is-gold tabular">
                {formatFcfa(finances.totalPrizePoolFcfa)}
              </span>
              <span className="kpi-meta">
                {finances.activeCount} / {selectedTournament.slotsCount} candidats prêts
              </span>
            </div>
            <div className="kpi-card">
              <span className="kpi-label">Revenus Arène (sélection)</span>
              <span className="kpi-value is-ok tabular">
                {formatFcfa(finances.totalAreneRevenueFcfa)}
              </span>
              <span className="kpi-meta">
                Forfait B2B + commission 25 %
              </span>
            </div>
            <div className="kpi-card">
              <span className="kpi-label">Encaissements Mobile Money</span>
              <span className="kpi-value tabular">
                {formatFcfa(globalRevenue.totalCollected)}
              </span>
              <span className="kpi-meta">
                FedaPay &amp; KkiaPay · {globalRevenue.pendingCount} en attente
              </span>
            </div>
            <div className="kpi-card">
              <span className="kpi-label">Revenu net plateforme</span>
              <span className="kpi-value tabular">
                {formatFcfa(globalRevenue.areneRevenue)}
              </span>
              <span className="kpi-meta">
                Dont B2B : {formatFcfa(globalRevenue.b2bTotal)}
              </span>
            </div>
          </section>

          {activeTab === "tournaments" && (
            <>
              <div className="regie-heading-row">
                <div>
                  <h1 className="regie-title">{selectedTournament.title}</h1>
                  <p className="regie-subtitle">
                    {selectedTournament.category} · Organisé par {selectedTournament.organizerName} ·{" "}
                    {selectedTournament.slotsCount} candidats · Inscription{" "}
                    {formatFcfa(selectedTournament.entryFeeFcfa)}
                  </p>
                </div>

                <div style={{ display: "flex", gap: 10, flexWrap: "wrap" }}>
                  <select
                    aria-label="Choisir un tournoi"
                    value={selectedTournament.id}
                    onChange={(e) => setSelectedTournamentId(e.target.value)}
                    style={{
                      minHeight: 40,
                      padding: "8px 12px",
                      borderRadius: 8,
                      border: "1px solid var(--line)",
                      background: "var(--surface)",
                    }}
                  >
                    {tournaments.map((t) => (
                      <option key={t.id} value={t.id}>
                        {t.title} ({t.status})
                      </option>
                    ))}
                  </select>

                  {selectedTournament.status === "REGISTRATION" && (
                    <button
                      type="button"
                      className="btn-primary"
                      onClick={handleStartBracket}
                    >
                      Lancer le Tableau
                    </button>
                  )}
                </div>
              </div>

              <div className="split-2">
                {/* Interactive Bracket Tree */}
                <section className="panel">
                  <div className="panel-header">
                    <div>
                      <h2 className="panel-title">Tableau à élimination directe</h2>
                      <div className="panel-meta">
                        Éliminations enregistrées · Finale en direct · Révélation par la régie
                      </div>
                    </div>
                    {selectedTournament.winnerUserId && (
                      <span className="state-text state-warn">
                        Champion : {selectedTournament.winnerUserId}
                      </span>
                    )}
                  </div>

                  {rounds.length === 0 ? (
                    <div style={{ padding: "24px 0", color: "var(--muted)" }}>
                      Tableau pas encore généré. Valide les{" "}
                      <strong className="tabular">{selectedTournament.slotsCount}</strong>{" "}
                      candidats ci-contre puis clique sur « Lancer le Tableau ».
                    </div>
                  ) : (
                    <div
                      className={`bracket-rounds ${
                        selectedTournament.slotsCount === 16 ? "is-16" : ""
                      }`}
                    >
                      {rounds.map(([roundNum, roundMatches]) => (
                        <div key={roundNum} className="bracket-col">
                          <div className="bracket-col-title">
                            {stageLabel(roundMatches[0]!.stageName)}
                          </div>
                          {roundMatches.map((m) => (
                            <div
                              key={m.id}
                              className={`match-box ${m.mode === "LIVE" ? "is-live" : ""}`}
                            >
                              <div className="match-meta">
                                <span>
                                  Duel {m.matchOrder} ·{" "}
                                  {m.mode === "LIVE" ? "Direct" : "Vidéo"}
                                </span>
                                <span
                                  className={
                                    m.status === "REVEALED"
                                      ? "state-ok"
                                      : m.status === "OPEN"
                                      ? "state-warn"
                                      : "state-muted"
                                  }
                                >
                                  {m.status === "REVEALED"
                                    ? "Verdict rendu"
                                    : m.status === "OPEN"
                                    ? "Votes ouverts"
                                    : "En attente"}
                                </span>
                              </div>

                              <div
                                className={`match-row ${
                                  m.winnerSide === "A" ? "is-winner" : ""
                                }`}
                              >
                                <span className="match-side-a">
                                  {m.creatorA ?? "À définir"}
                                </span>
                                <span className="tabular">{m.votesA} voix</span>
                              </div>
                              <div
                                className={`match-row ${
                                  m.winnerSide === "B" ? "is-winner" : ""
                                }`}
                              >
                                <span className="match-side-b">
                                  {m.creatorB ?? "À définir"}
                                </span>
                                <span className="tabular">{m.votesB} voix</span>
                              </div>

                              {m.status === "OPEN" && m.creatorA && m.creatorB && (
                                <button
                                  type="button"
                                  className="btn-secondary"
                                  style={{ width: "100%", marginTop: 4 }}
                                  onClick={() => handleRevealMatch(m)}
                                >
                                  Révéler le verdict
                                </button>
                              )}
                            </div>
                          ))}
                        </div>
                      ))}
                    </div>
                  )}
                </section>

                {/* Candidate Validation Table */}
                <section className="panel">
                  <div className="panel-header">
                    <div>
                      <h2 className="panel-title">Candidats inscrits</h2>
                      <div className="panel-meta">
                        Validation manuelle avant tirage du tableau
                      </div>
                    </div>
                  </div>

                  <table className="data-table">
                    <thead>
                      <tr>
                        <th>Tête</th>
                        <th>Créateur</th>
                        <th>Statut</th>
                        <th className="num">Action</th>
                      </tr>
                    </thead>
                    <tbody>
                      {selectedEntries.map((entry) => (
                        <tr key={entry.id}>
                          <td className="tabular">#{entry.seed ?? "—"}</td>
                          <td>{entry.displayName}</td>
                          <td>
                            <span
                              className={`state-text ${
                                entry.entryStatus === "CHAMPION"
                                  ? "state-warn"
                                  : entry.entryStatus === "VALIDATED"
                                  ? "state-ok"
                                  : entry.entryStatus === "ELIMINATED"
                                  ? "state-muted"
                                  : "state-warn"
                              }`}
                            >
                              {entry.entryStatus === "VALIDATED"
                                ? "Validé"
                                : entry.entryStatus === "PAID"
                                ? "Payé · à valider"
                                : entry.entryStatus === "ELIMINATED"
                                ? "Éliminé"
                                : entry.entryStatus === "CHAMPION"
                                ? "Champion"
                                : "En attente"}
                            </span>
                          </td>
                          <td className="num">
                            {(entry.entryStatus === "PAID" || entry.entryStatus === "PENDING") && (
                              <button
                                type="button"
                                className="btn-secondary"
                                style={{ minHeight: 32, padding: "4px 10px", fontSize: 12 }}
                                onClick={() => handleValidateEntry(entry.id)}
                              >
                                Valider
                              </button>
                            )}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </section>
              </div>
            </>
          )}

          {activeTab === "live" && (
            <>
              <div className="regie-heading-row">
                <div>
                  <h1 className="regie-title">
                    Direct · {liveBattle.creatorA} vs {liveBattle.creatorB}
                  </h1>
                  <p className="regie-subtitle">
                    Vote public secret jusqu&apos;au Moment de Vérité (D-010) · Cadeaux sans effet sur le score (D-007)
                  </p>
                </div>
                <span
                  className={`state-text ${
                    liveBattle.status === "LIVE"
                      ? "state-ok"
                      : liveBattle.status === "INTERRUPTED"
                      ? "state-err"
                      : "state-warn"
                  }`}
                >
                  État serveur : {liveBattle.status} · Manche {liveBattle.round}
                </span>
              </div>

              <div className="live-stage-banner">
                <div>
                  <div className="kpi-label">Score officiel des manches</div>
                  <div style={{ display: "flex", alignItems: "center", gap: 16, marginTop: 4 }}>
                    <span className="match-side-a" style={{ fontSize: 20 }}>
                      {liveBattle.creatorA} ·{" "}
                      <span className="tabular">{liveBattle.scoreA}</span>
                    </span>
                    <span style={{ color: "var(--muted)" }}>contre</span>
                    <span className="match-side-b" style={{ fontSize: 20 }}>
                      <span className="tabular">{liveBattle.scoreB}</span> ·{" "}
                      {liveBattle.creatorB}
                    </span>
                  </div>
                </div>

                <div>
                  <div className="kpi-label">Fenêtre de vote</div>
                  <div style={{ fontWeight: 700, marginTop: 4 }}>
                    {liveBattle.voteOpen
                      ? "Ouverte (tendance masquée aux spectateurs)"
                      : "Fermée"}
                  </div>
                </div>
              </div>

              <div className="split-2">
                <section className="panel" style={{ display: "flex", flexDirection: "column", gap: 18 }}>
                  <div className="panel-header" style={{ marginBottom: 0 }}>
                    <div>
                      <h2 className="panel-title">Commandes de la régie</h2>
                      <div className="panel-meta">
                        Chaque clic émet un événement officiel séquencé
                      </div>
                    </div>
                  </div>

                  <div className="live-controls-grid">
                    <button
                      type="button"
                      className="btn-secondary"
                      onClick={() => handleLiveAction("START_ROUND")}
                    >
                      Nouvelle manche
                    </button>
                    <button
                      type="button"
                      className="btn-primary"
                      onClick={() => handleLiveAction("OPEN_VOTE")}
                    >
                      Ouvrir le vote
                    </button>
                    <button
                      type="button"
                      className="btn-secondary btn-gold"
                      onClick={() => handleLiveAction("REVEAL")}
                    >
                      Révéler la manche
                    </button>
                    {liveBattle.status === "INTERRUPTED" ? (
                      <button
                        type="button"
                        className="btn-secondary"
                        onClick={() => handleLiveAction("RESUME")}
                      >
                        Reprendre le direct
                      </button>
                    ) : (
                      <button
                        type="button"
                        className="btn-secondary"
                        onClick={() => handleLiveAction("PAUSE")}
                      >
                        Mettre en pause
                      </button>
                    )}
                    <button
                      type="button"
                      className="btn-secondary"
                      onClick={() => handleLiveAction("REPLAY")}
                    >
                      Rejouer la manche (D-019)
                    </button>
                    <button
                      type="button"
                      className="btn-secondary"
                      onClick={() => handleLiveAction("END")}
                    >
                      Clôturer la bataille
                    </button>
                  </div>

                  <div style={{ borderTop: "1px solid var(--line)", paddingTop: 16 }}>
                    <div className="panel-title" style={{ fontSize: 15, marginBottom: 10 }}>
                      Moments scéniques (Cérémonie synchronisée)
                    </div>
                    <div className="live-controls-grid">
                      {LIVE_MOMENTS.map((m) => (
                        <button
                          key={m.code}
                          type="button"
                          className="btn-secondary"
                          onClick={() => handleTriggerMoment(m.code)}
                        >
                          {m.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div style={{ borderTop: "1px solid var(--line)", paddingTop: 16 }}>
                    <div className="panel-title" style={{ fontSize: 15, marginBottom: 10 }}>
                      Notes du jury (0 à 10 · pondération 50 %)
                    </div>
                    <div className="form-grid">
                      <div className="field">
                        <label htmlFor="jury-a">Note {liveBattle.creatorA} (Orange)</label>
                        <input
                          id="jury-a"
                          type="number"
                          min={0}
                          max={10}
                          value={juryScoreA}
                          onChange={(e) => setJuryScoreA(Number(e.target.value))}
                        />
                      </div>
                      <div className="field">
                        <label htmlFor="jury-b">Note {liveBattle.creatorB} (Bleu)</label>
                        <input
                          id="jury-b"
                          type="number"
                          min={0}
                          max={10}
                          value={juryScoreB}
                          onChange={(e) => setJuryScoreB(Number(e.target.value))}
                        />
                      </div>
                    </div>
                  </div>
                </section>

                <section className="panel">
                  <div className="panel-header">
                    <div>
                      <h2 className="panel-title">Journal des événements officiels</h2>
                      <div className="panel-meta">Séquence numérotée du serveur</div>
                    </div>
                  </div>
                  <div className="event-feed">
                    {liveBattle.eventLog.map((ev) => (
                      <div key={ev.seq} className="event-item">
                        <span>
                          <strong className="tabular">#{ev.seq}</strong> · {ev.label}
                        </span>
                        <span className="tabular" style={{ color: "var(--muted)" }}>
                          {ev.at}
                        </span>
                      </div>
                    ))}
                  </div>
                </section>
              </div>
            </>
          )}

          {activeTab === "payments" && (
            <>
              <div className="regie-heading-row">
                <div>
                  <h1 className="regie-title">Encaissements Mobile Money (Bénin)</h1>
                  <p className="regie-subtitle">
                    Suivi FedaPay &amp; KkiaPay en FCFA entiers · 1 crédit = 1 FCFA · Journal en ajout seul
                  </p>
                </div>
              </div>

              <section className="panel">
                <div className="panel-header">
                  <div className="segmented" role="group" aria-label="Filtrer par fournisseur">
                    {(["ALL", "FEDAPAY", "KKIAPAY"] as const).map((prov) => (
                      <button
                        key={prov}
                        type="button"
                        className={`segmented-btn ${providerFilter === prov ? "is-active" : ""}`}
                        onClick={() => setProviderFilter(prov)}
                      >
                        {prov === "ALL" ? "Tous" : prov}
                      </button>
                    ))}
                  </div>

                  <input
                    type="search"
                    aria-label="Rechercher par numéro ou nom"
                    placeholder="Rechercher +229, nom ou référence..."
                    value={paymentQuery}
                    onChange={(e) => setPaymentQuery(e.target.value)}
                    style={{
                      minHeight: 38,
                      padding: "6px 12px",
                      borderRadius: 8,
                      border: "1px solid var(--line)",
                      background: "var(--abyss)",
                      minWidth: 260,
                    }}
                  />
                </div>

                <table className="data-table">
                  <thead>
                    <tr>
                      <th>Référence</th>
                      <th>Fournisseur</th>
                      <th>Objet</th>
                      <th>Payeur</th>
                      <th>Téléphone</th>
                      <th className="num">Montant</th>
                      <th className="num">Part Arène</th>
                      <th>Statut</th>
                      <th className="num">Action</th>
                    </tr>
                  </thead>
                  <tbody>
                    {filteredPayments.map((p) => (
                      <tr key={p.id}>
                        <td className="tabular">{p.id}</td>
                        <td>{p.provider}</td>
                        <td>
                          {p.purpose === "B2B_PACKAGE"
                            ? "Forfait B2B"
                            : p.purpose === "TOURNAMENT_ENTRY"
                            ? "Inscription tournoi"
                            : "Recharge cadeaux"}
                        </td>
                        <td>{p.userName}</td>
                        <td className="tabular">{p.phoneNumber}</td>
                        <td className="num tabular">{formatFcfa(p.amountFcfa)}</td>
                        <td className="num tabular">{formatFcfa(p.areneRevenueFcfa)}</td>
                        <td>
                          <span
                            className={`state-text ${
                              p.status === "SUCCEEDED" ? "state-ok" : "state-warn"
                            }`}
                          >
                            {p.status === "SUCCEEDED" ? "Confirmé" : "En attente"}
                          </span>
                        </td>
                        <td className="num">
                          {p.status === "PENDING" ? (
                            <button
                              type="button"
                              className="btn-secondary"
                              style={{ minHeight: 32, padding: "4px 10px", fontSize: 12 }}
                              onClick={() => handleConfirmSandboxPayment(p.id)}
                            >
                              Confirmer Sandbox
                            </button>
                          ) : (
                            <span style={{ color: "var(--muted)", fontSize: 12 }}>
                              {p.createdAt}
                            </span>
                          )}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </section>
            </>
          )}
        </main>
      </div>

      {/* Modal Nouveau Tournoi */}
      {showCreateModal && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label="Créer un tournoi">
          <form className="modal-panel" onSubmit={handleCreateTournament}>
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
              <h2 className="panel-title">Créer un nouveau tournoi</h2>
              <button
                type="button"
                className="btn-secondary"
                onClick={() => setShowCreateModal(false)}
              >
                Fermer
              </button>
            </div>

            <div className="form-grid">
              <div className="field" style={{ gridColumn: "1 / -1" }}>
                <label htmlFor="t-title">Nom du tournoi</label>
                <input
                  id="t-title"
                  required
                  placeholder="Ex. : Coupe Campus Calavi 2026"
                  value={formTitle}
                  onChange={(e) => setFormTitle(e.target.value)}
                />
              </div>

              <div className="field">
                <label htmlFor="t-cat">Discipline</label>
                <input
                  id="t-cat"
                  required
                  value={formCategory}
                  onChange={(e) => setFormCategory(e.target.value)}
                />
              </div>

              <div className="field">
                <label htmlFor="t-slots">Format du tableau</label>
                <select
                  id="t-slots"
                  value={formSlots}
                  onChange={(e) => setFormSlots(Number(e.target.value) as SlotsCount)}
                >
                  <option value={8}>8 candidats (Quarts → Finale)</option>
                  <option value={16}>16 candidats (Huitièmes → Finale)</option>
                </select>
              </div>

              <div className="field">
                <label htmlFor="t-org-type">Modèle d&apos;organisation</label>
                <select
                  id="t-org-type"
                  value={formOrganizerType}
                  onChange={(e) => setFormOrganizerType(e.target.value as OrganizerType)}
                >
                  <option value="ARENE">Tournoi officiel Arène</option>
                  <option value="B2B_PARTNER">Tournoi clé-en-main B2B</option>
                </select>
              </div>

              <div className="field">
                <label htmlFor="t-org-name">Organisateur / Promoteur</label>
                <input
                  id="t-org-name"
                  value={formOrganizerName}
                  onChange={(e) => setFormOrganizerName(e.target.value)}
                />
              </div>

              <div className="field">
                <label htmlFor="t-entry">Inscription candidat (FCFA)</label>
                <input
                  id="t-entry"
                  type="number"
                  min={0}
                  step={500}
                  value={formEntryFee}
                  onChange={(e) => setFormEntryFee(Number(e.target.value))}
                />
              </div>

              <div className="field">
                <label htmlFor="t-prize">Dotation garantie (FCFA)</label>
                <input
                  id="t-prize"
                  type="number"
                  min={0}
                  step={5000}
                  value={formPrize}
                  onChange={(e) => setFormPrize(Number(e.target.value))}
                />
              </div>

              {formOrganizerType === "B2B_PARTNER" && (
                <div className="field" style={{ gridColumn: "1 / -1" }}>
                  <label htmlFor="t-b2b">Forfait B2B encaissé (FCFA)</label>
                  <input
                    id="t-b2b"
                    type="number"
                    min={0}
                    step={5000}
                    value={formB2bFee}
                    onChange={(e) => setFormB2bFee(Number(e.target.value))}
                  />
                </div>
              )}
            </div>

            <div style={{ display: "flex", justifyContent: "flex-end", gap: 10 }}>
              <button
                type="button"
                className="btn-secondary"
                onClick={() => setShowCreateModal(false)}
              >
                Annuler
              </button>
              <button type="submit" className="btn-primary">
                Créer le tournoi
              </button>
            </div>
          </form>
        </div>
      )}

      {/* Modal Connexion API */}
      {showConnectionModal && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label="Connexion API Arène">
          <div className="modal-panel">
            <h2 className="panel-title">Connexion au serveur Arène (`apps/api`)</h2>
            <p className="panel-meta">
              Le jeton est conservé uniquement en mémoire pendant cette session.
            </p>
            <div className="field">
              <label htmlFor="api-url">Adresse de l&apos;API</label>
              <input
                id="api-url"
                value={apiBaseUrl}
                onChange={(e) => setApiBaseUrl(e.target.value)}
              />
            </div>
            <div className="field">
              <label htmlFor="api-token">Jeton Régie (REGIE_TOKEN ou JWT)</label>
              <input
                id="api-token"
                type="password"
                value={regieToken}
                onChange={(e) => setRegieToken(e.target.value)}
                placeholder="Laisser vide en mode simulation"
              />
            </div>
            <div style={{ display: "flex", justifyContent: "flex-end", gap: 10 }}>
              <button
                type="button"
                className="btn-secondary"
                onClick={() => {
                  setApiMode("demo");
                  setShowConnectionModal(false);
                }}
              >
                Simulation locale
              </button>
              <button type="button" className="btn-primary" onClick={handleConnectApi}>
                Tester et connecter
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
