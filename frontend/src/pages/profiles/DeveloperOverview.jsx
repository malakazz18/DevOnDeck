import { RecentMessages } from "./Messages";

function Tags({ items }) {
  return <div className="tags">{items.map(tag => <span key={tag} className="tag-skill">{tag}</span>)}</div>;
}

export default function DeveloperOverview({ user, today, skills, score, edit, go, page, activity }) {
  const entries = kind => activity.entries.filter(entry => entry.kind === kind);
  const jobs = entries("MATCHING_JOB");
  const applications = entries("APPLICATION");
  const stats = [["Profile views", activity.profileViews], ["Matching jobs", jobs.length], ["Applications", applications.length], ["Interviews", entries("INTERVIEW").length]];
  function rows(items, empty) {
    if (!items.length) return <p className="activity-empty">{empty}</p>;
    return items.map(item => <article className="activity-row" key={item.id}><h3>{item.title}</h3>{item.detail && <p>{item.detail}</p>}</article>);
  }
  return <div className="overview" data-section={page}>
    <header className="dash-head">
      <div><p className="auth-kicker">{today}</p><h1>Hello, <em>{user.firstName || "developer"}.</em></h1>
        <p className="dash-lede">Manage your profile, CV and job activity.</p></div>
      <div className="dash-actions">
        <button className="btn btn-outline btn-small" onClick={edit}>Edit my profile</button>
        <button className="btn btn-primary btn-small" onClick={() => go("Jobs")}>View jobs →</button>
      </div>
    </header>
    <div className="stats">{stats.map(([title, value]) =>
      <div key={title} className="stat"><div className="stat-label">{title}</div><div className="stat-value">{value}</div>
        </div>)}</div>
    <div className="dash-grid">
      <div className="stack">
        <section className="card jobs">
          <div className="card-head"><div><span className="card-kicker">Selected for you</span><h2>Recommended jobs</h2></div>
            <button className="text-link" onClick={() => go("Jobs")}>View all →</button></div>
          {rows(jobs, "No matching jobs yet.")}
        </section>
        <section className="card applications">
          <div className="card-head"><div><span className="card-kicker">Tracking</span><h2>Your applications</h2></div></div>
          {rows(applications, "No applications yet.")}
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
