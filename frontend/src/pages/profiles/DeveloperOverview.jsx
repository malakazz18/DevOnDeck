import { Link } from "react-router-dom";
import { RecentMessages } from "./Messages";
import useJobMatches from "./useJobMatches";

function Tags({ items }) {
  return <div className="tags">{items.map(tag => <span key={tag} className="tag-skill">{tag}</span>)}</div>;
}

export default function DeveloperOverview({ user, today, skills, score, edit, go, page, activity, applications }) {
  const { listings, error, warning, explanation } = useJobMatches(skills);
  const jobs = listings?.filter(job => job.percent > 0);
  const stats = [["Profile views", activity.profileViews], ["Matching jobs", jobs?.length ?? "—"],
    ["Applications", applications.data?.length ?? "—"],
    ["Accepted", applications.data?.filter(item => item.status === "ACCEPTED").length ?? "—"]];
  return <div className="overview" data-section={page}>
    <header className="dash-head">
      <div><p className="auth-kicker">{today}</p><h1>Hello, <em>{user.firstName || "developer"}.</em></h1>
        <p className="dash-lede">Manage your profile, CV and job activity.</p></div>
      <div className="dash-actions">
        <button className="btn btn-outline btn-small" onClick={edit}>Edit my profile</button>
        <button className="btn btn-primary btn-small" onClick={() => go("Discover jobs")}>Discover jobs →</button>
      </div>
    </header>
    <div className="stats">{stats.map(([title, value]) =>
      <div key={title} className="stat"><div className="stat-label">{title}</div><div className="stat-value" aria-live={title === "Profile views" ? "polite" : undefined}>{value}</div>
        </div>)}</div>
    <div className="dash-grid">
      <div className="stack">
        <section className="card jobs">
          <div className="card-head"><div><span className="card-kicker">Selected for you</span><h2>Recommended jobs</h2></div>
            <button className="text-link" onClick={() => go("Discover jobs")}>View all →</button></div>
          {error && <p role="alert">{error}</p>}
          {warning && <p role="status">{warning}</p>}
          {!error && !jobs && <p role="status">Finding matches…</p>}
          {jobs && <p className="match-caption">{explanation}</p>}
          {jobs?.length === 0 && <p className="activity-empty">No matching jobs yet.</p>}
          {jobs?.slice(0, 3).map(job =>
            <Link key={job.key} className="job" to={"/developer-dashboard/jobs?job=" + job.key}>
              <span className="job-logo" aria-hidden="true">{job.companyName?.[0]}</span>
              <div>
                <h3 className="job-title">{job.title}</h3>
                <p className="job-meta">{[job.companyName, job.location, job.contractType].filter(Boolean).join(" · ")}</p>
                <Tags items={job.matched} />
              </div>
              <div className="job-right">
                <span className="match" data-complete={!job.missing.length}>{job.percent}% match</span>
                <span className="text-link">View offer →</span>
              </div>
            </Link>)}
        </section>
        <section className="card applications">
          <div className="card-head"><div><span className="card-kicker">Tracking</span><h2>My applications</h2></div>
            <button className="text-link" onClick={() => go("My applications")}>View all →</button></div>
          {applications.error && <p role="alert">{applications.error}</p>}
          {!applications.data && !applications.error && <p role="status">Loading applications…</p>}
          {applications.data?.length === 0 && <p className="activity-empty">No applications yet.</p>}
          {applications.data?.slice(0, 3).map(item =>
            <article className="activity-row" key={item.id}>
              <h3>{item.jobTitle}</h3><p>{item.companyName} · {item.status}</p>
            </article>)}
        </section>
        {page === "Overview" && <section className="card"><div className="card-head"><h2>My CV</h2><button className="text-link" onClick={() => go("My CV")}>Write or import CV →</button></div></section>}
      </div>
      <div className="stack stack--right">
        <aside className="signal"><span className="signal-label">Profile strength</span>
          <div className="signal-score">{score}<small> / 100</small></div>
          <p>{score === 100 ? "Your profile includes all five sections." : "Add your biography, skills and experience so recruiters can get to know you."}</p>
          <Tags items={skills.length > 4 ? [...skills.slice(0,3), "+" + (skills.length - 3)] : skills}/>
          <button className="btn btn-small" onClick={edit}>Complete my profile →</button>
        </aside>
        <section className="card messages"><div className="card-head"><div><span className="card-kicker">Inbox</span><h2>Recent messages</h2></div>
          <button className="text-link" onClick={() => go("Messages")}>View all</button></div>
          <RecentMessages/>
        </section>
      </div>
    </div>
  </div>;
}
