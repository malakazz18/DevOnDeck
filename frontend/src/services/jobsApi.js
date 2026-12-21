import { sessionRequest } from "./profileApi";

// Messages affichés selon le code d'erreur renvoyé par le serveur
const messages = {
  400: "Please check the fields. To apply, your CV must be saved in “My CV”.",
  403: "You are not allowed to perform this action.",
  404: "This offer is no longer available.",
  409: "You have already applied to this offer.",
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
  return response.status === 204 ? null : response.json();
}

/* ---- DEV-6 / DEV-24 : le développeur postule ---- */
export const getAllJobs = () => call("/jobs");
export const getMyApplications = () => call("/applications/mine");
export const applyToJob = (jobId, coverLetter) =>
  call("/applications", "POST", { jobId, coverLetter });
export const applyToOffer = (offerId, coverLetter) =>
  call("/applications", "POST", { offerId, coverLetter });
