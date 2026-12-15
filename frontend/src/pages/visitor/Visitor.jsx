import Logo from "../../components/Logo";

import { Link, useNavigate } from "react-router-dom";
import { useState, useEffect } from "react";
import "./Visitor.css";
import { getAllJobs } from "../../services/jobsApi";
import { getDevelopers } from "../../data/developers";
import { profileRequest, sessionRequest } from "../../services/profileApi";



import { accountRoutes } from "../../data/accountRoutes";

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
  const [searchDevelopers, setSearchDevelopers] = useState("");
  const [selectedJob, setSelectedJob] = useState(null);
  const [selectedDeveloper, setSelectedDeveloper] = useState(null);
  const [signingOut, setSigningOut] = useState(false);
  const [logoutError, setLogoutError] = useState("");

  async function logout() {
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

  const [activeSection, setActiveSection] = useState(section);
  useEffect(() => {
    setActiveSection(section);
    if (section === "Developers") document.getElementById("visitor-developers")?.scrollIntoView();
    if (section === "For organizations") document.getElementById("visitor-for-organizations")?.scrollIntoView();
  }, [section]);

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
  const loadJobs = async () => {
    try {
      setLoadingJobs(true);
      setJobsError("");

      const data = await getAllJobs();
      setJobs(Array.isArray(data) ? data : []);

    } catch (error) {
      console.error("Erreur chargement des offres :", error);
      setJobsError("Impossible de charger les offres.");

    } finally {
      setLoadingJobs(false);
    }
  };

  loadJobs();
}, []);




  // RECHERCHE DES OFFRES
  const filteredJobs = jobs.filter((job) =>
  [
    job.title,
    job.description,
    job.location,
    job.contract_type,
    job.required_skills,
    job.work_mode
  ]
    .filter(Boolean)
    .join(" ")
    .toLowerCase()
    .includes(searchJobs.toLowerCase())
);




  // RECHERCHE DES DEVELOPPEURS
  const filteredDevelopers = developers.filter((developer) => {
  const skills = Array.isArray(developer.skills)
    ? developer.skills
    : typeof developer.skills === "string"
      ? developer.skills.split(",")
      : [];

  return [
    developer.name,
    developer.title,
    developer.location,
    developer.bio,
    ...skills
  ]
    .filter(Boolean)
    .join(" ")
    .toLowerCase()
    .includes(searchDevelopers.toLowerCase());
});




  // NAVIGATION
const handleNavigation = (page) => {
  setActiveSection(page);

  const pageMap = {
    "Sign in": accountPath || "/signin",
    "Create developer account": "/signup",
    "Create organization account": "/signup",
    "Create account": "/signup",
    "auth-choice": "/auth-choice"
  };

  if (pageMap[page]) {
    navigate(pageMap[page]);
    return;
  }

  // Overview : rester sur Visitor et revenir en haut
  if (page === "Overview") {
    window.scrollTo({
      top: 0,
      behavior: "smooth"
    });
    return;
  }

  const sectionMap = {
    Jobs: "visitor-jobs",
    Developers: "visitor-developers",
    "About DevOnDeck": "visitor-about",
    "For developers": "visitor-for-developers",
    "For organizations": "visitor-for-organizations"
  };

  const section = document.getElementById(sectionMap[page]);

  section?.scrollIntoView({ behavior: "smooth" });
};


// POSTULER À UNE OFFRE
const handleApply = () => {
  setSelectedJob(null);
  navigate("/auth-choice");
};



  // ACCEDER AU CV COMPLET
  const handleFullProfile = () => {
  setSelectedDeveloper(null);
  navigate("/auth-choice");
};

  return (
    <div className="visitor-layout">

      {/* SIDEBAR */}
      <aside className="visitor-sidebar">

        <div className="visitor-logo"><Logo /></div>

        <div className="visitor-workspace">
          <Link className="visitor-avatar" aria-label={accountPath ? "Open my account" : "Sign in"} to={accountPath || "/signin"}>
            {photo ? <img src={photo} alt="" /> : user?.firstName?.charAt(0) || "V"}
          </Link>

          <div>
            <strong>Public workspace</strong>
            <span>{accountPath ? user.firstName : "Visitor account"}</span>
          </div>
        </div>

        <div className="visitor-sidebar-label">
          DISCOVER
        </div>

        <nav className="visitor-navigation">

          {[
            "Overview",
            "Jobs",
            "Developers",
            "About DevOnDeck",
            "For developers",
            "For organizations"
          ].map((item) => (

            <button
              key={item}
              className={
                activeSection === item
                  ? "visitor-nav-item visitor-nav-active"
                  : "visitor-nav-item"
              }
              onClick={() => handleNavigation(item)}
            >
              {item}
            </button>

          ))}

        </nav>

        <div className="visitor-sidebar-label visitor-account-label">
          ACCOUNT
        </div>

        <nav className="visitor-navigation">

          <button
            className="visitor-nav-item"
            onClick={() => handleNavigation("Sign in")}
          >
            {accountPath ? "My account" : "Sign in"}
          </button>

          <button
            className="visitor-nav-item"
            disabled={signingOut}
            onClick={accountPath ? logout : () => handleNavigation("Create account")}
          >
            {accountPath ? "Sign out" : "Create account"}
          </button>

        </nav>

        <div className="visitor-sidebar-promo">

          <h3>Join DevOnDeck</h3>

          <p>
            Discover opportunities or connect with developers.
          </p>

          <button onClick={() => handleNavigation("Create account")}>
            Create account →
          </button>

        </div>

        <div className="visitor-sidebar-footer">
          DevOnDeck © 2026
        </div>

      </aside>

      {/* MAIN */}
      <main className="visitor-main">

        {/* TOPBAR */}
        <header className="visitor-topbar">

          <div className="visitor-breadcrumb">
            Public workspace <span>/</span> Overview
          </div>

          <div className="visitor-top-buttons">

            <button
            className="visitor-login-button"
            onClick={() => handleNavigation("Sign in")}
            >
              {accountPath ? "My account" : "Sign in"}
              </button>

            <button
            className="visitor-register-button"
            disabled={signingOut}
            onClick={accountPath ? logout : () => handleNavigation("Create account")}
            >
              {accountPath ? "Sign out" : "Join DevOnDeck"}
              </button>

          </div>

        </header>
        {logoutError && !selectedDeveloper && <p role="alert">{logoutError}</p>}

        {/* HERO */}
        <section
          className="visitor-hero"
          id="visitor-overview"
        >

          <div className="visitor-hero-content">

            <span className="visitor-eyebrow">
              WELCOME TO DEVONDECK
            </span>

            <h1>
              Discover talent.
              <br />
              <em>Find opportunities.</em>
            </h1>

            <p>
              Explore job opportunities, discover developers
              and connect with the technology community.
            </p>

            <div className="visitor-hero-actions">

              <button
                className="visitor-primary-button"
                onClick={() => navigate("Jobs")}
              >
                Explore jobs →
              </button>

              <button
                className="visitor-outline-button"
                onClick={() => navigate("Developers")}
              >
                Discover developers
              </button>

            </div>

          </div>

          <div className="visitor-hero-art">

            <div className="visitor-art-circle"></div>

            <div className="visitor-art-text">
              Dev<em>On</em>Deck
            </div>

          </div>

        </section>

        {/* STATS */}
        <section className="visitor-stat-grid">

          <article className="visitor-stat blue">
            <span>Recruitment</span>
            <h2>Explore</h2>
            <p>Discover available opportunities</p>
          </article>

          <article className="visitor-stat yellow">
            <span>Developer community</span>
            <h2>Discover</h2>
            <p>Explore skills and profiles</p>
          </article>

          <article className="visitor-stat white">
            <span>Organizations</span>
            <h2>Connect</h2>
            <p>Recruit technical talent</p>
          </article>

        </section>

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


<div className="visitor-job-grid">

  {loadingJobs ? (

    <p>Loading job offers...</p>

  ) : jobsError ? (

    <div className="visitor-no-jobs">
      <h3>Unable to load jobs</h3>
      <p>{jobsError}</p>
    </div>

  ) : filteredJobs.length > 0 ? (

    filteredJobs.map((job) => (

      <article
        className="visitor-job-card"
        key={job.id}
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
            {job.contract_type || "Non spécifié"}
          </span>

        </div>

        <p className="visitor-job-description">
          {job.description}
        </p>

        <div className="visitor-job-location">
          ⌖ {job.location}
        </div>

        <div className="visitor-job-skills">
          {(Array.isArray(job.required_skills)
          ? job.required_skills
          : typeof job.required_skills === "string"
          ? job.required_skills.split(",")
          : []
        )
        .filter(Boolean)
        .map((skill, index) => (
        <span key={index}>{skill.trim()}</span>
        ))}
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
      <h3>No jobs found</h3>
      <p>Try another search.</p>
    </div>

  )}

</div>


        </section>

        {/* DEVELOPERS */}
        <section
          className="visitor-section"
          id="visitor-developers"
        >

          <div className="visitor-section-heading">

            <div>
              <span className="visitor-eyebrow">
                DEVELOPER COMMUNITY
              </span>

              <h2>Discover developers</h2>

              <p className="visitor-section-description">
                Explore public profiles and technical skills.
                Full CVs and private information require an account.
              </p>

            </div>

          </div>

          <div className="visitor-search-box">

            <span className="visitor-search-icon">⌕</span>

            <input
              type="text"
              placeholder="Search developers or skills..."
              value={searchDevelopers}
              onChange={(e) => setSearchDevelopers(e.target.value)}
            />

            {searchDevelopers && (
              <button onClick={() => setSearchDevelopers("")}>
                Clear
              </button>
            )}

          </div>


<div className="visitor-developer-grid">

  {loadingDevelopers ? (

    <div className="visitor-no-jobs">
      <h3>Loading developers...</h3>
      <p>Please wait while we retrieve the profiles.</p>
    </div>

  ) : developersError ? (

    <div className="visitor-no-jobs">
      <h3>Unable to load developers</h3>
      <p>{developersError}</p>
      <button onClick={() => setDirectoryAttempt(attempt => attempt + 1)}>
        Try again
      </button>
    </div>

  ) : filteredDevelopers.length > 0 ? (

    filteredDevelopers.map((developer) => (

      <article
        className="visitor-developer-card"
        key={developer.id}
      >
        <div className="visitor-developer-header">
          <div className="visitor-developer-avatar">
            {developer.photo ? <img src={developer.photo} alt="" loading="lazy" /> : developer.initials}
          </div>
          <div className="visitor-developer-identity">
            <h3>{developer.name || "Developer"}</h3>
            {developer.name && <p>{developer.title}</p>}
            {developer.location && <p>{developer.location}</p>}
          </div>
        </div>

        {developer.bio?.trim() && <p className="visitor-developer-bio">{developer.bio}</p>}
        {developer.skills.length > 0 && (
          <div className="visitor-job-skills">
            {developer.skills.slice(0, 5).map(skill => <span key={skill}>{skill}</span>)}
            {developer.skills.length > 5 && <span>+{developer.skills.length - 5}</span>}
          </div>
        )}

        <button
          className="visitor-view-profile"
          onClick={() => setSelectedDeveloper(developer)}
        >
          View profile →
        </button>
      </article>

    ))

  ) : (

    <div className="visitor-no-jobs">
      <h3>No developers found</h3>
      <p>Try searching for another skill.</p>
    </div>

  )}

</div>
</section>

        {/* DEVELOPERS PROMO */}
        <section
          className="visitor-feature-grid"
          id="visitor-for-developers"
        >

          <article className="visitor-feature developer-feature">

            <span className="visitor-eyebrow">
              FOR DEVELOPERS
            </span>

            <h2>
              Showcase your
              <br />
              technical skills.
            </h2>

            <p>
              Create a profile, showcase your skills,
              explore opportunities and apply for jobs.
            </p>

            <button
              onClick={() => handleNavigation("Create developer account")}
            >
              Create developer account →
            </button>

          </article>

          {/* ORGANIZATIONS */}
          <article
            className="visitor-feature organization-feature"
            id="visitor-for-organizations"
          >

            <span className="visitor-eyebrow">
              FOR ORGANIZATIONS
            </span>

            <h2>
              Find the talent
              <br />
              you need.
            </h2>

            <p>
              Discover developers, access detailed profiles
              and recruit technical talent.
            </p>

            <button
              onClick={() => handleNavigation("Create organization account")}
            >
              Create organization account →
            </button>

          </article>

        </section>

        {/* ABOUT */}
        <section
          className="visitor-about-section"
          id="visitor-about"
        >

          <span className="visitor-eyebrow">
            ABOUT DEVONDECK
          </span>

          <h2>Where talent meets opportunity.</h2>

          <p>
            DevOnDeck is a recruitment platform designed to connect
            developers and organizations. Developers can showcase
            their skills and discover jobs, while organizations
            can explore talent and recruit suitable candidates.
          </p>

        </section>

        {/* FOOTER */}
        <footer className="visitor-footer">

          <Logo />

          <p>Connecting developers and organizations.</p>

          <span>© 2026 DevOnDeck</span>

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
              <span>⌖ {selectedJob.location || "Lieu non spécifié"}</span>
              <span>{selectedJob.contract_type || "Contrat non spécifié"}</span>
              <span>{selectedJob.work_mode || "Mode non spécifié"}</span>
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

           {selectedJob.required_skills && (
            <>
            <h2>Technologies</h2>
            <div className="visitor-job-skills">
              {(Array.isArray(selectedJob.required_skills)
              ? selectedJob.required_skills
              : selectedJob.required_skills.split(",")
            )
            .map(skill => skill.trim())
            .filter(Boolean)
            .map((skill, index) => (
            <span key={index}>{skill}</span>
            ))}
            </div>
            </>
          )}

            <div className="visitor-apply-box">

              <h3>Interested in this opportunity?</h3>

              <p>
                Sign in or create a developer account to apply.
              </p>

              <button
                className="visitor-apply-button"
                onClick={handleApply}
              >
                Apply now →
              </button>

            </div>

          </div>

        </div>

      )}

      {/* PUBLIC DEVELOPER PROFILE */}
      {selectedDeveloper && (

        <div
          className="visitor-modal-overlay"
          onClick={() => setSelectedDeveloper(null)}
        >

          <div
            className="visitor-job-modal"
            onClick={(e) => e.stopPropagation()}
          >

            <button
              className="visitor-modal-close"
              onClick={() => setSelectedDeveloper(null)}
            >
              ×
            </button>

            <div className="visitor-profile-heading">
              <span className="visitor-eyebrow">PUBLIC DEVELOPER PROFILE</span>
              {accountPath && (
                <button type="button" className="visitor-login-button" disabled={signingOut} onClick={logout}>
                  Sign out
                </button>
              )}
            </div>
            {logoutError && <p role="alert">{logoutError}</p>}

            <div className="visitor-modal-header">

              <div className="visitor-developer-avatar modal-avatar">
                {selectedDeveloper.photo ? <img src={selectedDeveloper.photo} alt="" /> : selectedDeveloper.initials}
              </div>

              <div>
                <h1>{selectedDeveloper.title}</h1>
                <p>{selectedDeveloper.name}</p>
              </div>

            </div>

            <div className="visitor-modal-meta">

              {selectedDeveloper.location && <span>⌖ {selectedDeveloper.location}</span>}

              <span>
                {selectedDeveloper.availability}
              </span>

            </div>

            <hr />

            <h2>Public introduction</h2>

            <p className="visitor-modal-description">
              {selectedDeveloper.bio}
            </p>

            <h2>Technical skills</h2>

            <div className="visitor-job-skills">

              {(selectedDeveloper.skills || []).map((skill) => (
                <span key={skill}>{skill}</span>
              ))}

            </div>

            {/* LOCKED INFORMATION */}
            <div className="visitor-locked-profile">

              <div className="visitor-lock-icon">
                ◈
              </div>

              <h2>Full profile access</h2>

              <p>
                The complete CV, detailed experience,
                contact information and additional profile
                information are available to registered users.
              </p>

              <button
                className="visitor-apply-button"
                onClick={handleFullProfile}
              >
                Access full profile →
              </button>

            </div>

          </div>

        </div>

      )}

    </div>
  );
}

export default Visitor;
