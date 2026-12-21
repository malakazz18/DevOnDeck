import { useState } from "react";
import { apiRoot, sessionRequest } from "../../services/profileApi";
import { extractSuggestions } from "./cvSuggestions";
import { cvLimitBytes, cvLimitMb } from "./cvRules";

const sections = [
  { category: "work", label: "Work experience", item: "position", title: "Job title", org: "Employer" },
  { category: "study", label: "Education", item: "qualification", title: "Degree or qualification", org: "School or university" },
  { category: "project", label: "Projects", item: "project", title: "Project name", org: "Team or organization" },
  { category: "certificate", label: "Certifications", item: "certification", title: "Credential name", org: "Issuing organization" },
];

export default function DeveloperCv({ saved, onReview }) {
  const [draft, setDraft] = useState(() => ({
    ...saved.fields, entries: (saved.fields.entries || []).map(entry => ({ ...entry, key: crypto.randomUUID() }))
  }));
  const [filename, setFilename] = useState(saved.filename);
  const [file, setFile] = useState(null);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [suggestions, setSuggestions] = useState(null);

  async function analyse() {
    setBusy(true);
    setSuggestions(null);
    setMessage("Reading your CV…");
    try {
      const response = await sessionRequest("/workspace/cv/text");
      if (response.status === 401) { window.location.replace("/signin"); return; }
      if (!response.ok) {
        setMessage("Text extraction failed. Try an unlocked PDF with selectable text.");
        return;
      }
      const text = await response.text();
      const fields = extractSuggestions(text);
      if (Object.keys(fields).length) {
        setSuggestions(fields);
        setMessage("Profile details found. Review them before saving.");
      } else {
        setMessage(text.trim() ? "No profile details were recognized. You can enter them in My profile." : "No readable text found. Upload a searchable PDF to extract profile details.");
      }
    } catch (error) { setMessage(error.message); }
    finally { setBusy(false); }
  }

  function addEntry(category) {
    const entry = { key: crypto.randomUUID(), category, title: "", organization: "", location: "", startMonth: "", endMonth: "", description: "" };
    setDraft(previous => ({ ...previous, entries: [...previous.entries, entry] }));
  }
  function updateEntry(key, field, value) {
    setDraft(previous => ({ ...previous, entries: previous.entries.map(entry => entry.key === key ? { ...entry, [field]: value } : entry) }));
  }
  function textField(field, label, rows = 3) {
    return <label>{label}<textarea rows={rows} maxLength={10000} value={draft[field] || ""}
      onChange={event => setDraft({ ...draft, [field]: event.target.value })}/></label>;
  }
  async function submit(event, upload) {
    event.preventDefault();
    const form = event.currentTarget;
    if (upload && (!file || file.size > cvLimitBytes)) {
      setMessage(`Choose a PDF up to ${cvLimitMb} MB.`); return;
    }
    setBusy(true); setMessage("");
    try {
      const body = upload ? new FormData() : { ...draft, entries: draft.entries.map(entry => ({
        category: entry.category, title: entry.title, organization: entry.organization, location: entry.location,
        startMonth: entry.startMonth, endMonth: entry.endMonth, description: entry.description
      })) };
      if (upload) body.append("file", file);
      const response = await sessionRequest(upload ? "/workspace/cv/file" : "/workspace/cv", "PUT", body);
      if (response.status === 401) { window.location.replace("/signin"); return; }
      if (!response.ok) {
        setMessage(upload
          ? `Could not import the file. Choose a valid PDF up to ${cvLimitMb} MB.`
          : "Could not save your CV. Try again.");
        return;
      }
      const result = await response.json();
      if (upload) {
        setFilename(result.filename); setFile(null); form.reset();
        await analyse();
      } else setMessage("CV saved.");
    } catch (error) { setMessage(error.message); }
    finally { setBusy(false); }
  }

  return <section className="cv-panel"><h1>My CV</h1>
    <form className="profile-form" onSubmit={event => submit(event, false)}>
      <section><h2>Professional summary</h2>{textField("summary", "Introduce yourself", 4)}</section>
      {sections.map(section => <section key={section.category} className="cv-section">
        <h2>{section.label}</h2>
        {section.category === "work" && saved.fields.experience && textField("experience", "Previous experience notes")}
        {section.category === "study" && saved.fields.education && textField("education", "Previous education notes")}
        {draft.entries.filter(entry => entry.category === section.category).map((entry, index) =>
          <fieldset className="cv-entry" key={entry.key}><legend>{entry.title || section.label + " " + (index + 1)}</legend>
            <div className="cv-fields">
              {[["title", section.title], ["organization", section.org], ["location", "Location"]].map(([field, label]) =>
                <label key={field}>{label}<input required={field === "title"} maxLength={field === "location" ? 120 : 180}
                  value={entry[field] || ""} onChange={e => updateEntry(entry.key, field, e.target.value)}/></label>)}
              <label>Start month<input type="month" value={entry.startMonth || ""} max={entry.endMonth || undefined} onChange={e => updateEntry(entry.key, "startMonth", e.target.value)}/></label>
              <label>End month (optional)<input type="month" min={entry.startMonth || undefined} value={entry.endMonth || ""} onChange={e => updateEntry(entry.key, "endMonth", e.target.value)}/></label>
            </div>
            <label>Details and achievements<textarea rows={3} maxLength={3000} value={entry.description || ""} onChange={e => updateEntry(entry.key, "description", e.target.value)}/></label>
            <button type="button" className="cv-action" onClick={() => setDraft({ ...draft, entries: draft.entries.filter(item => item.key !== entry.key) })}>Remove {section.item}</button>
          </fieldset>)}
        <button className="cv-action" type="button" disabled={draft.entries.length >= 100} onClick={() => addEntry(section.category)}>+ Add {section.item}</button>
      </section>)}
      <section><h2>Skills</h2>{textField("skills", "Technical and professional skills")}</section>
      <button className="btn btn-primary" disabled={busy}>Save CV</button>
    </form>
    <form className="profile-form" onSubmit={event => submit(event, true)}>
      <h2>Import a CV</h2>
      {filename && <p>Saved file · <a href={apiRoot + "/workspace/cv/file"}>{filename}</a></p>}
      <label>PDF document (up to {cvLimitMb} MB)<input required type="file" accept=".pdf,application/pdf" onChange={event => setFile(event.target.files[0])}/></label>
      <button className="btn btn-outline" disabled={busy || !file}>{filename ? "Replace PDF" : "Import PDF"}</button>
    </form>
    {message && <p role="status">{message}</p>}
    {filename && (suggestions
      ? <button className="btn btn-outline" disabled={busy} onClick={() => onReview(suggestions)}>Review profile details</button>
      : <button className="btn btn-outline" disabled={busy} onClick={analyse}>Analyse saved CV</button>)}
  </section>;
}
