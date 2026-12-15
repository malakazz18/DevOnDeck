// Complaint statuses (value = what the backend expects)
export const statuts = [
  { valeur: "EN_ATTENTE", libelle: "Pending" },
  { valeur: "EN_COURS", libelle: "In progress" },
  { valeur: "RESOLUE", libelle: "Resolved" },
];

export function libelleStatut(valeur) {
  const trouve = statuts.find((s) => s.valeur === valeur);
  return trouve ? trouve.libelle : valeur;
}