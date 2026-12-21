
import { apiRoot } from "../services/profileApi.js";

const API_URL = apiRoot + "/jobs";

export async function getJobs() {
  const response = await fetch(API_URL);

  if (!response.ok) {
    throw new Error("Impossible de récupérer les offres.");
  }

  const jobs = await response.json();

  return jobs.map((job) => ({
    id: job.id,
    title: job.title,
    company: job.companyName || "Entreprise non renseignée",
    location: job.location || "Non renseignée",
    type: job.contractType || "Non renseigné",
    level: "Non renseigné",
    workMode: job.workMode || "Non renseigné",
    skills: job.requiredSkills
      ? job.requiredSkills.split(",").map((skill) => skill.trim())
      : [],
    description: job.description || "",
    missions: [],
    requirements: []
  }));
}

