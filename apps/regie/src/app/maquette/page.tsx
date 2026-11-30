import type { Metadata } from "next";
import { MaquetteStudio } from "./MaquetteStudio";

export const metadata: Metadata = {
  title: "Arène · Studio Maquette Mobile",
  description:
    "Prototype interactif mobile-first de l'application Arène pour tester les couleurs, les duels vidéo, le grand direct et l'évolution V1.",
};

export default function MaquettePage() {
  return <MaquetteStudio />;
}
