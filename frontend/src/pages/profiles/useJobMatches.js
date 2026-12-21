import { useEffect, useState } from "react";
import { getAllJobs } from "../../services/jobsApi";
import { profileRequest, sessionRequest } from "../../services/profileApi";
import { cvContent, rankJobs } from "./jobMatching";

async function readCv() {
  const { fields, filename } = await profileRequest("/workspace/cv");
  if (!filename) return { text: cvContent(fields) };
  try {
    const response = await sessionRequest("/workspace/cv/text");
    const pdf = response.ok && await response.text();
    if (pdf && pdf.trim()) return { text: cvContent(fields, pdf) };
  } catch {
    // A scanned, protected or unavailable file should not hide the other matches.
  }
  return { text: cvContent(fields), warning: "Your PDF could not be read. Its contents are excluded." };
}

export default function useJobMatches(skills) {
  const [data, setData] = useState({});
  useEffect(() => {
    let active = true;
    async function load() {
      if (!active) return;
      const [offers, jobs, cv] = await Promise.allSettled([
        profileRequest("/offers"), getAllJobs(), readCv(),
      ]);
      if (!active) return;
      if (!offers.value && !jobs.value) {
        setData({ error: "Could not load job offers. Please try again." });
        return;
      }
      const warnings = [
        (!offers.value || !jobs.value) && "Some job offers could not be loaded.",
        cv.value ? cv.value.warning : "Your saved CV could not be loaded.",
      ];
      setData({ offers: offers.value || [], jobs: jobs.value || [], cv: cv.value?.text || "",
        today: new Date().toLocaleDateString("sv-SE"),
        warning: warnings.filter(Boolean).join(" ") });
    }
    queueMicrotask(load);
    return () => { active = false; };
  }, []);
  if (!data.offers) return { error: data.error };
  const listings = rankJobs(data.offers, data.jobs, skills, data.cv, data.today);
  const source = [skills.length && "profile", data.cv && "CV"].filter(Boolean).join(" and ");
  return {
    listings, warning: data.warning,
    explanation: source ? "Based on required skills found in your " + source + "."
      : "Add skills to your profile or CV to see your matches.",
  };
}
