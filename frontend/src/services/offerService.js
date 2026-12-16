
import { sessionRequest } from "./profileApi";

const API_URL = "/offers";

// Publier une offre
export async function createOffer(data) {
  const response = await sessionRequest(API_URL, "POST", data);

  if (!response.ok) {
    const error = await response.text();
    throw new Error(error || "Erreur lors de la publication");
  }

  return response.json();
}

// Récupérer mes offres
export async function getMyOffers() {
  const response = await sessionRequest(`${API_URL}/mine`);

  if (!response.ok) {
    throw new Error("Impossible de récupérer les offres");
  }

  return response.json();
}
