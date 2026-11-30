import type { NextConfig } from "next";

const config: NextConfig = {
  output: "standalone",
  // Les contrats d'événements sont publiés en TypeScript source dans l'espace de travail.
  transpilePackages: ["@arene/contracts"],
};

export default config;
