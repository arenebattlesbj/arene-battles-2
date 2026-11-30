"use client";

import Link from "next/link";
import { useEffect, useMemo, useState, type CSSProperties } from "react";
import "./maquette.css";
import {
  DUEL_ITEMS,
  formatFcfa,
  formatNumber,
  LIVE_GIFTS,
  SCREEN_OPTIONS,
  THEME_PALETTES,
  TOURNAMENT_BRACKET,
  TRIBE_LEADERBOARD,
  V1_EVOLUTION_POINTS,
  type DuelItem,
  type GiftItem,
  type ScreenId,
} from "./maquette-data";

type HomeFilter = "pour_toi" | "tournois" | "duels" | "v1_tribus";
type TournamentTab = "bracket" | "tribus";
type WalletTab = "recharge" | "cadeaux" | "recus";
type AuthMode = "login" | "register";
type MobileProvider = "MTN MoMo" | "Moov Money" | "Celtiis";
type CeremonyPhase = "ready" | "suspense" | "revealed";

function SafeMedia({
  src,
  alt,
  className = "",
  fallbackLabel,
}: {
  src: string;
  alt: string;
  className?: string;
  fallbackLabel?: string;
}) {
  const [failed, setFailed] = useState(false);

  if (failed) {
    return (
      <div
        className={`mq-media-box ${className}`}
        style={{
          display: "grid",
          placeItems: "center",
          padding: 16,
          textAlign: "center",
          color: "rgba(245,247,250,0.72)",
          fontSize: 13,
          fontWeight: 700,
        }}
      >
        {fallbackLabel ?? alt}
      </div>
    );
  }

  return (
    <img
      src={src}
      alt={alt}
      className={`mq-media-img ${className}`}
      onError={() => setFailed(true)}
    />
  );
}

export function MaquetteStudio() {
  const [themeId, setThemeId] = useState<string>(THEME_PALETTES[0]!.id);
  const [activeScreen, setActiveScreen] = useState<ScreenId>("home");
  const [fullscreenMobile, setFullscreenMobile] = useState(false);
  const [showV1Guide, setShowV1Guide] = useState(false);

  // App interactive state
  const [homeFilter, setHomeFilter] = useState<HomeFilter>("pour_toi");
  const [activeDuelIdx, setActiveDuelIdx] = useState(0);
  const [isPlayingVideo, setIsPlayingVideo] = useState(true);
  const [videoSeconds, setVideoSeconds] = useState(14);
  const [spotlightSide, setSpotlightSide] = useState<"ALL" | "A" | "B">("ALL");

  // Fairness rule D-007 & D-023: per-duel selection + vote lock
  const [selectedCandidateByDuel, setSelectedCandidateByDuel] = useState<Record<string, "A" | "B">>({});
  const [votedByDuel, setVotedByDuel] = useState<Record<string, "A" | "B">>({});

  // Tournament & Wallet state
  const [tournamentTab, setTournamentTab] = useState<TournamentTab>("bracket");
  const [walletFcfa, setWalletFcfa] = useState(4500);
  const [walletTab, setWalletTab] = useState<WalletTab>("recharge");
  const [topupAmount, setTopupAmount] = useState(1000);
  const [provider, setProvider] = useState<MobileProvider>("MTN MoMo");
  const [phoneInput, setPhoneInput] = useState("+229 01 97 42 18 05");
  const [receipts, setReceipts] = useState<Array<{ id: string; label: string; amount: string; at: string }>>([
    { id: "REC-4821", label: "Recharge MTN MoMo · +229 97**05", amount: "+5 000 FCFA", at: "Aujourd'hui · 18:40" },
    { id: "REC-4810", label: "Tambour offert à Zenith", amount: "-500 FCFA", at: "Hier · 21:14" },
  ]);

  // Live direct state (D-010 sealed votes)
  const [liveCampPicked, setLiveCampPicked] = useState<"A" | "B" | null>(null);
  const [liveVoteLocked, setLiveVoteLocked] = useState(false);
  const [liveVotersCount, setLiveVotersCount] = useState(48213);
  const [liveEnergyA, setLiveEnergyA] = useState(53);
  const [liveGiftToast, setLiveGiftToast] = useState<{ text: string; img: string } | null>(null);

  // Verdict Ceremony state
  const [ceremonyPhase, setCeremonyPhase] = useState<CeremonyPhase>("ready");
  const [ceremonyFlashSide, setCeremonyFlashSide] = useState<"A" | "B">("A");

  // Auth & Action Sheet
  const [authMode, setAuthMode] = useState<AuthMode>("login");
  const [showCenterSheet, setShowCenterSheet] = useState(false);
  const [appToast, setAppToast] = useState<string | null>(null);

  const activeTheme = useMemo(
    () => THEME_PALETTES.find((t) => t.id === themeId) ?? THEME_PALETTES[0]!,
    [themeId],
  );

  const activeDuel: DuelItem = DUEL_ITEMS[activeDuelIdx] ?? DUEL_ITEMS[0]!;
  const duelSelected = selectedCandidateByDuel[activeDuel.id] ?? null;
  const duelVoted = votedByDuel[activeDuel.id] ?? null;

  const themeVarsStyle = useMemo(
    () =>
      ({
        "--mq-bg": activeTheme.vars.bg,
        "--mq-deep": activeTheme.vars.deep,
        "--mq-surface": activeTheme.vars.surface,
        "--mq-raised": activeTheme.vars.raised,
        "--mq-line": activeTheme.vars.line,
        "--mq-text": activeTheme.vars.text,
        "--mq-muted": activeTheme.vars.muted,
        "--mq-action": activeTheme.vars.action,
        "--mq-camp-a": activeTheme.vars.campA,
        "--mq-camp-b": activeTheme.vars.campB,
        "--mq-gold": activeTheme.vars.gold,
        "--mq-success": activeTheme.vars.success,
        "--mq-error": activeTheme.vars.error,
      }) as CSSProperties,
    [activeTheme],
  );

  useEffect(() => {
    if (!appToast) return;
    const t = setTimeout(() => setAppToast(null), 2800);
    return () => clearTimeout(t);
  }, [appToast]);

  useEffect(() => {
    if (activeScreen !== "duels" || !isPlayingVideo) return;
    const timer = setInterval(() => {
      setVideoSeconds((prev) => (prev + 1 > activeDuel.durationSec ? 0 : prev + 1));
    }, 1000);
    return () => clearInterval(timer);
  }, [activeScreen, isPlayingVideo, activeDuel.durationSec]);

  useEffect(() => {
    if (ceremonyPhase !== "suspense") return;
    const flash = setInterval(() => {
      setCeremonyFlashSide((prev) => (prev === "A" ? "B" : "A"));
    }, 260);
    const finish = setTimeout(() => {
      setCeremonyPhase("revealed");
    }, 2400);
    return () => {
      clearInterval(flash);
      clearTimeout(finish);
    };
  }, [ceremonyPhase]);

  function notify(message: string) {
    setAppToast(message);
  }

  function handleConfirmVote() {
    if (!duelSelected || duelVoted) return;
    setVotedByDuel((prev) => ({ ...prev, [activeDuel.id]: duelSelected }));
    const chosenName = duelSelected === "A" ? activeDuel.creatorA.name : activeDuel.creatorB.name;
    notify(`Vote gratuit enregistré pour ${chosenName} · Reçu #AR-${98400 + activeDuelIdx}`);
  }

  function handleSendGift(gift: GiftItem) {
    if (gift.priceFcfa > walletFcfa) {
      notify("Solde insuffisant · Recharge via Mobile Money");
      setActiveScreen("wallet");
      return;
    }
    if (gift.priceFcfa > 0) {
      setWalletFcfa((prev) => prev - gift.priceFcfa);
      setReceipts((prev) => [
        {
          id: `REC-${Math.floor(1000 + Math.random() * 8999)}`,
          label: `${gift.name} envoyé en direct`,
          amount: `-${formatFcfa(gift.priceFcfa)}`,
          at: "À l'instant",
        },
        ...prev,
      ]);
    }
    const targetName = liveCampPicked === "B" ? "Nova" : "Zenith";
    setLiveEnergyA((prev) => {
      const delta = liveCampPicked === "B" ? -Math.min(4, Math.round(gift.energyGain / 4)) : Math.min(4, Math.round(gift.energyGain / 4));
      return Math.max(20, Math.min(80, prev + delta));
    });
    setLiveGiftToast({
      text: `Toi · ${gift.name} pour ${targetName}`,
      img: gift.image,
    });
    setTimeout(() => setLiveGiftToast(null), 2600);
  }

  function handleTopup() {
    setWalletFcfa((prev) => prev + topupAmount);
    setReceipts((prev) => [
      {
        id: `REC-${Math.floor(5000 + Math.random() * 4000)}`,
        label: `Recharge ${provider} · ${phoneInput.slice(-8)}`,
        amount: `+${formatFcfa(topupAmount)}`,
        at: "À l'instant",
      },
      ...prev,
    ]);
    notify(`+${formatFcfa(topupAmount)} ajoutés via ${provider}`);
  }

  const showChrome = activeScreen !== "launch" && activeScreen !== "auth";

  return (
    <div
      className={`mq-studio ${fullscreenMobile ? "is-fullscreen" : ""}`}
      style={themeVarsStyle}
    >
      {!fullscreenMobile && (
        <header className="mq-topbar">
          <div className="mq-topbar-left">
            <Link href="/" className="mq-back-link">
              ← Régie
            </Link>
            <span className="mq-brand-title">Arène · Studio Maquette Mobile</span>
          </div>

          <nav className="mq-topbar-screens" aria-label="Écrans de l'application">
            {SCREEN_OPTIONS.map((item) => (
              <button
                key={item.id}
                type="button"
                className={`mq-screen-tab ${activeScreen === item.id ? "is-active" : ""}`}
                onClick={() => {
                  setActiveScreen(item.id);
                  setShowCenterSheet(false);
                }}
              >
                {item.label}
              </button>
            ))}
          </nav>

          <div className="mq-topbar-actions">
            <button
              type="button"
              className="mq-btn-ghost"
              onClick={() => setShowV1Guide((v) => !v)}
            >
              {showV1Guide ? "Masquer V1" : "Plan V1"}
            </button>
            <button
              type="button"
              className="mq-btn-accent"
              onClick={() => setFullscreenMobile(true)}
            >
              Plein écran mobile
            </button>
          </div>
        </header>
      )}

      {fullscreenMobile && (
        <button
          type="button"
          className="mq-fullscreen-exit"
          onClick={() => setFullscreenMobile(false)}
        >
          Quitter plein écran
        </button>
      )}

      <div className="mq-workspace">
        {!fullscreenMobile && (
          <aside className="mq-controls-panel">
            <section className="mq-panel-card">
              <div>
                <h2 className="mq-panel-title">Ambiance &amp; Couleurs</h2>
                <p className="mq-panel-sub">
                  Teste 4 directions de couleurs en direct sur tous les écrans du téléphone.
                </p>
              </div>
              <div className="mq-palette-list">
                {THEME_PALETTES.map((palette) => {
                  const isActive = palette.id === themeId;
                  return (
                    <button
                      key={palette.id}
                      type="button"
                      className={`mq-palette-item ${isActive ? "is-active" : ""}`}
                      onClick={() => setThemeId(palette.id)}
                    >
                      <div className="mq-palette-head">
                        <span className="mq-palette-name">{palette.name}</span>
                        <span className="mq-swatches" aria-hidden="true">
                          <span className="mq-swatch" style={{ background: palette.vars.bg }} />
                          <span className="mq-swatch" style={{ background: palette.vars.campA }} />
                          <span className="mq-swatch" style={{ background: palette.vars.campB }} />
                          <span className="mq-swatch" style={{ background: palette.vars.gold }} />
                        </span>
                      </div>
                      <span className="mq-palette-desc">{palette.subtitle}</span>
                      {isActive && <span className="mq-palette-desc">{palette.mood}</span>}
                    </button>
                  );
                })}
              </div>
            </section>

            {showV1Guide ? (
              <section className="mq-panel-card">
                <div>
                  <h2 className="mq-panel-title">Évolution MVP → V1 sans refonte</h2>
                  <p className="mq-panel-sub">
                    L&apos;ossature actuelle intègre déjà les emplacements pour la V1.
                  </p>
                </div>
                <div className="mq-v1-list">
                  {V1_EVOLUTION_POINTS.map((point) => (
                    <div key={point.zone} className="mq-v1-item">
                      <span className="mq-v1-zone">{point.zone}</span>
                      <span className="mq-v1-copy">
                        <strong>MVP :</strong> {point.mvp}
                      </span>
                      <span className="mq-v1-copy">
                        <strong>V1 :</strong> {point.v1}
                      </span>
                    </div>
                  ))}
                </div>
              </section>
            ) : (
              <section className="mq-panel-card">
                <div>
                  <h2 className="mq-panel-title">Scénario à tester</h2>
                  <p className="mq-panel-sub">
                    Clique directement dans le téléphone à droite pour ressentir chaque moment :
                    choisir un favori sur le duel vidéo, envoyer un tambour en direct ou lancer le
                    verdict de 21h.
                  </p>
                </div>
              </section>
            )}
          </aside>
        )}

        <main className="mq-phone-stage">
          <div className="mq-phone-frame">
            {appToast && <div className="mq-toast-floating">{appToast}</div>}

            {showChrome && (
              <header className="mq-app-header">
                <div className="mq-app-brand">
                  <div className="mq-logo-dot" aria-hidden="true">
                    A
                  </div>
                  <span className="mq-app-title">Arène</span>
                </div>
                <div className="mq-header-actions">
                  <button
                    type="button"
                    className="mq-wallet-chip"
                    onClick={() => setActiveScreen("wallet")}
                  >
                    <span className="mq-wallet-dot" aria-hidden="true" />
                    <span>{formatFcfa(walletFcfa)}</span>
                  </button>
                  <button
                    type="button"
                    className="mq-icon-btn"
                    aria-label="Voir le verdict de 21h"
                    onClick={() => setActiveScreen("verdict")}
                    title="Cérémonie 21h"
                  >
                    21h
                  </button>
                </div>
              </header>
            )}

            <div className="mq-app-scroll">
              {/* 1. LANCEMENT */}
              {activeScreen === "launch" && (
                <div
                  className="mq-hero-card"
                  style={{ minHeight: "100%", borderRadius: 0, border: "none", padding: 24 }}
                >
                  <div className="mq-hero-bg">
                    <SafeMedia
                      src="/maquette/arena-hero.jpg"
                      alt="Grande scène Arène à Cotonou"
                    />
                  </div>
                  <div className="mq-hero-scrim" />
                  <div className="mq-hero-content" style={{ gap: 14 }}>
                    <div className="mq-live-kicker">
                      <span className="mq-pulse-dot" aria-hidden="true" />
                      <span>Cotonou · Direct &amp; Tournois chaque soir</span>
                    </div>
                    <h1 style={{ margin: 0, fontSize: 34, lineHeight: 1.05, fontWeight: 800 }}>
                      Là où le public décide.
                    </h1>
                    <p style={{ margin: 0, fontSize: 15, color: "rgba(245,247,250,0.85)", lineHeight: 1.45 }}>
                      Vote gratuitement sur les duels, vibre pendant le grand direct et vis la
                      cérémonie du verdict à 21h.
                    </p>
                    <div style={{ display: "flex", flexDirection: "column", gap: 10, marginTop: 8 }}>
                      <button
                        type="button"
                        className="mq-btn-primary-lg"
                        onClick={() => setActiveScreen("home")}
                      >
                        Entrer dans l&apos;Arène
                      </button>
                      <button
                        type="button"
                        className="mq-btn-secondary-lg"
                        onClick={() => setActiveScreen("auth")}
                      >
                        J&apos;ai déjà un compte
                      </button>
                    </div>
                  </div>
                </div>
              )}

              {/* 2. CONNEXION / INSCRIPTION */}
              {activeScreen === "auth" && (
                <div className="mq-screen-pad" style={{ paddingTop: 28 }}>
                  <div className="mq-app-brand" style={{ marginBottom: 4 }}>
                    <div className="mq-logo-dot" aria-hidden="true">
                      A
                    </div>
                    <span className="mq-app-title">Arène</span>
                  </div>

                  <div>
                    <h1 style={{ margin: "0 0 6px", fontSize: 26, fontWeight: 800 }}>
                      {authMode === "login" ? "Bon retour sur la scène" : "Rejoins l'Arène"}
                    </h1>
                    <p style={{ margin: 0, fontSize: 14, color: "var(--mq-muted)" }}>
                      {authMode === "login"
                        ? "Connecte-toi pour voter et suivre tes tournois."
                        : "Crée ton profil gratuitement en 20 secondes."}
                    </p>
                  </div>

                  <div className="mq-underline-tabs">
                    <button
                      type="button"
                      className={`mq-underline-tab ${authMode === "login" ? "is-active" : ""}`}
                      onClick={() => setAuthMode("login")}
                    >
                      Se connecter
                    </button>
                    <button
                      type="button"
                      className={`mq-underline-tab ${authMode === "register" ? "is-active" : ""}`}
                      onClick={() => setAuthMode("register")}
                    >
                      Créer un compte
                    </button>
                  </div>

                  <div style={{ display: "flex", flexDirection: "column", gap: 12 }}>
                    {authMode === "register" && (
                      <input
                        className="mq-input"
                        placeholder="Nom de créateur ou pseudo"
                        defaultValue="Afiavi_229"
                      />
                    )}
                    <input
                      className="mq-input"
                      placeholder="Téléphone (+229) ou e-mail"
                      defaultValue="+229 01 97 42 18 05"
                    />
                    <input
                      className="mq-input"
                      type="password"
                      placeholder="Mot de passe"
                      defaultValue="••••••••••"
                    />
                    <button
                      type="button"
                      className="mq-btn-primary-lg"
                      onClick={() => {
                        notify("Session ouverte · Bienvenue Afiavi");
                        setActiveScreen("home");
                      }}
                    >
                      {authMode === "login" ? "Connexion immédiate" : "Valider mon inscription"}
                    </button>
                  </div>

                  <div
                    style={{
                      display: "grid",
                      gridTemplateColumns: "1fr 1fr",
                      gap: 10,
                      marginTop: 4,
                    }}
                  >
                    <button
                      type="button"
                      className="mq-btn-secondary-lg"
                      onClick={() => {
                        notify("Connexion Google simulée");
                        setActiveScreen("home");
                      }}
                    >
                      Google
                    </button>
                    <button
                      type="button"
                      className="mq-btn-secondary-lg"
                      onClick={() => setActiveScreen("launch")}
                    >
                      Retour accueil
                    </button>
                  </div>
                </div>
              )}

              {/* 3. ACCUEIL */}
              {activeScreen === "home" && (
                <div className="mq-screen-pad">
                  <div className="mq-underline-tabs" role="tablist">
                    <button
                      type="button"
                      className={`mq-underline-tab ${homeFilter === "pour_toi" ? "is-active" : ""}`}
                      onClick={() => setHomeFilter("pour_toi")}
                    >
                      Pour toi
                    </button>
                    <button
                      type="button"
                      className={`mq-underline-tab ${homeFilter === "tournois" ? "is-active" : ""}`}
                      onClick={() => setHomeFilter("tournois")}
                    >
                      Tournois
                    </button>
                    <button
                      type="button"
                      className={`mq-underline-tab ${homeFilter === "duels" ? "is-active" : ""}`}
                      onClick={() => setHomeFilter("duels")}
                    >
                      Duels
                    </button>
                    <button
                      type="button"
                      className={`mq-underline-tab ${homeFilter === "v1_tribus" ? "is-active" : ""}`}
                      onClick={() => setHomeFilter("v1_tribus")}
                    >
                      Défis <span className="mq-v1-hint">V1</span>
                    </button>
                  </div>

                  {homeFilter === "v1_tribus" ? (
                    <section className="mq-balance-card" style={{ gap: 10 }}>
                      <span style={{ fontSize: 12, fontWeight: 700, color: "var(--mq-gold)" }}>
                        Aperçu d&apos;évolution V1
                      </span>
                      <strong style={{ fontSize: 18 }}>Publications, Défis libres &amp; Tribus</strong>
                      <p style={{ margin: 0, fontSize: 14, color: "var(--mq-muted)", lineHeight: 1.5 }}>
                        En V1, cet onglet déjà en place accueillera les défis communautaires et
                        pronostics entre amis sans modifier la navigation principale.
                      </p>
                      <button
                        type="button"
                        className="mq-btn-primary-lg"
                        onClick={() => setHomeFilter("pour_toi")}
                      >
                        Revenir au flux MVP
                      </button>
                    </section>
                  ) : (
                    <>
                      {/* Hero Grand Direct */}
                      <section className="mq-hero-card">
                        <div className="mq-hero-bg">
                          <SafeMedia
                            src="/maquette/arena-hero.jpg"
                            alt="Grand Direct Coupe de Cotonou"
                          />
                        </div>
                        <div className="mq-hero-scrim" />
                        <div className="mq-hero-content">
                          <div className="mq-live-kicker">
                            <span className="mq-pulse-dot" aria-hidden="true" />
                            <span>En direct · Demi-finale</span>
                          </div>
                          <h2 className="mq-hero-title">Zenith vs Nova · Coupe de Cotonou</h2>
                          <div className="mq-hero-meta">
                            48 213 spectateurs · Verdict à 21h00 · Vote gratuit
                          </div>
                          <div className="mq-hero-cta-row">
                            <button
                              type="button"
                              className="mq-btn-primary-lg"
                              onClick={() => setActiveScreen("live")}
                            >
                              Entrer dans le direct
                            </button>
                            <button
                              type="button"
                              className="mq-btn-secondary-lg"
                              onClick={() => setActiveScreen("tournaments")}
                            >
                              Tableau
                            </button>
                          </div>
                        </div>
                      </section>

                      {/* Featured Split Duel */}
                      <section style={{ display: "flex", flexDirection: "column", gap: 10 }}>
                        <div className="mq-section-head">
                          <h3 className="mq-section-title">Duel vedette du jour</h3>
                          <button
                            type="button"
                            className="mq-section-action"
                            onClick={() => setActiveScreen("duels")}
                          >
                            Mode vidéo →
                          </button>
                        </div>

                        <div className="mq-duel-stage-card">
                          <div className="mq-split-arena is-compact">
                            <button
                              type="button"
                              className="mq-candidate-pane"
                              onClick={() => setActiveScreen("duels")}
                            >
                              <SafeMedia
                                src={DUEL_ITEMS[0]!.creatorA.photo}
                                alt={DUEL_ITEMS[0]!.creatorA.name}
                              />
                              <div className="mq-pane-scrim" />
                              <div className="mq-pane-footer">
                                <span className="mq-camp-bar-a" />
                                <span className="mq-creator-name">{DUEL_ITEMS[0]!.creatorA.name}</span>
                                <span className="mq-creator-sub">{DUEL_ITEMS[0]!.creatorA.district}</span>
                              </div>
                            </button>
                            <button
                              type="button"
                              className="mq-candidate-pane"
                              onClick={() => setActiveScreen("duels")}
                            >
                              <SafeMedia
                                src={DUEL_ITEMS[0]!.creatorB.photo}
                                alt={DUEL_ITEMS[0]!.creatorB.name}
                              />
                              <div className="mq-pane-scrim" />
                              <div className="mq-pane-footer">
                                <span className="mq-camp-bar-b" />
                                <span className="mq-creator-name">{DUEL_ITEMS[0]!.creatorB.name}</span>
                                <span className="mq-creator-sub">{DUEL_ITEMS[0]!.creatorB.district}</span>
                              </div>
                            </button>
                            <div className="mq-vs-emblem">VS</div>
                          </div>
                          <div className="mq-duel-body">
                            <div style={{ fontSize: 13, color: "var(--mq-muted)" }}>
                              {DUEL_ITEMS[0]!.category} · {formatNumber(DUEL_ITEMS[0]!.votersCount)} votants
                            </div>
                            <button
                              type="button"
                              className="mq-btn-primary-lg"
                              onClick={() => setActiveScreen("duels")}
                            >
                              Regarder et voter gratuitement
                            </button>
                          </div>
                        </div>
                      </section>

                      {/* Secondary Duel Preview */}
                      <section style={{ display: "flex", flexDirection: "column", gap: 10 }}>
                        <div className="mq-section-head">
                          <h3 className="mq-section-title">Cérémonie de 21h</h3>
                          <button
                            type="button"
                            className="mq-section-action"
                            onClick={() => setActiveScreen("verdict")}
                          >
                            Simuler →
                          </button>
                        </div>
                        <button
                          type="button"
                          className="mq-match-card"
                          onClick={() => setActiveScreen("verdict")}
                        >
                          <div className="mq-match-row is-winner">
                            <span>Moment de Vérité · Prix 130 000 FCFA</span>
                            <span>21h00</span>
                          </div>
                          <div className="mq-match-meta">
                            <span>Révélation synchronisée pour tout le Bénin</span>
                            <span style={{ color: "var(--mq-action)", fontWeight: 700 }}>Ouvrir</span>
                          </div>
                        </button>
                      </section>
                    </>
                  )}
                </div>
              )}

              {/* 4. DUELS VIDÉO */}
              {activeScreen === "duels" && (
                <div className="mq-screen-pad">
                  <div className="mq-section-head">
                    <div>
                      <div style={{ fontSize: 12, fontWeight: 700, color: "var(--mq-gold)" }}>
                        {activeDuel.category}
                      </div>
                      <h2 className="mq-section-title" style={{ marginTop: 2 }}>
                        {activeDuel.title}
                      </h2>
                    </div>
                    <button
                      type="button"
                      className="mq-section-action"
                      onClick={() => {
                        setActiveDuelIdx((prev) => (prev + 1) % DUEL_ITEMS.length);
                        setVideoSeconds(4);
                        setSpotlightSide("ALL");
                      }}
                    >
                      Duel suivant →
                    </button>
                  </div>

                  <div className="mq-duel-stage-card">
                    <div className="mq-split-arena">
                      <div className="mq-video-overlay-bar">
                        <button
                          type="button"
                          className="mq-play-toggle"
                          onClick={() => setIsPlayingVideo((p) => !p)}
                        >
                          <span>{isPlayingVideo ? "Pause" : "Lire"}</span>
                          {isPlayingVideo && (
                            <span className="mq-eq-bars" aria-hidden="true">
                              <span className="mq-eq-bar" />
                              <span className="mq-eq-bar" />
                              <span className="mq-eq-bar" />
                            </span>
                          )}
                          <span className="tabular">
                            0:{String(videoSeconds).padStart(2, "0")} / 0:{activeDuel.durationSec}
                          </span>
                        </button>
                        <button
                          type="button"
                          className="mq-play-toggle"
                          onClick={() =>
                            setSpotlightSide((s) => (s === "ALL" ? "A" : s === "A" ? "B" : "ALL"))
                          }
                        >
                          {spotlightSide === "ALL"
                            ? "Vue partagée"
                            : spotlightSide === "A"
                              ? `Focus ${activeDuel.creatorA.name}`
                              : `Focus ${activeDuel.creatorB.name}`}
                        </button>
                      </div>

                      <button
                        type="button"
                        className={`mq-candidate-pane ${
                          duelSelected === "A" ? "is-selected-a" : ""
                        } ${spotlightSide === "B" ? "is-dimmed" : ""}`}
                        onClick={() => {
                          if (!duelVoted) {
                            setSelectedCandidateByDuel((prev) => ({
                              ...prev,
                              [activeDuel.id]: "A",
                            }));
                          }
                        }}
                      >
                        <SafeMedia
                          src={activeDuel.creatorA.photo}
                          alt={activeDuel.creatorA.name}
                        />
                        <div className="mq-pane-scrim" />
                        <div className="mq-pane-footer">
                          <span className="mq-camp-bar-a" />
                          <span className="mq-creator-name">{activeDuel.creatorA.name}</span>
                          <span className="mq-creator-sub">{activeDuel.creatorA.tagline}</span>
                        </div>
                      </button>

                      <button
                        type="button"
                        className={`mq-candidate-pane ${
                          duelSelected === "B" ? "is-selected-b" : ""
                        } ${spotlightSide === "A" ? "is-dimmed" : ""}`}
                        onClick={() => {
                          if (!duelVoted) {
                            setSelectedCandidateByDuel((prev) => ({
                              ...prev,
                              [activeDuel.id]: "B",
                            }));
                          }
                        }}
                      >
                        <SafeMedia
                          src={activeDuel.creatorB.photo}
                          alt={activeDuel.creatorB.name}
                        />
                        <div className="mq-pane-scrim" />
                        <div className="mq-pane-footer">
                          <span className="mq-camp-bar-b" />
                          <span className="mq-creator-name">{activeDuel.creatorB.name}</span>
                          <span className="mq-creator-sub">{activeDuel.creatorB.tagline}</span>
                        </div>
                      </button>

                      <div className="mq-vs-emblem">VS</div>
                    </div>

                    <div className="mq-progress-track">
                      <div
                        className="mq-progress-fill"
                        style={{
                          width: `${Math.min(100, (videoSeconds / activeDuel.durationSec) * 100)}%`,
                        }}
                      />
                    </div>

                    <div className="mq-duel-body">
                      {/* D-027 / D-007 neutral until choice -> chosen camp color */}
                      <button
                        type="button"
                        className={`mq-vote-cta ${
                          duelVoted
                            ? "is-locked"
                            : duelSelected === "A"
                              ? "is-camp-a"
                              : duelSelected === "B"
                                ? "is-camp-b"
                                : ""
                        }`}
                        onClick={handleConfirmVote}
                        disabled={!duelSelected || Boolean(duelVoted)}
                      >
                        {duelVoted
                          ? `Vote enregistré pour ${
                              duelVoted === "A"
                                ? activeDuel.creatorA.name
                                : activeDuel.creatorB.name
                            }`
                          : duelSelected === "A"
                            ? `Voter pour ${activeDuel.creatorA.name} (Gratuit)`
                            : duelSelected === "B"
                              ? `Voter pour ${activeDuel.creatorB.name} (Gratuit)`
                              : "Choisis ton favori ci-dessus"}
                      </button>

                      {/* D-023 trend revealed ONLY after user votes */}
                      {duelVoted ? (
                        <div className="mq-trend-box">
                          <div className="mq-trend-labels">
                            <span style={{ color: "var(--mq-camp-a)" }}>
                              {activeDuel.creatorA.name} · {activeDuel.creatorA.pct} %
                            </span>
                            <span style={{ color: "var(--mq-camp-b)" }}>
                              {activeDuel.creatorB.pct} % · {activeDuel.creatorB.name}
                            </span>
                          </div>
                          <div className="mq-trend-track">
                            <div
                              className="mq-trend-a"
                              style={{ width: `${activeDuel.creatorA.pct}%` }}
                            />
                            <div
                              className="mq-trend-b"
                              style={{ width: `${activeDuel.creatorB.pct}%` }}
                            />
                          </div>
                          <div style={{ fontSize: 12, color: "var(--mq-muted)", display: "flex", justifyContent: "space-between" }}>
                            <span>Verdict officiel à {activeDuel.verdictAt}</span>
                            <button
                              type="button"
                              className="mq-section-action"
                              style={{ padding: 0 }}
                              onClick={() => notify("Lien d'invitation WhatsApp prêt")}
                            >
                              Partager sur WhatsApp
                            </button>
                          </div>
                        </div>
                      ) : (
                        <div style={{ fontSize: 12, color: "var(--mq-muted)", textAlign: "center" }}>
                          Vote gratuit · La tendance s&apos;affiche uniquement après ton vote
                        </div>
                      )}
                    </div>
                  </div>
                </div>
              )}

              {/* 5. TOURNOIS */}
              {activeScreen === "tournaments" && (
                <div className="mq-screen-pad">
                  <section className="mq-balance-card">
                    <div style={{ fontSize: 12, fontWeight: 700, color: "var(--mq-gold)" }}>
                      Tournoi officiel · Cotonou
                    </div>
                    <h2 style={{ margin: 0, fontSize: 21, fontWeight: 800 }}>
                      Grand Prix Danse Urbaine
                    </h2>
                    <div className="mq-balance-figure">{formatFcfa(130000)}</div>
                    <div style={{ fontSize: 13, color: "var(--mq-muted)" }}>
                      8 talents qualifiés · Finale en direct à 21h · Vote 100 % gratuit
                    </div>
                  </section>

                  <div className="mq-underline-tabs">
                    <button
                      type="button"
                      className={`mq-underline-tab ${tournamentTab === "bracket" ? "is-active" : ""}`}
                      onClick={() => setTournamentTab("bracket")}
                    >
                      Arbre du tournoi
                    </button>
                    <button
                      type="button"
                      className={`mq-underline-tab ${tournamentTab === "tribus" ? "is-active" : ""}`}
                      onClick={() => setTournamentTab("tribus")}
                    >
                      Classement des Tribus
                    </button>
                  </div>

                  {tournamentTab === "bracket" ? (
                    <div className="mq-bracket-round">
                      {TOURNAMENT_BRACKET.map((match) => (
                        <button
                          key={match.id}
                          type="button"
                          className="mq-match-card"
                          onClick={() =>
                            setActiveScreen(match.isLive ? "live" : "duels")
                          }
                        >
                          <div className="mq-match-meta">
                            <span style={{ fontWeight: 700, color: "var(--mq-text)" }}>
                              {match.stage}
                            </span>
                            <span style={{ color: match.isLive ? "var(--mq-error)" : "var(--mq-gold)" }}>
                              {match.status === "REVEALED"
                                ? "Terminé"
                                : match.isLive
                                  ? "Direct ce soir"
                                  : "Ouvert au vote"}
                            </span>
                          </div>
                          <div className={`mq-match-row ${match.winner === "A" ? "is-winner" : ""}`}>
                            <span>{match.creatorA}</span>
                            <span>{match.winner === "A" ? "Qualifié" : "Camp A"}</span>
                          </div>
                          <div className={`mq-match-row ${match.winner === "B" ? "is-winner" : ""}`}>
                            <span>{match.creatorB}</span>
                            <span>{match.winner === "B" ? "Qualifié" : "Camp B"}</span>
                          </div>
                        </button>
                      ))}
                    </div>
                  ) : (
                    <div className="mq-bracket-round">
                      {TRIBE_LEADERBOARD.map((tribe) => (
                        <div key={tribe.rank} className="mq-match-card">
                          <div className="mq-match-row">
                            <span>
                              #{tribe.rank} · {tribe.name}
                            </span>
                            <span className="tabular" style={{ color: "var(--mq-gold)" }}>
                              {tribe.supporters}
                            </span>
                          </div>
                          <div className="mq-match-meta">
                            <span>{tribe.city}</span>
                            <span>{tribe.badge}</span>
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              )}

              {/* 6. GRAND DIRECT */}
              {activeScreen === "live" && (
                <div className="mq-screen-pad">
                  <div className="mq-live-stage">
                    <div className="mq-hero-bg">
                      <SafeMedia
                        src={
                          liveCampPicked === "B"
                            ? "/maquette/singer-blue.jpg"
                            : "/maquette/dancer-orange.jpg"
                        }
                        alt="Artiste sur la scène du Grand Direct"
                      />
                    </div>
                    <div className="mq-hero-scrim" />

                    <div className="mq-live-top">
                      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                        <div className="mq-live-kicker">
                          <span className="mq-pulse-dot" aria-hidden="true" />
                          <span>DIRECT · Manche 2</span>
                        </div>
                        <span className="tabular" style={{ fontSize: 13, fontWeight: 700, color: "#fff" }}>
                          {formatNumber(liveVotersCount)} votants
                        </span>
                      </div>

                      {/* D-010: Tension bar only, votes sealed */}
                      <div className="mq-sealed-meter" aria-label="Jauge d'ambiance des camps">
                        <div style={{ width: `${liveEnergyA}%`, background: "var(--mq-camp-a)", transition: "width 250ms ease" }} />
                        <div style={{ flex: 1, background: "var(--mq-camp-b)" }} />
                      </div>
                      <div style={{ fontSize: 12, color: "rgba(255,255,255,0.85)", textAlign: "center", fontWeight: 600 }}>
                        Vote scellé jusqu&apos;au Moment de Vérité · Les cadeaux soutiennent l&apos;ambiance
                      </div>
                    </div>

                    <div className="mq-live-bottom">
                      {liveGiftToast && (
                        <div className="mq-gift-toast">
                          <img
                            src={liveGiftToast.img}
                            alt=""
                            style={{ width: 24, height: 24, objectFit: "contain" }}
                          />
                          <span>{liveGiftToast.text}</span>
                        </div>
                      )}

                      {/* Two equal side selector pills */}
                      <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 8 }}>
                        <button
                          type="button"
                          className="mq-btn-secondary-lg"
                          style={{
                            borderColor: liveCampPicked === "A" ? "var(--mq-camp-a)" : undefined,
                            background: liveCampPicked === "A" ? "rgba(242,95,20,0.28)" : undefined,
                          }}
                          onClick={() => {
                            if (!liveVoteLocked) setLiveCampPicked("A");
                          }}
                        >
                          Zenith (A)
                        </button>
                        <button
                          type="button"
                          className="mq-btn-secondary-lg"
                          style={{
                            borderColor: liveCampPicked === "B" ? "var(--mq-camp-b)" : undefined,
                            background: liveCampPicked === "B" ? "rgba(36,137,232,0.28)" : undefined,
                          }}
                          onClick={() => {
                            if (!liveVoteLocked) setLiveCampPicked("B");
                          }}
                        >
                          Nova (B)
                        </button>
                      </div>

                      <button
                        type="button"
                        className={`mq-vote-cta ${
                          liveVoteLocked
                            ? "is-locked"
                            : liveCampPicked === "A"
                              ? "is-camp-a"
                              : liveCampPicked === "B"
                                ? "is-camp-b"
                                : ""
                        }`}
                        disabled={!liveCampPicked || liveVoteLocked}
                        onClick={() => {
                          setLiveVoteLocked(true);
                          setLiveVotersCount((c) => c + 1);
                          notify("Vote gratuit scellé dans l'urne du direct");
                        }}
                      >
                        {liveVoteLocked
                          ? "Vote scellé pour la révélation"
                          : liveCampPicked === "A"
                            ? "Voter pour Zenith (Gratuit)"
                            : liveCampPicked === "B"
                              ? "Voter pour Nova (Gratuit)"
                              : "Choisis ton favori en direct"}
                      </button>

                      {/* Gifts rail */}
                      <div className="mq-gifts-rail" aria-label="Offrir un soutien">
                        {LIVE_GIFTS.map((gift) => (
                          <button
                            key={gift.id}
                            type="button"
                            className="mq-gift-btn"
                            onClick={() => handleSendGift(gift)}
                          >
                            <img src={gift.image} alt={gift.name} className="mq-gift-img" />
                            <span className="mq-gift-name">{gift.name}</span>
                            <span className="mq-gift-price">
                              {gift.priceFcfa === 0 ? "Gratuit" : formatFcfa(gift.priceFcfa)}
                            </span>
                          </button>
                        ))}
                      </div>
                    </div>
                  </div>
                </div>
              )}

              {/* 7. CÉRÉMONIE DU VERDICT */}
              {activeScreen === "verdict" && (
                <div className="mq-screen-pad">
                  <section className="mq-verdict-stage">
                    <div
                      className="mq-trophy-frame"
                      style={{
                        borderColor:
                          ceremonyPhase === "suspense"
                            ? ceremonyFlashSide === "A"
                              ? "var(--mq-camp-a)"
                              : "var(--mq-camp-b)"
                            : "var(--mq-gold)",
                      }}
                    >
                      <SafeMedia src="/maquette/trophy-gold.jpg" alt="Trophée officiel Arène" />
                    </div>

                    {ceremonyPhase === "ready" && (
                      <>
                        <div style={{ fontSize: 12, fontWeight: 700, color: "var(--mq-gold)" }}>
                          21h00 · Cérémonie synchronisée
                        </div>
                        <h2 style={{ margin: 0, fontSize: 24, fontWeight: 800 }}>
                          Moment de Vérité
                        </h2>
                        <p style={{ margin: 0, fontSize: 14, color: "var(--mq-muted)", lineHeight: 1.5 }}>
                          Tout le Bénin découvre le résultat au même instant. Lance l&apos;animation
                          officielle du verdict.
                        </p>
                        <button
                          type="button"
                          className="mq-btn-primary-lg"
                          style={{ width: "100%" }}
                          onClick={() => setCeremonyPhase("suspense")}
                        >
                          Lancer le Verdict de 21h
                        </button>
                      </>
                    )}

                    {ceremonyPhase === "suspense" && (
                      <>
                        <h2 style={{ margin: 0, fontSize: 24, fontWeight: 800, color: "var(--mq-gold)" }}>
                          Ouverture des urnes...
                        </h2>
                        <p style={{ margin: 0, fontSize: 14, color: "var(--mq-text)" }}>
                          {ceremonyFlashSide === "A" ? "Zenith (Cotonou)" : "Nova (Cadjèhoun)"}
                        </p>
                      </>
                    )}

                    {ceremonyPhase === "revealed" && (
                      <>
                        <div style={{ fontSize: 12, fontWeight: 700, color: "var(--mq-gold)" }}>
                          Vainqueur officiel · 14 820 voix
                        </div>
                        <h2 style={{ margin: 0, fontSize: 28, fontWeight: 800, color: "var(--mq-gold)" }}>
                          Zenith remporte l&apos;Arène
                        </h2>
                        <div className="mq-trend-box" style={{ width: "100%" }}>
                          <div className="mq-trend-labels">
                            <span style={{ color: "var(--mq-camp-a)" }}>Zenith · 54 %</span>
                            <span style={{ color: "var(--mq-camp-b)" }}>46 % · Nova</span>
                          </div>
                          <div className="mq-trend-track">
                            <div className="mq-trend-a" style={{ width: "54%" }} />
                            <div className="mq-trend-b" style={{ width: "46%" }} />
                          </div>
                        </div>
                        <p style={{ margin: 0, fontSize: 13, color: "var(--mq-muted)" }}>
                          Bravo à Nova qui sort la tête haute avec 6 817 soutiens en direct.
                        </p>
                        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 10, width: "100%" }}>
                          <button
                            type="button"
                            className="mq-btn-primary-lg"
                            onClick={() => notify("Carte victoire prête pour WhatsApp")}
                          >
                            Partager
                          </button>
                          <button
                            type="button"
                            className="mq-btn-secondary-lg"
                            onClick={() => setCeremonyPhase("ready")}
                          >
                            Rejouer
                          </button>
                        </div>
                      </>
                    )}
                  </section>
                </div>
              )}

              {/* 8. BOUTIQUE & MOBILE MONEY */}
              {activeScreen === "wallet" && (
                <div className="mq-screen-pad">
                  <section className="mq-balance-card">
                    <span style={{ fontSize: 12, fontWeight: 700, color: "var(--mq-muted)" }}>
                      Solde Arène (1 crédit = 1 FCFA)
                    </span>
                    <div className="mq-balance-figure">{formatFcfa(walletFcfa)}</div>
                    <span style={{ fontSize: 12, color: "var(--mq-muted)" }}>
                      Le vote reste toujours gratuit · Soutiens uniquement tes créateurs
                    </span>
                  </section>

                  <div className="mq-underline-tabs">
                    <button
                      type="button"
                      className={`mq-underline-tab ${walletTab === "recharge" ? "is-active" : ""}`}
                      onClick={() => setWalletTab("recharge")}
                    >
                      Recharger
                    </button>
                    <button
                      type="button"
                      className={`mq-underline-tab ${walletTab === "cadeaux" ? "is-active" : ""}`}
                      onClick={() => setWalletTab("cadeaux")}
                    >
                      Boutique cadeaux
                    </button>
                    <button
                      type="button"
                      className={`mq-underline-tab ${walletTab === "recus" ? "is-active" : ""}`}
                      onClick={() => setWalletTab("recus")}
                    >
                      Reçus
                    </button>
                  </div>

                  {walletTab === "recharge" && (
                    <div style={{ display: "flex", flexDirection: "column", gap: 14 }}>
                      <div className="mq-provider-row">
                        {(["MTN MoMo", "Moov Money", "Celtiis"] as MobileProvider[]).map((p) => (
                          <button
                            key={p}
                            type="button"
                            className={`mq-provider-btn ${provider === p ? "is-active" : ""}`}
                            onClick={() => setProvider(p)}
                          >
                            {p}
                          </button>
                        ))}
                      </div>

                      <div className="mq-amount-grid">
                        {[500, 1000, 2500, 5000].map((amt) => (
                          <button
                            key={amt}
                            type="button"
                            className={`mq-amount-btn ${topupAmount === amt ? "is-active" : ""}`}
                            onClick={() => setTopupAmount(amt)}
                          >
                            {formatFcfa(amt)}
                          </button>
                        ))}
                      </div>

                      <input
                        className="mq-input tabular"
                        value={phoneInput}
                        onChange={(e) => setPhoneInput(e.target.value)}
                        aria-label="Numéro Mobile Money Bénin"
                      />

                      <button type="button" className="mq-btn-primary-lg" onClick={handleTopup}>
                        Recharger {formatFcfa(topupAmount)} via {provider}
                      </button>
                    </div>
                  )}

                  {walletTab === "cadeaux" && (
                    <div className="mq-bracket-round">
                      {LIVE_GIFTS.map((gift) => (
                        <div
                          key={gift.id}
                          className="mq-match-card"
                          style={{ flexDirection: "row", alignItems: "center", justifyContent: "space-between" }}
                        >
                          <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
                            <img src={gift.image} alt={gift.name} className="mq-gift-img" />
                            <div>
                              <div style={{ fontWeight: 700, fontSize: 14 }}>{gift.name}</div>
                              <div style={{ fontSize: 12, color: "var(--mq-muted)" }}>
                                Énergie +{gift.energyGain} % en direct
                              </div>
                            </div>
                          </div>
                          <span className="tabular" style={{ fontWeight: 800, color: "var(--mq-gold)" }}>
                            {gift.priceFcfa === 0 ? "Gratuit" : formatFcfa(gift.priceFcfa)}
                          </span>
                        </div>
                      ))}
                    </div>
                  )}

                  {walletTab === "recus" && (
                    <div className="mq-bracket-round">
                      {receipts.map((rec) => (
                        <div key={rec.id} className="mq-match-card">
                          <div className="mq-match-row">
                            <span>{rec.label}</span>
                            <span className="tabular" style={{ color: "var(--mq-gold)" }}>
                              {rec.amount}
                            </span>
                          </div>
                          <div className="mq-match-meta">
                            <span>{rec.id}</span>
                            <span>{rec.at}</span>
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              )}

              {/* 9. PROFIL */}
              {activeScreen === "profile" && (
                <div className="mq-screen-pad">
                  <section className="mq-balance-card" style={{ gap: 12 }}>
                    <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
                      <div
                        className="mq-media-box"
                        style={{
                          width: 68,
                          height: 68,
                          borderRadius: 999,
                          border: "2px solid var(--mq-gold)",
                          flexShrink: 0,
                        }}
                      >
                        <SafeMedia src="/maquette/chef-stage.jpg" alt="Profil Afiavi" />
                      </div>
                      <div>
                        <h2 style={{ margin: 0, fontSize: 20, fontWeight: 800 }}>Afiavi K.</h2>
                        <div style={{ fontSize: 13, color: "var(--mq-muted)" }}>
                          @afiavi_229 · Cotonou
                        </div>
                        <div style={{ fontSize: 12, fontWeight: 700, color: "var(--mq-gold)", marginTop: 2 }}>
                          Voix Décisive · Niveau 4
                        </div>
                      </div>
                    </div>

                    <div
                      style={{
                        display: "grid",
                        gridTemplateColumns: "repeat(3, 1fr)",
                        gap: 8,
                        paddingTop: 8,
                        borderTop: "1px solid var(--mq-line)",
                        textAlign: "center",
                      }}
                    >
                      <div>
                        <div className="tabular" style={{ fontWeight: 800, fontSize: 18 }}>
                          38
                        </div>
                        <div style={{ fontSize: 11, color: "var(--mq-muted)" }}>Votes</div>
                      </div>
                      <div>
                        <div className="tabular" style={{ fontWeight: 800, fontSize: 18, color: "var(--mq-gold)" }}>
                          11
                        </div>
                        <div style={{ fontSize: 11, color: "var(--mq-muted)" }}>Verdicts</div>
                      </div>
                      <div>
                        <div className="tabular" style={{ fontWeight: 800, fontSize: 18 }}>
                          3
                        </div>
                        <div style={{ fontSize: 11, color: "var(--mq-muted)" }}>Trophées</div>
                      </div>
                    </div>
                  </section>

                  <section className="mq-match-card">
                    <div className="mq-match-row">
                      <span>Vitrine d&apos;honneur</span>
                      <span style={{ color: "var(--mq-gold)", fontSize: 12 }}>Gagnée par le mérite</span>
                    </div>
                    <div style={{ display: "flex", alignItems: "center", gap: 12, paddingTop: 4 }}>
                      <img
                        src="/maquette/gifts/trophee-or.webp"
                        alt="Trophée d'or"
                        style={{ width: 42, height: 42, objectFit: "contain" }}
                      />
                      <div>
                        <div style={{ fontWeight: 700, fontSize: 14 }}>Première Flamme de Cotonou</div>
                        <div style={{ fontSize: 12, color: "var(--mq-muted)" }}>
                          Présente lors de 5 cérémonies à 21h
                        </div>
                      </div>
                    </div>
                  </section>

                  <button
                    type="button"
                    className="mq-btn-primary-lg"
                    onClick={() => setActiveScreen("wallet")}
                  >
                    Ouvrir mon portefeuille ({formatFcfa(walletFcfa)})
                  </button>
                  <button
                    type="button"
                    className="mq-btn-secondary-lg"
                    onClick={() => setActiveScreen("launch")}
                  >
                    Revoir l&apos;écran de lancement
                  </button>
                </div>
              )}
            </div>

            {showChrome && (
              <nav className="mq-bottom-nav" aria-label="Navigation mobile">
                <button
                  type="button"
                  className={`mq-nav-item ${activeScreen === "home" ? "is-active" : ""}`}
                  onClick={() => setActiveScreen("home")}
                >
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                    <path d="M3 10.5L12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1v-9.5z" />
                  </svg>
                  <span>Accueil</span>
                </button>
                <button
                  type="button"
                  className={`mq-nav-item ${activeScreen === "tournaments" ? "is-active" : ""}`}
                  onClick={() => setActiveScreen("tournaments")}
                >
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                    <path d="M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0V4zM7 6H4v2a3 3 0 0 0 3 3M17 6h3v2a3 3 0 0 1-3 3" />
                  </svg>
                  <span>Tournois</span>
                </button>
                <button
                  type="button"
                  className="mq-nav-center-btn"
                  aria-label="Actions Arène"
                  onClick={() => setShowCenterSheet(true)}
                >
                  +
                </button>
                <button
                  type="button"
                  className={`mq-nav-item ${activeScreen === "duels" || activeScreen === "live" ? "is-active" : ""}`}
                  onClick={() => setActiveScreen("duels")}
                >
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                    <polygon points="5 3 19 12 5 21 5 3" />
                  </svg>
                  <span>Duels</span>
                </button>
                <button
                  type="button"
                  className={`mq-nav-item ${activeScreen === "profile" || activeScreen === "wallet" ? "is-active" : ""}`}
                  onClick={() => setActiveScreen("profile")}
                >
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                    <circle cx="12" cy="8" r="4" />
                    <path d="M4 20c1.8-3.5 5-5 8-5s6.2 1.5 8 5" />
                  </svg>
                  <span>Profil</span>
                </button>
              </nav>
            )}

            {/* V1-ready quick action sheet triggered by center + CTA */}
            {showCenterSheet && (
              <div
                className="mq-sheet-backdrop"
                onClick={() => setShowCenterSheet(false)}
              >
                <div
                  className="mq-sheet-card"
                  onClick={(e) => e.stopPropagation()}
                >
                  <div className="mq-section-head">
                    <h3 className="mq-section-title">Entrer dans l&apos;action</h3>
                    <button
                      type="button"
                      className="mq-section-action"
                      onClick={() => setShowCenterSheet(false)}
                    >
                      Fermer
                    </button>
                  </div>
                  <button
                    type="button"
                    className="mq-sheet-option"
                    onClick={() => {
                      setShowCenterSheet(false);
                      setActiveScreen("live");
                    }}
                  >
                    <strong style={{ fontSize: 14 }}>Rejoindre le Grand Direct</strong>
                    <span style={{ fontSize: 12, color: "var(--mq-muted)" }}>
                      48 213 spectateurs connectés en ce moment
                    </span>
                  </button>
                  <button
                    type="button"
                    className="mq-sheet-option"
                    onClick={() => {
                      setShowCenterSheet(false);
                      setActiveScreen("tournaments");
                    }}
                  >
                    <strong style={{ fontSize: 14 }}>S&apos;inscrire à un tournoi</strong>
                    <span style={{ fontSize: 12, color: "var(--mq-muted)" }}>
                      Prochaine sélection · Cashprize 130 000 FCFA
                    </span>
                  </button>
                  <div
                    className="mq-sheet-option"
                    style={{ opacity: 0.72, borderStyle: "dashed" }}
                  >
                    <strong style={{ fontSize: 14, color: "var(--mq-gold)" }}>
                      Publier un défi vidéo · Bientôt en V1
                    </strong>
                    <span style={{ fontSize: 12, color: "var(--mq-muted)" }}>
                      Emplacement réservé pour la V1 sans modifier la barre du bas
                    </span>
                  </div>
                </div>
              </div>
            )}
          </div>
        </main>
      </div>
    </div>
  );
}
