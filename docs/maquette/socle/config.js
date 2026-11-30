// Thème Tailwind commun à tous les écrans de la maquette : palette « néon de Cotonou » (D-027).
// Chargé juste après le script Tailwind. Ne se modifie qu'avec Claude.
tailwind.config = {
  theme: {
    extend: {
      colors: {
        nuit: "#020C18",
        abysse: "#01070F",
        surface: "#071A2C",
        relief: "#0D2540",
        ligne: "#173352",
        // Texte principal, presque blanc (le nom « ivoire » est gardé pour ne pas casser les écrans).
        ivoire: "#F5F7FA",
        gris: "#93A4B8",
        // La couleur d'Arène : boutons d'action, onglet actif, bouton +. Même teinte que le camp A.
        action: "#F25F14",
        camp: { a: "#F25F14", b: "#2489E8" },
        or: "#FFC23D",
        succes: "#3FBF8F",
        erreur: "#FF5A4E",
      },
      fontFamily: {
        titre: ['"Barlow Condensed"', '"Arial Narrow"', "sans-serif"],
        texte: ['"Atkinson Hyperlegible"', "system-ui", "sans-serif"],
        chiffre: ['"IBM Plex Mono"', "ui-monospace", "monospace"],
      },
      borderRadius: { carte: "18px" },
      boxShadow: {
        or: "0 0 28px rgba(255, 194, 61, .35)",
        "camp-a": "0 0 28px rgba(242, 95, 20, .45)",
        "camp-b": "0 0 28px rgba(36, 137, 232, .45)",
        action: "0 6px 24px rgba(242, 95, 20, .35)",
      },
    },
  },
};
