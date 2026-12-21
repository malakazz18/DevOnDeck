import { useEffect } from "react";

// Bloque le défilement derrière la fenêtre et la ferme avec Échap
export default function useVerrouillageDefilement(onFermer) {
  useEffect(() => {
    const ancien = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    const touche = (e) => e.key === "Escape" && onFermer();
    window.addEventListener("keydown", touche);
    return () => {
      document.body.style.overflow = ancien;
      window.removeEventListener("keydown", touche);
    };
  }, [onFermer]);
}