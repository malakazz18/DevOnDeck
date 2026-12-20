import Logo from "../../components/Logo";
import RecruiterOverview from "./RecruiterOverview";
import RecruiterApplications from "./RecruiterApplications";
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
import Recruiters from "./Organizations/Recruiters";
import RecruiterDetails from "./Organizations/RecruiterDetails";
import ProfilRecruteur from "./ProfilRecruiter/ProfilRecruteur";
import Postuler, { MyApplications } from "../Offres/Postuler/Postuler";
import EnvoyerReclamation from "../Reclamations/EnvoyerReclamation/EnvoyerReclamation";
const developerPages = {
  "Add complaint": "reclamations",
  "Discover jobs": "jobs",
  "My applications": "applications",
  Messages: "messages",
  Developers: "developers",
  Organizations: "organizations",
};

function useResource(path, allowMissing = false, refreshMs = 0) {
  const [state, setState] = useState({});
  useEffect(() => {
    if (!path) return;
    let active = true;
    let loading = false;
    async function load() {
      if (!active || loading) return;
      loading = true;
      try {
        const data = await profileRequest(path);
        if (active) setState({ path, data });
      } catch (err) {
        if (!active) return;
        const failure = allowMissing && err.status === 404 ? { path, data: null } : { path, error: err.message };
        setState(previous => refreshMs && previous.path === path && previous.data ? previous : failure);
      } finally {
        loading = false;
      }
    }
    // Skip a discarded StrictMode effect before issuing a counted profile request.
    queueMicrotask(load);
    function refresh() {
      if (!document.hidden) load();
    }
    let timer;
    if (refreshMs) {
      timer = window.setInterval(refresh, refreshMs);
      window.addEventListener("focus", refresh);
      document.addEventListener("visibilitychange", refresh);
    }
    return () => {
      active = false;
      window.clearInterval(timer);
      window.removeEventListener("focus", refresh);
      document.removeEventListener("visibilitychange", refresh);
    };
  }, [path, allowMissing, refreshMs]);
  return [state.path === path ? state : {}, data => setState({ path, data })];
}

function Feedback({ state }) {
  return state.error ? <p role="alert">{state.error}</p> : <p role="status">Loading…</p>;
}
function NotificationList({ items }) {
  const navigate = useNavigate();
  if (!items.length) return <p>No notifications yet.</p>;
  return <ul className="notif-list">
    {items.map(n => <li key={n.id}>
      <button type="button" className="notif-item" disabled={!n.link} onClick={() => navigate(n.link)}>
        <span className="notif-body"><strong>{n.title}</strong><span>{n.detail}</span></span>
        {n.createdAt && <time className="notif-date" dateTime={n.createdAt}>
          {new Date(n.createdAt).toLocaleString("en", { month: "short", day: "numeric", hour: "2-digit", minute: "2-digit" })}
        </time>}
      </button>
    </li>)}
  </ul>;
}
function RecruiterNotifications() {
  const [list] = useResource("/recruiter/notifications", false, 15000);
  if (!list.data) return <Feedback state={list} />;
  return <section className="recruiter-panel">
    <div className="panel-heading"><div>
      <span className="panel-eyebrow">ACTIVITY</span>
      <h2>Notifications</h2>
    </div></div>
    <NotificationList items={list.data} />
  </section>;
}
export function Dashboard({ role, children }) {
  const [session] = useResource("/auth/me");
  const [error, setError] = useState("");
  const navigate = useNavigate();
  const { pathname } = useLocation();
  if (!session.data) return <Feedback state={session} />;
  const user = session.data;
  const developer = user.role === "DEVELOPER";
  if (role !== user.role) return <Navigate to="/" replace />;
  if (role === "ADMIN") return children;
  async function logout() {
    if (!window.confirm("Are you sure you want to sign out?")) return;
    try { await profileRequest("/auth/logout", "POST"); navigate("/", { replace: true }); }
    catch (err) { setError(err.message); }
  }
  if (developer) return <DeveloperHome user={user} logout={logout} sessionError={error} />;
  const applications = [];
  const home = "/recruiter-dashboard";
  const links = [["", "Overview"], ["/offers", "My offers"], ["/create", "Create offer"],
    ["/applications", "Applications"], ["/developers", "Talent search"], ["/messages", "Messages"], ["/notifications", "Notifications"],
    ["/profile", "Company profile"], ["/reclamations", "Add complaint"]];
  return <div className="profile-shell recruiter-shell">
    <div className="dev-workspace recruiter-menu">
      <aside className="sidebar">
        <div className="sidebar-top"><Logo /></div>
        <nav className="app-nav" aria-label="Organization navigation">
          <span className="nav-label">Organization workspace</span>
          {links.map(([path, label]) => {
            const to = home + path;
            const active = path ? pathname.startsWith(to) : pathname === to;
            return <Link key={label} to={to} className={"nav-item" + (active ? " active" : "")}>{label}</Link>;
          })}
          <Link className="nav-item" to="/">Home</Link>
        </nav>
      </aside>
    </div>
    <main><header className="profile-top"><span>{(links.find(([p]) => p ? pathname.startsWith(home + p) : pathname === home) || links[0])[1]}</span><button onClick={logout}>Sign out</button></header>
<div className="profile-content">
  {error && <p role="alert">{error}</p>}

  {pathname.endsWith("/notifications") ? (
      <RecruiterNotifications />
  ) : pathname.endsWith("/messages") ? (
    <Messages user={user} />
  ) : pathname.endsWith("/profile") ? (
    <ProfilRecruteur />
  ) : pathname.endsWith("/reclamations") ? (
    <EnvoyerReclamation />
  ) : pathname.endsWith("/create") ? (
    <CreateOffer />
  ) : pathname.endsWith("/offers") ? (
    <OffersList />
  ) : pathname.endsWith("/applications") ? (
    <RecruiterApplications />
  ) : pathname.startsWith("/recruiter-dashboard/developers") ? (
    <DeveloperDirectory base="/recruiter-dashboard/developers" />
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
  const { id } = useParams();
  const [state, setProfile] = useResource("/profiles/me", true);
  const navigate = useNavigate();
  const location = useLocation();
  const segment = location.pathname.split("/")[2];
  const page = Object.keys(developerPages).find(label => developerPages[label] === segment)
    || location.state?.section || "Overview";

  const [activity] = useResource("/workspace", false, 15000);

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
    const route = developerPages[next];
    if (route) navigate("/developer-dashboard/" + route);
    else navigate("/developer-dashboard", { state: { section: next } });
    setEditing(false);
    setMessage("");
  }

  function edit() {
    go("My profile");
    setEditing(true);
  }
  const skills = p ? allSkills(p) : [];
  const applications = [];
  const completed = [p?.biography, skills.length, p?.education, p?.portfolio, p?.experience || p?.workExperience].filter(Boolean).length;
  return <DeveloperWorkspace user={user} photo={p?.photo} page={page} go={go} edit={edit} logout={logout}>
    {sessionError && <p role="alert">{sessionError}</p>}
    {message && <p role="status">{message}</p>}
    {page === "Add complaint" ? <EnvoyerReclamation />
      : page === "Messages" ? <Messages user={user}/>
      : page === "Developers" ? <DeveloperDirectory base="/developer-dashboard/developers" ownId={user.id} />
      : page === "Organizations" ? (id ? <RecruiterDetails key={id} /> : <Recruiters />)
      : page === "Discover jobs" ? <Postuler skills={skills} />
      : page === "My applications" ? <MyApplications />
      : page === "My CV" ? <CvPage />
      : page === "My profile" ? <>
      {editing ? <ProfileEditor profile={p} onSave={save} busy={busy} onCancel={() => setEditing(false)} /> : <>
        {p && <Details profile={p} />}
        <div className="profile-controls"><button onClick={edit}>{p ? "Edit profile" : "Create profile"}</button>
          {p && <button disabled={busy} onClick={remove}>Delete profile</button>}</div>
      </>}
      </> : !activity.data ? <Feedback state={activity}/> : page === "Notifications" ? <section className="card"><h2>Notifications</h2><NotificationList items={activity.data.entries.filter(a => a.kind === "NOTIFICATION")} /></section>
      : <DeveloperOverview activity={activity.data} applications={applications} user={user} today={today} skills={skills} score={completed * 20} edit={edit} go={go} page={page} />}
  </DeveloperWorkspace>;
}
function CvPage() {
  const [state] = useResource("/workspace/cv");
  return state.data ? <DeveloperCv saved={state.data} /> : <Feedback state={state} />;
}
function DeveloperDirectory({ base, ownId }) {
  const { id } = useParams();
  const [state] = useResource(id ? "/profiles/" + id : "/profiles");
  const [query, setQuery] = useState("");
  const [skill, setSkill] = useState("");
  if (id) return <>
    <Link className="directory-back" to={base}>← All developers</Link>
    {state.data ? <>
      <div className="profile-actions">
        <h1>{state.data.firstName} {state.data.lastName}</h1>
        {state.data.userId !== ownId && (
          <Link
            className="profile-message-link"
            to={base.startsWith("/recruiter-dashboard")
              ? "/recruiter-dashboard/messages"
              : "/developer-dashboard/messages"}
            state={{ contactId: state.data.userId }}
          >
            Message developer
          </Link>
        )}
      </div>
      <Details profile={state.data} />
    </> : <Feedback state={state}/>}
  </>;
  if (!state.data) return <Feedback state={state} />;
  const directory = state.data.filter(profile => profile.userId !== ownId);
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
        {results.map(p => <Link className="talent-card" key={p.id} to={base + "/" + p.id}>
          <span className="profile-avatar">
            {p.photo ? <img src={p.photo} alt="" loading="lazy"/> : (p.firstName?.[0] || "") + (p.lastName?.[0] || "")}
          </span>
          <h2>{p.firstName} {p.lastName}</h2>
          <p>{p.biography || "Developer"}</p><Chips items={allSkills(p)} />
          <span className="profile-open">View profile →</span></Link>)}</div>
        {!results.length && <p>{directory.length ? "No developers match these filters." : "No developer profiles yet."}</p>}</section></div></>;
}
