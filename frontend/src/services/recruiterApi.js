import { sessionRequest } from "./profileApi";
// Messages affichés selon le code d'erreur renvoyé par le serveur
const messages = {
  400: "Please check the fields (company name is required, website must start with http:// or https://).",
  403: "Your account cannot access this page.",
  404: "Recruiter profile not found.",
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
}/* ---- DEV-15 / DEV-26 : le recruteur gère son profil ---- */
export const getRecruiterProfile = () => call("/recruiter/profile");
export const updateRecruiterProfile = (profil) => call("/recruiter/profile", "PUT", profil);