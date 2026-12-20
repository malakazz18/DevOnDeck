import { sessionRequest } from "./profileApi";

const API_URL = "/offers";

// Publier une offre
export async function createOffer(data) {
  const response = await sessionRequest(API_URL, "POST", data);

  if (!response.ok) {
    const error = await response.text();
    throw new Error(error || "Error publishing offer");
  }

  return response.json();
}

// Récupérer mes offres
export async function getMyOffers() {
  const response = await sessionRequest(`${API_URL}/mine`);

  if (!response.ok) {
    throw new Error("Unable to load your offers");
  }

  return response.json();
}

// Récupérer une offre par ID
export async function getOfferById(id) {
  const response = await sessionRequest(`${API_URL}/${id}`);

  if (!response.ok) {
    throw new Error("Unable to load this offer");
  }

  return response.json();
}

// Modifier une offre
export async function updateOffer(id, data) {
  const response = await sessionRequest(`${API_URL}/${id}`, "PUT", data);

  if (!response.ok) {
    const error = await response.text();
    throw new Error(error || "Error updating offer");
  }

  return response.json();
}

// Fermer une offre ou la republier depuis l'espace recruteur.
export async function changeOfferStatus(id, status) {
  const response = await sessionRequest(
    `${API_URL}/${id}/status?value=${encodeURIComponent(status)}`,
    "PATCH"
  );

  if (!response.ok) {
    const error = await response.text();
    throw new Error(error || "Error updating offer status");
  }

  return response.json();
}

// Supprimer une offre
export async function deleteOffer(id) {
  const response = await sessionRequest(`${API_URL}/${id}`, "DELETE");

  if (!response.ok) {
    const error = await response.text();
    throw new Error(error || "Error deleting offer");
  }
}
