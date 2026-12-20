import Logo from "../../components/Logo";

import { Link, useLocation, useNavigate } from "react-router-dom";
import { useEffect, useRef, useState } from "react";
import "./Visitor.css";
import { getAllJobs } from "../../services/jobsApi";
import { activeListings } from "../profiles/jobMatching";
import { getDevelopers } from "../../data/developers";
import { profileRequest, sessionRequest } from "../../services/profileApi";
import { accountRoutes } from "../../data/accountRoutes";
import Desk from "./Desk";
import { DeveloperDeck, Directory, Icon, ProfilePreview } from "./DeveloperDeck";

const year = new Date().getFullYear();
const sections = [
  ["Overview", "visitor-overview", "home"],
  ["Jobs", "visitor-jobs", "jobs"],
  ["Developers", "visitor-developers", "people"],
  ["For developers", "visitor-for-developers", "code"],
  ["For organizations", "visitor-for-organizations", "office"],
  ["About DevOnDeck", "visitor-about", "about"],
];

function readSaved(key) {
  try {
    const ids = JSON.parse(localStorage.getItem(key));
    return Array.isArray(ids) ? ids : [];
  } catch {
    return [];
  }
}

function useSavedProfiles(key) {
  const [bookmarks, setBookmarks] = useState(() => ({ key, ids: readSaved(key) }));
  const [temporary, setTemporary] = useState(false);
  const ids = bookmarks.key === key ? bookmarks.ids : readSaved(key);
  function toggle(id) {
    const next = ids.includes(id) ? ids.filter(item => item !== id) : [...ids, id];
    setBookmarks({ key, ids: next });
    try {
      localStorage.setItem(key, JSON.stringify(next));
      setTemporary(false);
    } catch {
      setTemporary(true);
    }
  }
  return { ids, toggle, temporary };
}

function Visitor({ section = "Overview" }) {
  const navigate = useNavigate();
  const [user, setUser] = useState(null);
  const accountPath = accountRoutes[user?.role];
  const [photo, setPhoto] = useState(null);
  useEffect(() => {
    if (user?.role !== "DEVELOPER") return;
    let active = true;
    sessionRequest("/profiles/me")
      .then(response => response.ok ? response.json() : null)
      .then(profile => { if (active) setPhoto(profile?.photo); })
      .catch(() => { if (active) setPhoto(null); });
    return () => { active = false; };
  }, [user]);
  useEffect(() => {
    let current = true;
    sessionRequest("/auth/me")
      .then(response => response.ok ? response.json() : null)
      .then(account => { if (current) setUser(account); })
      .catch(() => { if (current) setUser(null); });
    return () => { current = false; };
  }, []);
  const [searchJobs, setSearchJobs] = useState("");
  const [selectedJob, setSelectedJob] = useState(null);
  const [selectedDeveloper, setSelectedDeveloper] = useState(null);
  const [signingOut, setSigningOut] = useState(false);
  const [logoutError, setLogoutError] = useState("");

  async function logout() {
    if (!window.confirm("Are you sure you want to sign out?")) return;
    setSigningOut(true);
    setLogoutError("");
    try {
      await profileRequest("/auth/logout", "POST");
      window.location.replace("/");
    } catch (error) {
      setLogoutError(error.message);
      setSigningOut(false);
    }
  }

  const [jobs, setJobs] = useState([]);
  const [loadingJobs, setLoadingJobs] = useState(true);
  const [jobsError, setJobsError] = useState("");

  // Développeurs récupérés depuis PostgreSQL
  const [developers, setDevelopers] = useState([]);
  const [loadingDevelopers, setLoadingDevelopers] = useState(true);
  const [developersError, setDevelopersError] = useState("");
  const [directoryAttempt, setDirectoryAttempt] = useState(0);

  const [night, setNight] = useState(false);
  const [filters, setFilters] = useState({});
  const [activeSection, setActiveSection] = useState(section);
  const menu = useRef(null);
  const destination = useRef(section);
  const location = useLocation();
  const { ids, toggle, temporary } = useSavedProfiles("devondeck.profiles." + (user?.id ?? "visitor"));
  const saved = developers.filter(person => ids.includes(person.id)).map(person => person.id);
  const profileActions = { onOpen: setSelectedDeveloper, onSave: toggle, saved };
  const ready = section === "Overview" || (!loadingJobs && !loadingDevelopers);

  useEffect(() => {
    if (!ready) return;
    destination.current = section;
    if (section === "Overview") window.scrollTo(0, 0);
    else document.getElementById(sections.find(([label]) => label === section)?.[1])?.scrollIntoView();
  }, [location.key, section, ready]);

  useEffect(() => {
    const targets = sections.map(([label, id]) => [label, document.getElementById(id)]);
    function updateSection() {
      const atEnd = window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - 2;
      const visible = targets.filter(([, node]) => node.getBoundingClientRect().top <= 105);
      const current = visible.at(-1)?.[0] || "Overview";
      // The two signup panels share a row, and short sections can end at the same scroll position.
      const requested = targets.find(([label]) => label === destination.current);
      const top = requested?.[1].getBoundingClientRect().top;
      if (top >= 0 && (top <= 105 || (atEnd && top < window.innerHeight))) {
        setActiveSection(requested[0]);
      } else {
        setActiveSection(atEnd ? "About DevOnDeck" : current);
      }
    }
    window.addEventListener("scroll", updateSection, { passive: true });
    return () => window.removeEventListener("scroll", updateSection);
  }, []);

// Charger les développeurs depuis Spring Boot
useEffect(() => {
  let active = true;
  const loadDevelopers = async () => {
    try {
      setLoadingDevelopers(true);
      setDevelopersError("");

      const data = await getDevelopers();
      if (active) setDevelopers(data);

    } catch (error) {
      if (active) setDevelopersError(error.message);

    } finally {
      if (active) setLoadingDevelopers(false);
    }
  };

  loadDevelopers();
  return () => { active = false; };
}, [directoryAttempt]);


  useEffect(() => {
    let active = true;
    async function loadJobs() {
      const [offers, jobs] = await Promise.allSettled([
        profileRequest("/offers"), getAllJobs(),
      ]);
      if (!active) return;
      const published = Array.isArray(offers.value) ? offers.value : null;
      const legacy = Array.isArray(jobs.value) ? jobs.value : null;
      const listings = activeListings(published ?? [], legacy ?? []);
      setJobs(listings);
      if (!published || !legacy) {
        setJobsError(listings.length
          ? "Some job offers could not be loaded."
          : "Could not load job offers. Please try again.");
      }
      setLoadingJobs(false);
    }
    loadJobs();
    return () => { active = false; };
  }, []);

  const query = searchJobs.trim().toLowerCase();
  const filteredJobs = jobs.filter(job => [
    job.title, job.companyName, job.description, job.location,
    job.contractType, job.workMode, ...job.requiredSkills,
  ].join(" ").toLowerCase().includes(query));

  function go(page, onlySaved = false) {
    menu.current?.close();
    destination.current = page;
    setActiveSection(page);
    if (page === "Developers") setFilters({ onlySaved });
    const behavior = window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth";
    if (page === "Overview") window.scrollTo({ top: 0, behavior });
    else document.getElementById(sections.find(([label]) => label === page)[1]).scrollIntoView({ behavior });
  }

  function handleApply() {
    const applicationPath = "/developer-dashboard/jobs?job=" + encodeURIComponent(selectedJob.key);
    navigate(user?.role === "DEVELOPER"
      ? applicationPath
      : "/auth-choice", {
        state: { returnTo: applicationPath },
      });
  }

  const navigation = (
    <nav className="deck-nav" aria-label="Public workspace">
      {sections.map(([label, , icon]) => (
        <button key={label} aria-current={activeSection === label && !(label === "Developers" && filters.onlySaved) ? "location" : undefined} onClick={() => go(label)}>
          <Icon name={icon}/>{label}
        </button>
      ))}
      <button onClick={() => go("Developers", true)} title="Saved on this device"
        aria-current={activeSection === "Developers" && filters.onlySaved ? "location" : undefined}>
        <Icon name="save"/> Saved profiles <span>{saved.length}</span>
      </button>
    </nav>
  );

  const account = accountPath ? (
    <button className="deck-button" disabled={signingOut} onClick={logout}>Sign out</button>
  ) : (
    <Link className="deck-button" to="/auth-choice">Join DevOnDeck</Link>
  );

  return (
    <div className="visitor-layout">
      <aside className="deck-sidebar">
        <Logo />
        {navigation}
        <div className="deck-account">
          <Link to={accountPath || "/signin"}>
            <span className="deck-avatar">
              {photo ? <img src={photo} alt="" /> : <Icon name="user" />}
            </span>
            <span>{user?.firstName || "Guest"}<small>{accountPath ? "Open my account" : "Sign in to your account"}</small></span>
            <Icon name={accountPath ? "open" : "login"} size={17}/>
          </Link>
        </div>
      </aside>
      <main className="visitor-main">
        <header className="deck-topbar">
          <div className="deck-crumb">Public workspace <span>/</span> <strong>{activeSection}</strong></div>
          <div className="deck-mobile">
            <button className="deck-circle" aria-label="Open menu" onClick={() => menu.current.showModal()}>
              <Icon name="menu"/>
            </button>
            <Logo />
          </div>
          <dialog className="deck-menu" ref={menu} aria-label="Menu"
            onClick={event => { if (event.target === menu.current) menu.current.close(); }}>
            <div>
              <button className="deck-circle" aria-label="Close menu" onClick={() => menu.current.close()}><Icon name="close"/></button>
              {navigation}
              {account}
            </div>
          </dialog>
          <Link className="deck-signin" to={accountPath || "/signin"}>
            {accountPath ? "My account" : "Sign in"}
          </Link>
          {account}
        </header>
        {logoutError && !selectedDeveloper && <p role="alert">{logoutError}</p>}
        {temporary && <p role="status">Storage is unavailable. Bookmarks will last until you leave this page.</p>}

        <section id="visitor-overview" className="deck-hero" data-night={night}>
          <div className="deck-intro">
            <h1>Discover talent.<br/><em>Find opportunities.</em></h1>
            <p>Meet developers, explore their skills and find the right team for your next project.</p>
            <div className="visitor-hero-actions">
              <button
                className="visitor-primary-button"
                onClick={() => go("Jobs")}
              >
                Explore jobs →
              </button>
              <button className="visitor-outline-button" onClick={() => go("Developers")}>
                Discover developers
              </button>
            </div>
          </div>
          <Desk night={night} toggle={() => setNight(value => !value)} />
        </section>

        <DeveloperDeck developers={developers} go={go} {...profileActions} />

        {/* JOBS */}
        <section
          className="visitor-section"
          id="visitor-jobs"
        >

          <div className="visitor-section-heading">

            <div>
              <span className="visitor-eyebrow">
                CAREER OPPORTUNITIES
              </span>

              <h2>Explore job offers</h2>
            </div>

          </div>

          <div className="visitor-search-box">

            <span className="visitor-search-icon">⌕</span>

            <input
              type="text"
              placeholder="Search jobs, companies or skills..."
              value={searchJobs}
              onChange={(e) => setSearchJobs(e.target.value)}
            />

            {searchJobs && (
              <button onClick={() => setSearchJobs("")}>
                Clear
              </button>
            )}

          </div>


          {jobsError && jobs.length > 0 && <p role="status">{jobsError}</p>}
<div className="visitor-job-grid">

  {loadingJobs ? (

    <p>Loading job offers...</p>

  ) : jobsError && !jobs.length ? (

    <div className="visitor-no-jobs">
      <h3>Unable to load jobs</h3>
      <p>{jobsError}</p>
    </div>

  ) : filteredJobs.length > 0 ? (

    filteredJobs.map((job) => (

      <article
        className="visitor-job-card"
        key={job.key}
      >

        <div className="visitor-job-header">

          <div className="visitor-company-avatar">
            {(job.companyName || "E").charAt(0).toUpperCase()}
          </div>

          <div className="visitor-job-title">
            <h3>{job.title}</h3>
            <span>{job.companyName}</span>
          </div>

          <span className="visitor-job-type">
            {job.contractType || "Not specified"}
          </span>

        </div>

        <p className="visitor-job-description">
          {job.description}
        </p>

        {job.location && <div className="visitor-job-location">⌖ {job.location}</div>}

        <div className="visitor-job-skills">
          {job.requiredSkills.map((skill, index) => <span key={index}>{skill}</span>)}
        </div>

        <button
          className="visitor-view-offer"
          onClick={() => setSelectedJob(job)}
        >
          View offer →
        </button>

      </article>

    ))

  ) : (

    <div className="visitor-no-jobs">
      <h3>{jobs.length ? "No jobs found" : "No openings right now"}</h3>
      {jobs.length > 0 && <p>Try another search.</p>}
    </div>

  )}

</div>


        </section>

        <Directory developers={developers} loading={loadingDevelopers} error={developersError}
          retry={() => setDirectoryAttempt(value => value + 1)} filters={filters}
          setFilters={setFilters} {...profileActions} />

        <section className="deck-features" aria-label="Join the community">
          <article id="visitor-for-developers">
            <Icon name="code" size={32}/>
            <h2>For developers</h2>
            <p>Show the projects you’ve built, add your technical skills and keep your CV up to date.</p>
            <Link className="deck-button" to={accountPath || "/signup?role=developer"}>
              {accountPath ? "My account" : "Create a developer profile"}
            </Link>
          </article>
          <article id="visitor-for-organizations">
            <Icon name="office" size={32}/>
            <h2>For organizations</h2>
            <p>Search by technology, save promising profiles and contact developers about your openings.</p>
            <Link className="deck-button" to={accountPath || "/signup?role=recruiter"}>
              {accountPath ? "My account" : "Create a recruiter account"}
            </Link>
          </article>
        </section>

        <section id="visitor-about" className="deck-about">
          <h2>About DevOnDeck</h2>
          <div>
            <details>
              <summary>What can I explore without an account?</summary>
              <p>You can browse public developer profiles and filter by skill. Sign in to view a full profile or start a conversation.</p>
            </details>
            <details>
              <summary>Where are my saved profiles?</summary>
              <p>Choose Saved profiles in the menu to see your bookmarks. They stay in this browser, with separate lists for guests and signed-in accounts.</p>
            </details>
            <details>
              <summary>How do I showcase my work?</summary>
              <p>Create a developer account, add a portfolio link and list the languages and frameworks you use. You can also import your CV and review the details before saving.</p>
            </details>
          </div>
        </section>
        <footer className="deck-footer">
          <Logo />
          <span>© {year} DevOnDeck</span>
          <button className="deck-circle" aria-label="Back to top" onClick={() => go("Overview")}><Icon name="up"/></button>
        </footer>
      </main>

      {/* JOB DETAILS */}
      {selectedJob && (

        <div
          className="visitor-modal-overlay"
          onClick={() => setSelectedJob(null)}
        >

          <div
            className="visitor-job-modal"
            onClick={(e) => e.stopPropagation()}
          >

            <button
              className="visitor-modal-close"
              onClick={() => setSelectedJob(null)}
            >
              ×
            </button>

            <span className="visitor-eyebrow">
              JOB DETAILS
            </span>

            <div className="visitor-modal-header">

              <div className="visitor-company-avatar modal-avatar">
                {(selectedJob.companyName || "Entreprise").charAt(0)}
              </div>

              <div>
                <h1>{selectedJob.title}</h1>
                <p>{selectedJob.companyName || "Entreprise"}</p>
              </div>

            </div>

            <div className="visitor-modal-meta">
              {selectedJob.location && <span>⌖ {selectedJob.location}</span>}
              {selectedJob.contractType && <span>{selectedJob.contractType}</span>}
              {selectedJob.workMode && <span>{selectedJob.workMode}</span>}
            </div>

            <hr />

            <h2>About this position</h2>

            <p className="visitor-modal-description">
              {selectedJob.description}
            </p>

            {selectedJob.missions && selectedJob.missions.length > 0 && (
              <>
              <h2>Responsibilities</h2>
              <ul className="visitor-modal-list">
                {selectedJob.missions.map((mission, index) => (
                  <li key={index}>{mission}</li>
                  ))}
                  </ul>
                  </>
                )}

            {selectedJob.requirements && selectedJob.requirements.length > 0 && (
              <>
              <h2>Requirements</h2>
              <ul className="visitor-modal-list">
                {selectedJob.requirements.map((requirement, index) => (
                  <li key={index}>{requirement}</li>
                  ))}
                  </ul>
                  </>
                )}

            {selectedJob.requiredSkills.length > 0 && (
              <>
                <h2>Technologies</h2>
                <div className="visitor-job-skills">
                  {selectedJob.requiredSkills.map((skill, index) => <span key={index}>{skill}</span>)}
                </div>
              </>
            )}

            {user?.role !== "RECRUITER" && (
              <div className="visitor-apply-box">
                <h3>Interested in this opportunity?</h3>

                {user?.role !== "DEVELOPER" && <p>Sign in or create a developer account to apply.</p>}

                <button
                  className="visitor-apply-button"
                  onClick={handleApply}
                >
                  Apply now →
                </button>
              </div>
            )}

          </div>

        </div>

      )}

      {selectedDeveloper && (
        <ProfilePreview developer={selectedDeveloper} saved={saved.includes(selectedDeveloper.id)} onSave={toggle}
          profileLink={["DEVELOPER", "RECRUITER"].includes(user?.role)
            ? accountPath + "/developers/" + selectedDeveloper.id : accountPath}
          onClose={() => setSelectedDeveloper(null)}>
          {accountPath && <button className="deck-link" disabled={signingOut} onClick={logout}>Sign out</button>}
          {logoutError && <p role="alert">{logoutError}</p>}
        </ProfilePreview>
      )}
    </div>
  );
}

export default Visitor;
