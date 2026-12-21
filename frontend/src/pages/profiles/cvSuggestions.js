const headings = {
  biography: ["profile", "profil", "summary", "professional summary", "about me", "a propos", "resume", "objectif"],
  education: ["education", "formation", "formations", "academic background", "parcours academique"],
  experience: ["work experience", "professional experience", "experience", "experiences", "experience professionnelle", "experiences professionnelles", "employment", "internships", "stages"],
  skills: ["technical skills", "skills", "competences", "competences techniques", "technologies"],
  other: ["projects", "projets", "certifications", "languages", "langues", "interests", "centres d'interet", "contact", "references", "awards", "portfolio", "site web", "website", "email", "telephone"],
};
const normalize = text => text.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase().trim();
const unique = items => [...new Map(items.map(value => [normalize(value), value])).values()];
const technologies = {
  languages: ["JavaScript", "TypeScript", "Python", "Java", "C++", "C#", "PHP", "Kotlin", "Swift", "Dart", "Ruby", "Rust", "SQL", "Scala", "Bash"],
  frameworks: ["Spring Boot", "Angular", "Django", "Flask", "FastAPI", "Next.js", "Vue.js", "Laravel", "Flutter", "Express", ".NET"],
  libraries: ["React", "NumPy", "pandas", "scikit-learn", "PyTorch", "TensorFlow", "Redux"],
};

export function extractSuggestions(text) {
  const blocks = {};
  let section;
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (!line) continue;
    const [label, ...rest] = line.split(":");
    const heading = Object.keys(headings).find(key => headings[key].includes(normalize(label)));
    if (heading) section = heading;
    const content = heading ? rest.join(":").trim() : line;
    if (section && content) (blocks[section] ??= []).push(content);
  }
  const found = {};
  for (const key of ["biography", "education", "experience", "skills"]) {
    if (blocks[key]) found[key] = blocks[key].join(key === "skills" ? ", " : " ").slice(0, key === "biography" ? 2000 : 255);
  }
  for (const line of blocks.experience || []) {
    const position = line.match(/^(.{2,150}?)\s+(?:at|chez)\s+(.{2,150})$/i);
    if (position) {
      found.workExperience = { role: position[1].trim(), company: position[2].trim(), duties: "" };
      break;
    }
  }
  const portfolio = text.match(/(?:https?:\/\/)?(?:www\.)?(?:github\.com|gitlab\.com)\/[\w-]+/i)
    || text.match(/(?:portfolio|site web|website)\s*:\s*(https?:\/\/[^\s<>]+)/i);
  if (portfolio) {
    const url = (portfolio[1] || portfolio[0]).replace(/[.,;)]+$/, "");
    found.portfolio = (/^https?:/i.test(url) ? url : "https://" + url).slice(0, 255);
  }
  for (const [key, names] of Object.entries(technologies)) {
    const matches = names.filter(name => {
      const literal = Array.from(name, c => ".+[](){}*?^$|\\".includes(c) ? "\\" + c : c).join("");
      return new RegExp("(?:^|[^\\w])" + literal + "(?![\\w+#])", "i").test(text);
    });
    if (matches.length) found[key] = matches;
  }
  return found;
}

export function enrichProfile(profile, found) {
  const draft = { ...profile };
  if (!draft.workExperience && found.workExperience) draft.workExperience = found.workExperience;
  for (const key of ["biography", "education", "experience", "skills", "portfolio"]) {
    if (!draft[key]?.trim() && found[key]) draft[key] = found[key];
  }
  const featured = draft.featuredLanguages || [];
  const others = draft.otherLanguages || [];
  const existing = new Set([...featured, ...others].map(normalize));
  const added = (found.languages || []).filter(name => !existing.has(normalize(name)));
  const remaining = Math.max(0, 5 - featured.length);
  draft.featuredLanguages = [...featured, ...added.slice(0, remaining)];
  draft.otherLanguages = [...others, ...added.slice(remaining)];
  for (const key of ["frameworks", "libraries"]) draft[key] = unique([...(profile?.[key] || []), ...(found[key] || [])]);
  return draft;
}
