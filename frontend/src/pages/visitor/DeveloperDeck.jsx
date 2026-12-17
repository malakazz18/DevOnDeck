import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { Link } from "react-router-dom";

const icons = {
  home: "M3 10 12 3l9 7v10H15v-7H9v7H3Z",
  jobs: "M3 7h18v14H3ZM8 7V4h8v3M3 11q9 5 18 0M12 12v3",
  people: "M16 21a7 7 0 0 0-14 0M9 3a4 4 0 1 0 0 8 4 4 0 1 0 0-8M16 4a4 4 0 0 1 0 7.5M17 15q5 1 5 6",
  code: "m7 7-5 5 5 5M17 7l5 5-5 5M14 4l-4 16",
  office: "M2 21h20M4 21V3h10v18m0-12h6v12M8 7h2m-2 4h2m-2 4h2m7-2h.5M17 17h.5",
  about: "M12 2a10 10 0 1 1 0 20 10 10 0 0 1 0-20M12 11v5m0-9v.2",
  save: "M5 21V4q0-1 1-1h12q1 0 1 1v17l-7-5Z",
  close: "M5 5l14 14M5 19 19 5",
  search: "M10 3a7 7 0 1 0 0 14 7 7 0 0 0 0-14m5 12 6 6",
  right: "M3 12h18m-7-7 7 7-7 7",
  left: "M21 12H3m7 7-7-7 7-7",
  open: "M5 19 19 5H6m13 0v13",
  menu: "M3 5h18M3 12h18M3 19h18",
  up: "M12 21V3m-7 7 7-7 7 7",
  login: "M13 3h7v18h-7M3 12h12m-5-5 5 5-5 5",
  logout: "M11 3H4v18h7M9 12h12m-5-5 5 5-5 5",
  user: "M12 3a4 4 0 1 0 0 8 4 4 0 1 0 0-8M4 21a8 7 0 0 1 16 0",
};

export function Icon({ name, size = 19 }) {
  return <svg aria-hidden="true" width={size} height={size} viewBox="0 0 24 24"
    stroke="currentColor" fill="none" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
    <path d={icons[name]} />
  </svg>;
}

function Identity({ developer }) {
  return (
    <div className="deck-identity">
      <span className="deck-avatar" data-tone={developer.id % 3}>
        {developer.photo ? <img src={developer.photo} alt="" loading="lazy" /> : developer.initials || <Icon name="code" />}
      </span>
      <div>
        <h3>{developer.name || "Developer"}</h3>
        <p>{developer.title}</p>
      </div>
    </div>
  );
}

function Skills({ skills, limit = skills.length }) {
  if (!skills.length) return null;
  return <div className="deck-skills">
    {skills.slice(0, limit).map(skill => <span key={skill}>{skill}</span>)}
    {skills.length > limit && <span>+{skills.length - limit}</span>}
  </div>;
}

function Bookmark({ developer, saved, onSave }) {
  return <button className="deck-circle deck-save" onClick={() => onSave(developer.id)}
    aria-pressed={saved} aria-label={`Save ${developer.name || "profile"}`}
    title={saved ? "Remove from saved profiles" : "Save on this device"}>
    <Icon name="save" size={17} />
  </button>;
}

function ProfileCard({ developer, compact, onOpen, ...bookmark }) {
  return (
    <article className="deck-card">
      <Identity developer={developer} />
      <Bookmark developer={developer} {...bookmark} />
      {!compact && developer.bio && <p className="deck-bio">{developer.bio}</p>}
      <Skills skills={developer.skills} limit={compact ? 3 : 5} />
      <button className="deck-open" onClick={() => onOpen(developer)} aria-label={`View profile of ${developer.name}`}>
        {compact ? <Icon name="open" size={17} /> : <>View profile <Icon name="right" size={16}/></>}
      </button>
    </article>
  );
}

export function DeveloperDeck({ developers, go, saved, ...actions }) {
  const track = useRef(null);
  const [edges, setEdges] = useState({ start: true, end: true });

  useEffect(() => {
    const row = track.current;
    if (!row) return;
    const measure = () => setEdges({
      start: row.scrollLeft <= 1,
      end: row.scrollLeft + row.clientWidth >= row.scrollWidth - 1,
    });
    const observer = new ResizeObserver(measure);
    observer.observe(row);
    row.addEventListener("scroll", measure);
    return () => {
      observer.disconnect();
      row.removeEventListener("scroll", measure);
    };
  }, [developers]);

  function scrollDeck(direction) {
    const row = track.current;
    if (row.children.length < 2) return;
    const step = row.children[1].offsetLeft - row.children[0].offsetLeft;
    row.scrollBy({ left: direction * step });
  }

  if (!developers.length) {
    return <div className="deck-shortcuts">
      {[
        ["code", "For developers", "Build your profile"],
        ["office", "For organizations", "Find your next hire"],
        ["about", "About DevOnDeck", "How it works"],
      ].map(([icon, label, title]) =>
        <button key={label} onClick={() => go(label)}>
          <Icon name={icon} size={24} /><span><small>{label}</small>{title}</span><Icon name="open" size={17} />
        </button>
      )}
    </div>;
  }

  return (
    <section className="deck-showcase" aria-label="Developers on deck"
      onKeyDown={event => {
        if (!edges.start || !edges.end) {
          if (event.key !== "ArrowRight" && event.key !== "ArrowLeft") return;
          event.preventDefault();
          scrollDeck(event.key === "ArrowRight" ? 1 : -1);
        }
      }}>
      <div className="deck-heading">
        <h2>Developers on deck</h2>
        <button className="deck-link" onClick={() => go("Developers")}>See all</button>
        {!(edges.start && edges.end) && <>
          <button className="deck-circle" aria-label="Previous developer" disabled={edges.start} onClick={() => scrollDeck(-1)}>
            <Icon name="left"/>
          </button>
          <button className="deck-circle" aria-label="Next developer" disabled={edges.end} onClick={() => scrollDeck(1)}>
            <Icon name="right"/>
          </button>
        </>}
      </div>
      <div className="deck-track" ref={track}>
        {developers.slice(0, 12).map(person =>
          <ProfileCard key={person.id} developer={person} compact saved={saved.includes(person.id)} {...actions} />
        )}
      </div>
    </section>
  );
}

export function Directory({ developers, loading, error, retry, saved, filters, setFilters, ...actions }) {
  const { query = "", skill = "", onlySaved = false } = filters;
  const skills = [...new Set(developers.flatMap(person => person.skills))].sort();
  const term = query.trim().toLowerCase();
  const matches = developers.filter(person =>
    (!onlySaved || saved.includes(person.id)) &&
    (!skill || person.skills.includes(skill)) &&
    [person.name, person.title, person.location, person.bio, ...person.skills]
      .join(" ").toLowerCase().includes(term)
  );

  return (
    <section className="deck-directory" id="visitor-developers" aria-label="Developer directory">
      <div className="deck-heading">
        <h2>Developer directory</h2>
        {!loading && !error && <span role="status">{matches.length} {matches.length === 1 ? "profile" : "profiles"}</span>}
      </div>
      <div className="deck-tools">
        <label><Icon name="search" />
          <input type="search" aria-label="Search developers" placeholder="Search by name, skill or experience"
            value={query} onChange={event => setFilters({ ...filters, query: event.target.value })} />
        </label>
        <select value={skill} onChange={event => setFilters({ ...filters, skill: event.target.value })} aria-label="Filter by skill">
          <option value="">All skills</option>
          {skills.map(item => <option key={item}>{item}</option>)}
        </select>
        <button aria-pressed={onlySaved} onClick={() => setFilters({ ...filters, onlySaved: !onlySaved })} title="Profiles saved on this device">
          <Icon name="save" size={17}/> Saved
        </button>
      </div>
      {(query || skill || onlySaved) && <div className="deck-summary">
        {onlySaved && "Showing profiles saved on this device."}
        <button className="deck-link" onClick={() => setFilters({})}>Clear filters</button>
      </div>}
      {loading ? <p className="deck-status" role="status">Loading profiles…</p> :
        error ? <div className="deck-status" role="alert">{error} <button className="deck-link" onClick={retry}>Try again</button></div> :
        !matches.length ? <p className="deck-status">
          {!developers.length ? "No public profiles yet." : onlySaved && !saved.length
            ? "Use the bookmark on a profile to save it here." : "No profiles match these filters."}
        </p> :
        <div className="deck-results">
          {matches.map(person =>
            <ProfileCard key={person.id} developer={person} saved={saved.includes(person.id)} {...actions} />
          )}
        </div>}
    </section>
  );
}

export function ProfilePreview({ developer, profileLink, onClose, children, ...bookmark }) {
  const ref = useRef(null);
  useLayoutEffect(() => {
    const dialog = ref.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  return (
    <dialog ref={ref} className="deck-preview" aria-label={developer.name || "Developer profile"}
      onCancel={onClose} onClick={event => { if (event.target === event.currentTarget) onClose(); }}>
      <div>
        <div className="deck-preview-tools">
          <span>Public profile</span>
          {children}
          <Bookmark developer={developer} {...bookmark}/>
          <button className="deck-circle" aria-label="Close profile" onClick={onClose}><Icon name="close"/></button>
        </div>
        <Identity developer={developer} />
        {developer.location && <p>{developer.location}</p>}
        {developer.bio && <p>{developer.bio}</p>}
        <Skills skills={developer.skills} />
        <Link className="deck-button" to={profileLink || "/auth-choice"}>
          {profileLink ? "Open full profile" : "Sign in or join to see the full profile"}
        </Link>
      </div>
    </dialog>
  );
}
