export default function ExperienceFields({ value, onChange }) {
  function change(field, text) { onChange({ ...value, [field]: text }); }
  return <fieldset className="work-fields">
    <legend>Work experience</legend>
    <label><input type="checkbox" checked={Boolean(value)} onChange={event =>
      onChange(event.target.checked ? { company: "", role: "", duties: "" } : null)} /> I have work experience</label>
    {value && <div className="work-details">
      <label>Company name<input required maxLength={150} value={value.company} onChange={e => change("company", e.target.value)} pattern=".*\S.*" /></label>
      <label>Role<input required maxLength={150} value={value.role} onChange={e => change("role", e.target.value)} pattern=".*\S.*" /></label>
      <label>What you did (optional)<textarea maxLength={2000} value={value.duties || ""} onChange={e => change("duties", e.target.value)} /></label>
    </div>}
  </fieldset>;
}
