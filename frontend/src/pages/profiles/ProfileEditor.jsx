import { useState } from "react";
import ExperienceFields from "./ExperienceFields";

const languages = ["Java", "JavaScript", "Python", "PHP", "TypeScript", "C", "C++", "C#", "Go", "Rust", "Ruby", "Swift", "Kotlin", "Dart", "R", "SQL", "Scala", "Bash"];
const split = text => text.split(",").map(value => value.trim()).filter(Boolean);
const empty = { biography: "", featuredLanguages: [], otherLanguages: [], frameworks: [], libraries: [],
  skills: "", education: "", experience: "", portfolio: "", photo: "", workExperience: null };

export default function ProfileEditor({ profile, onSave, onCancel, busy }) {
  const [draft, setDraft] = useState(() => {
    const result = { ...empty };
    for (const key of Object.keys(empty)) result[key] = profile?.[key] ?? empty[key];
    for (const key of ["otherLanguages", "frameworks", "libraries"]) result[key] = result[key].join(", ");
    return result;
  });
  const [error, setError] = useState("");
  const set = (key, value) => setDraft(previous => ({ ...previous, [key]: value }));
  const choices = [...new Set([...languages, ...draft.featuredLanguages, ...split(draft.otherLanguages)])];
  const [processingPhoto, setProcessingPhoto] = useState(false);
  async function choosePhoto(event) {
    const file = event.target.files[0];
    event.target.value = "";
    if (!file) return;
    if (!["image/jpeg", "image/png", "image/webp"].includes(file.type) || file.size > 5 * 1024 * 1024) {
      setError("Choose a JPG, PNG or WebP image up to 5 MB.");
      return;
    }
    setProcessingPhoto(true);
    try {
      const image = await createImageBitmap(file);
      const side = Math.min(image.width, image.height);
      const canvas = document.createElement("canvas");
      canvas.width = canvas.height = 256;
      const context = canvas.getContext("2d");
      context.fillStyle = "white";
      context.fillRect(0, 0, 256, 256);
      context.drawImage(image, (image.width-side)/2, (image.height-side)/2, side, side, 0, 0, 256, 256);
      image.close();
      set("photo", canvas.toDataURL("image/jpeg", 0.8));
      setError("");
    } catch {
      setError("This image could not be opened. Choose another photo.");
    } finally { setProcessingPhoto(false); }
  }
  function toggle(language) {
    const selected = draft.featuredLanguages.includes(language);
    set("featuredLanguages", selected ? draft.featuredLanguages.filter(item => item !== language)
      : [...draft.featuredLanguages, language]);
    if (!selected) set("otherLanguages", split(draft.otherLanguages).filter(item => item.toLowerCase() !== language.toLowerCase()).join(", "));
  }
  function submit(event) {
    event.preventDefault();
    const input = { ...draft };
    for (const key of ["otherLanguages", "frameworks", "libraries"]) input[key] = split(input[key]);
    const all = [...input.featuredLanguages, ...input.otherLanguages].map(name => name.toLowerCase());
    if (new Set(all).size !== all.length) return setError("List each language only once.");
    if ([...all, ...input.frameworks, ...input.libraries].some(name => name.length > 80)) return setError("Use at most 80 characters per skill.");
    setError("");
    onSave(input);
  }
  return <form className="profile-form" onSubmit={submit}>
    <h2>{profile ? "Edit profile" : "Create profile"}</h2>
    {draft.photo && <img className="edit-photo" src={draft.photo} alt="Profile photo preview" />}
    <label>Profile photo<input type="file" accept="image/png,image/webp,image/jpeg" disabled={processingPhoto || busy} onChange={choosePhoto}/></label>
    {draft.photo && <button type="button" disabled={processingPhoto || busy} onClick={() => set("photo", "")}>Remove photo</button>}
    <label>Biography<textarea maxLength={2000} value={draft.biography} onChange={e => set("biography", e.target.value)} /></label>
    <fieldset><legend>Featured languages ({draft.featuredLanguages.length}/5)</legend>
      <div className="choices">{choices.map(language => <label key={language}><input type="checkbox"
        checked={draft.featuredLanguages.includes(language)} disabled={draft.featuredLanguages.length >= 5 && !draft.featuredLanguages.includes(language)}
        onChange={() => toggle(language)} /> {language}</label>)}</div></fieldset>
    {[["otherLanguages", "Other languages"], ["frameworks", "Frameworks"], ["libraries", "Libraries"]].map(([key, label]) =>
      <label key={key}>{label} (comma-separated)<input value={draft[key]} onChange={e => set(key, e.target.value)} /></label>)}
    <label>Additional skills<input maxLength={255} value={draft.skills} onChange={e => set("skills", e.target.value)} /></label>
    <label>Education<input maxLength={255} value={draft.education} onChange={e => set("education", e.target.value)} /></label>
    <ExperienceFields value={draft.workExperience} onChange={value => set("workExperience", value)} />
    <label>Experience summary<textarea maxLength={255} value={draft.experience} onChange={e => set("experience", e.target.value)} /></label>
    <label>Portfolio / GitHub<input maxLength={255} value={draft.portfolio} onChange={e => set("portfolio", e.target.value)} /></label>
    {error && <p role="alert">{error}</p>}
    <div className="profile-actions"><button disabled={busy || processingPhoto}>Save profile</button><button type="button" disabled={busy} onClick={onCancel}>Cancel</button></div>
  </form>;
}
