const aliases = [
  ["javascript", "js"], ["typescript", "ts"], ["postgresql", "postgres"],
  ["react", "react.js", "reactjs"], ["node.js", "nodejs"], ["vue.js", "vuejs", "vue"],
  ["next.js", "nextjs"], ["spring boot", "springboot"], ["c#", "c sharp", "csharp"],
  [".net", "dotnet"], ["power bi", "powerbi"], ["go", "golang"],
];

const normalize = value => value.normalize("NFKC").trim().toLowerCase().replace(/\s+/g, " ");
const namesFor = name => aliases.find(group => group.includes(name)) || [name];
const literal = value => value.replace(/[.*+?^$()|[\]\\]/g, "\\$&");

export function cvContent(fields = {}, pdf = "") {
  return [fields.skills, fields.summary, fields.experience, fields.education,
    ...(fields.entries || []).flatMap(entry => [entry.title, entry.description]), pdf]
    .filter(Boolean).join("\n").trim();
}

export function rankJobs(offers, jobs, skills, cv, today) {
  const profile = new Set(skills.map(normalize));
  const text = normalize(cv);
  const found = new Map();
  function hasSkill(name) {
    if (!found.has(name)) {
      // Match a complete term. JavaScript, C++ and MySQL must not imply Java, C or SQL.
      found.set(name, namesFor(name).some(term => profile.has(term) ||
        new RegExp("(?<![\\p{L}\\p{N}_+#])" + literal(term) + "(?![\\p{L}\\p{N}_+#])", "u").test(text)));
    }
    return found.get(name);
  }

  function score(job, source) {
    const requirements = Array.isArray(job.requiredSkills)
      ? job.requiredSkills : (job.requiredSkills || "").split(",");
    const matched = [], missing = [], seen = new Set();
    for (const skill of requirements) {
      const name = namesFor(normalize(skill))[0];
      if (!name || seen.has(name)) continue;
      seen.add(name);
      (hasSkill(name) ? matched : missing).push(skill.trim());
    }
    const percent = seen.size && (profile.size || text)
      ? Math.min(missing.length ? 99 : 100, Math.round(100 * matched.length / seen.size)) : null;
    return { ...job, key: source + "-" + job.id, source, matched, missing, percent };
  }

  return [
    ...offers.filter(o => o.status === "PUBLISHED" && (!o.deadline || o.deadline >= today))
      .map(o => score(o, "offer")),
    ...jobs.map(job => score(job, "job")),
  ].sort((a, b) => (b.percent ?? -1) - (a.percent ?? -1) || b.matched.length - a.matched.length);
}
