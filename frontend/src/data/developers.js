
import { apiRoot } from "../services/profileApi.js";

const API_URL = apiRoot + "/developers";

// Récupérer les développeurs depuis la base de données
export async function getDevelopers() {
  const response = await fetch(API_URL).catch(() => {
    throw new Error("Cannot reach DevOnDeck. Check your connection and try again.");
  });

  if (!response.ok) {
    throw new Error(response.status >= 500
      ? "The directory service is unavailable. Please try again shortly."
      : "The directory request failed (HTTP " + response.status + ").");
  }

  const developers = await response.json();

  // Adapter les données reçues au format utilisé par les cartes React
  return developers.map((developer) => ({
    id: developer.id,
    photo: developer.photo,
    name: `${developer.firstName || ""} ${developer.lastName || ""}`.trim(),
    initials: `${developer.firstName?.[0] || ""}${developer.lastName?.[0] || ""}`.toUpperCase(),
    title: developer.experience || "Developer",
    location: developer.location || "",
    availability: "Available",
    bio: developer.biography || "",
    skills: [...new Set([
      ...(developer.skills ? developer.skills.split(",").map(skill => skill.trim()) : []),
      ...(developer.featuredLanguages || []),
      ...(developer.otherLanguages || []),
      ...(developer.frameworks || []),
      ...(developer.libraries || [])
    ].filter(Boolean))]
  }));
}
