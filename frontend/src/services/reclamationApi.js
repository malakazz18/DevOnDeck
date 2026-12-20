import { sessionRequest } from "./profileApi";

// Messages affichés selon le code d'erreur renvoyé par le serveur
const messages = {
  400: "Invalid status.",
  403: "This page is reserved for administrators.",
  404: "Complaint not found.",
};

// Appel API avec session + CSRF (déjà gérés par sessionRequest)
async function call(path, method = "GET", body) {
  const response = await sessionRequest(path, method, body);
  if (response.status === 401) {
    window.location.replace("/signin");
    throw new Error("Veuillez vous reconnecter.");
  }
  if (!response.ok) {
    const error = new Error(messages[response.status] || "La requête a échoué. Réessayez.");
    error.status = response.status;
    throw error;
  }
  const text = await response.text();
  return text ? JSON.parse(text) : null;
}

/* ---- Utilisateur : envoyer une réclamation ---- */
export const createReclamation = (subject, message) =>
  call("/reclamations", "POST", { subject, message });

/* ---- Administrateur : gérer les réclamations ---- */
export const getReclamations = () => call("/admin/reclamations");
export const updateReclamationStatus = (id, status) =>
  call(`/admin/reclamations/${id}/status`, "PUT", { status });
export const updateReclamationReply = (id, reply) =>
  call(`/admin/reclamations/${id}/reply`, "PUT", { reply });