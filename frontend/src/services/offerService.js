
const API_URL = "http://localhost:8080/api/offers";

// ID temporaire pour les tests locaux.
// On le remplacera par le vrai ID du recruteur connecté.
const RECRUITER_ID = 1;

const headers = {
  "Content-Type": "application/json",
  "X-Recruiter-Id": String(RECRUITER_ID),
};

// Publier une offre
export async function createOffer(data) {
  const response = await fetch(API_URL, {
    method: "POST",
    headers,
    body: JSON.stringify(data),
  });

  if (!response.ok) {
    const error = await response.text();
    throw new Error(error || "Erreur lors de la publication");
  }

  return response.json();
}

// Récupérer mes offres
export async function getMyOffers() {
  const response = await fetch(`${API_URL}/mine`, {
    headers,
  });

  if (!response.ok) {
    throw new Error("Impossible de récupérer les offres");
  }

  return response.json();
}
