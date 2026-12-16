import Logo from "../../components/Logo";
import RecruiterOverview from "./RecruiterOverview";
import CreateOffer from "../offers/CreateOffer";
import OffersList from "../offers/OffersList";
import { useEffect, useState } from "react";
import { Link, Navigate, useNavigate, useLocation, useParams } from "react-router-dom";
import { profileRequest } from "../../services/profileApi";
import Messages from "./Messages";
import DeveloperCv from "./DeveloperCv";
import ProfileEditor from "./ProfileEditor";
import "./profiles.css";
import DeveloperOverview from "./DeveloperOverview";
import DeveloperWorkspace from "./DeveloperWorkspace";
import ProfilRecruteur from "./ProfilRecruiter/ProfilRecruteur";
import Postuler from "../Offres/Postuler/Postuler";
import EnvoyerReclamation from "../Reclamations/EnvoyerReclamation/EnvoyerReclamation";
function useResource(path, allowMissing = false) {
  const [state, setState] = useState({});
  useEffect(() => {
    let active = true;
    profileRequest(path).then(data => { if (active) setState({ path, data }); })
      .catch(err => { if (active) setState(allowMissing && err.status === 404 ? { path, data: null } : { path, error: err.message }); });
    return () => { active = false; };
  }, [path, allowMissing]);
  return [state.path === path ? state : {}, data => setState({ path, data })];
}

function Feedback({ state }) {
  return state.error ? <p role="alert">{state.error}</p> : <p role="status">Loading…</p>;
}

export function Dashboard({ role, children }) {
  const [session] = useResource("/auth/me");
  const [error, setError] = useState("");
  const navigate = useNavigate();
  const { pathname } = useLocation();
  if (!session.data) return <Feedback state={session} />;
  const user = session.data;
  const developer = user.role === "DEVELOPER";
  const home = developer ? "/developer-dashboard" : "/recruiter-dashboard";
  if (role !== user.role) return <Navigate to="/" replace />;
  if (role === "ADMIN") return children;
  async function logout() {
    try { await profileRequest("/auth/logout", "POST"); navigate("/", { replace: true }); }
    catch (err) { setError(err.message); }
  }
  if (developer) return <DeveloperHome user={user} logout={logout} sessionError={error} />;
  return <div className="profile-shell">
    <aside className="profile-sidebar">
  <div><Logo /></div>

  <span>Organization workspace</span>

  <Link to="/">Home</Link>

  <Link to="/recruiter-dashboard">
    Overview
  </Link>

  <Link to="/recruiter-dashboard/jobs">
    Manage jobs
  </Link>
  <Link to="/recruiter-dashboard/offers">
  My Offers
</Link>

<Link to="/recruiter-dashboard/create">
  Create Offer
</Link>

  <Link to="/recruiter-dashboard/applications">
    Applications
  </Link>

  <Link to="/recruiter-dashboard/developers">
    Talent search
  </Link>

  <Link to="/recruiter-dashboard/messages">
    Messages
  </Link>

  <Link to="/recruiter-dashboard/profile">
    Company profile
  </Link>
</aside>
    
    <main><header className="profile-top"><span>{developer ? "My workspace" : "Talent search"}</span><button onClick={logout}>Sign out</button></header>
<div className="profile-content">
  {error && <p role="alert">{error}</p>}

  {pathname.endsWith("/messages") ? (
    <Messages user={user} />
  ) : pathname.endsWith("/profile") ? (
    <ProfilRecruteur />
  ) : pathname.endsWith("/create") ? (
    <CreateOffer />
  ) : pathname.endsWith("/offers") ? (
    <OffersList />
  ) : pathname.startsWith("/recruiter-dashboard/developers") ? (
    <DeveloperDirectory base="/recruiter-dashboard" />
  ) : (
    <RecruiterOverview user={user} />
  )}
</div>    </main></div>;
}

const groups = [["featuredLanguages", "Featured languages"], ["otherLanguages", "Other languages"], ["frameworks", "Frameworks"], ["libraries", "Libraries"]];
function allSkills(p) {
  return [...new Set([...groups.flatMap(([key]) => p[key]), ...(p.skills || "").split(",").map(s => s.trim()).filter(Boolean)])];
}
function Chips({ items }) {
  return <div className="profile-chips">{items.map(item => <span key={item}>{item}</span>)}</div>;
}
function Details({ profile: p }) {
  return <article className="profile-card profile-details">
    {p.photo && <img className="edit-photo" src={p.photo} alt="Profile photo" />}
    <h2>Professional profile</h2><p>{p.biography || "No biography added yet."}</p>
    {groups.map(([key, title]) => p[key].length > 0 && <section key={key}><h3>{title}</h3><Chips items={p[key]} /></section>)}
    {p.skills && <section><h3>Additional skills</h3><p>{p.skills}</p></section>}
    {p.education && <section><h3>Education</h3><p>{p.education}</p></section>}
    {(p.experience || p.workExperience) && <section><h3>Work experience</h3>
      {p.workExperience && <><strong>{p.workExperience.role} · {p.workExperience.company}</strong><p>{p.workExperience.duties}</p></>}
      {p.experience && <p>{p.experience}</p>}</section>}
    {p.portfolio && <section><h3>Portfolio / GitHub</h3><p>{/^https?:\/\//i.test(p.portfolio)
      ? <a href={p.portfolio} target="_blank" rel="noreferrer">{p.portfolio}</a> : p.portfolio}</p></section>}
  </article>;
}
function DeveloperHome({ user, logout, sessionError }) {
  const [state, setProfile] = useResource("/profiles/me", true);
  const navigate = useNavigate();
  const location = useLocation();
  const [section, setPage] = useState("Overview");
  const page = location.pathname.endsWith("/messages") ? "Messages" : location.pathname.startsWith("/developer-dashboard/developers") ? "Developers" : location.pathname.endsWith("/jobs") ? "Jobs" : section;
  const [activity] = useResource("/workspace");

  const [editing, setEditing] = useState(false);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [today] = useState(() => new Date().toLocaleDateString("en", { weekday: "long", month: "long", day: "numeric" }));
  const p = state.data;
  async function save(input) {
    setBusy(true); setMessage("");
    try {
      setProfile(await profileRequest("/profiles/me", p ? "PUT" : "POST", input));
      setEditing(false); setMessage("Profile saved.");
    } catch (err) { setMessage(err.message); } finally { setBusy(false); }
  }
  async function remove() {
    if (!window.confirm("Delete your developer profile? Your login will stay active.")) return;
    setBusy(true);
    try { await profileRequest("/profiles/me", "DELETE"); setProfile(null); setMessage("Profile deleted."); }
    catch (err) { setMessage(err.message); } finally { setBusy(false); }
  }
  if (p === undefined) return <Feedback state={state} />;
  function go(next) {
    navigate(next === "Messages" ? "/developer-dashboard/messages" : next === "Developers" ? "/developer-dashboard/developers" : "/developer-dashboard");
    setPage(next === "Developers" || next === "Messages" ? "Overview" : next);
    setEditing(false);
    setMessage("");
  }
  function edit() {
    go("My profile");
    setEditing(true);
  }
  const skills = p ? allSkills(p) : [];
  const completed = [p?.biography, skills.length, p?.education, p?.portfolio, p?.experience || p?.workExperience].filter(Boolean).length;
  return <DeveloperWorkspace user={user} photo={p?.photo} page={page} go={go} edit={edit} logout={logout}>
    {sessionError && <p role="alert">{sessionError}</p>}
    {message && <p role="status">{message}</p>}
    {page === "Messages" ? <Messages user={user}/> : page === "Developers" ? <DeveloperDirectory base="/developer-dashboard/developers" /> : page === "Jobs" || page === "Applications" ? <Postuler /> : page === "My CV" ? <CvPage /> : page === "My profile" ? <>      {editing ? <ProfileEditor profile={p} onSave={save} busy={busy} onCancel={() => setEditing(false)} /> : <>
        {p && <Details profile={p} />}
        <div className="profile-controls"><button onClick={edit}>{p ? "Edit profile" : "Create profile"}</button>
          {p && <button disabled={busy} onClick={remove}>Delete profile</button>}</div>
      </>}
    </> : !activity.data ? <Feedback state={activity}/> : page === "Notifications" ? <section className="card"><h2>Notifications</h2>{activity.data.entries.some(a => a.kind === "NOTIFICATION") ? activity.data.entries.filter(a => a.kind === "NOTIFICATION").map(a => <article key={a.id}><strong>{a.title}</strong><p>{a.detail}</p></article>) : <p>No notifications yet.</p>}</section>
      : <DeveloperOverview activity={activity.data} user={user} today={today} skills={skills} score={completed * 20} edit={edit} go={go} page={page} />}
  </DeveloperWorkspace>;
}
function CvPage() {
  const [state] = useResource("/workspace/cv");
  return state.data ? <DeveloperCv saved={state.data} /> : <Feedback state={state} />;
}
function DeveloperDirectory({ base }) {
  const { id } = useParams();
  const [state] = useResource(id ? "/profiles/" + id : "/profiles");
  const [query, setQuery] = useState("");
  const [skill, setSkill] = useState("");
  if (!state.data) return <Feedback state={state} />;
  if (id) return <><Link to={base}>← All developers</Link><h1>{state.data.firstName} {state.data.lastName}</h1><Details profile={state.data} /></>;
  const directory = state.data;
  const results = directory.filter(p => {
    const tags = allSkills(p);
    const text = [p.firstName, p.lastName, p.biography, p.portfolio, ...tags].join(" ").toLowerCase();
    return (!skill || tags.includes(skill)) && text.includes(query.trim().toLowerCase());
  });
  return <><h1>Find developers</h1>
    <label className="directory-search">Search developers<input type="search" value={query} onChange={e => setQuery(e.target.value)} placeholder="Search by name, skill, bio or portfolio" /></label>
    <div className="directory-layout"><aside><label>Skill<select value={skill} onChange={e => setSkill(e.target.value)}><option value="">All skills</option>
      {[...new Set(directory.flatMap(allSkills))].sort().map(s => <option key={s}>{s}</option>)}</select></label></aside>
      <section><p>{results.length} {results.length === 1 ? "developer" : "developers"}</p><div className="talent-grid">
        {results.map(p => <Link className="talent-card" key={p.id} to={(base === "/recruiter-dashboard" ? base + "/developers" : base) + "/" + p.id}>
          <span className="profile-avatar">
            {p.photo ? <img src={p.photo} alt="" loading="lazy"/> : (p.firstName?.[0] || "") + (p.lastName?.[0] || "")}
          </span>
          <h2>{p.firstName} {p.lastName}</h2>
          <p>{p.biography || "Developer"}</p><Chips items={allSkills(p)} /></Link>)}</div>
        {!results.length && <p>{directory.length ? "No developers match these filters." : "No developer profiles yet."}</p>}</section></div></>;
}
