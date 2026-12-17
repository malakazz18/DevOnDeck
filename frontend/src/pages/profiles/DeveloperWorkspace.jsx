import Logo from "../../components/Logo";

import { Link } from "react-router-dom";
import "./developer-workspace.css";

export default function DeveloperWorkspace({ user, photo, page, go, edit, logout, children }) {
  const initials = [user.firstName, user.lastName]
    .map(name => name?.[0])
    .join("")
    .toUpperCase();

  const avatar = photo ? <img src={photo} alt="" /> : initials;

  function nav(label) {
    return <button
      className={"nav-item" + (page === label ? " active" : "")}
      aria-current={page === label ? "page" : undefined}
      onClick={() => go(label)}
    >
      {label}
    </button>;
  }

  return <div className="dev-workspace">
    <div className="app">
      <aside className="sidebar">
        <div className="sidebar-top"><Logo /></div>

        <div className="workspace">
          <span className="workspace-avatar">{avatar}</span>
          <span className="workspace-copy">
            <strong>Personal workspace</strong>
            <span>Developer account</span>
          </span>
        </div>

        <nav className="app-nav" aria-label="Workspace navigation">
          <span className="nav-label">Workspace</span>
          {nav("Overview")}
          {nav("Discover jobs")}
          {nav("My applications")}
          {nav("Messages")}
          {nav("Developers")}
          {nav("Organizations")}

          <span className="nav-label">Account</span>
          {nav("My profile")}
          {nav("My CV")}
          {nav("Notifications")}
          {nav("Add complaint")}
          <Link className="nav-item" to="/">Home</Link>
        </nav>

        <div className="side-promo">
          <strong>Your developer profile.</strong>
          <p>Show recruiters your skills and experience.</p>
          <button onClick={edit}>Complete my profile</button>
        </div>

        <div className="side-user">
          <span className="avatar">{avatar}</span>
          <span className="side-user-copy">
            <strong>{user.firstName} {user.lastName}</strong>
            <span>Developer</span>
          </span>
        </div>
      </aside>

      <div className="app-main">
        <header className="topbar">
          <div className="topbar-left">
            <div className="mobile-brand"><Logo /></div>
            <span className="crumb">
              Developer workspace　/　<strong>{page}</strong>
            </span>
          </div>

          <div className="topbar-right">
            <div className="view-switch">
              <button className="active" onClick={() => go("Overview")}>Developer</button>
              <button disabled title="Recruiter account required">Organization</button>
            </div>

            <button className="bell" onClick={() => go("Notifications")} aria-label="Notifications">●</button>
            <button className="avatar top-avatar" onClick={() => go("My profile")} aria-label="My profile">{avatar}</button>
            <button type="button" className="logout" onClick={logout}>Sign out</button>
          </div>
        </header>

        <nav className="mobile-workspace-nav" aria-label="Workspace pages">
          <Link to="/">Home</Link>
          <label>
            Workspace
            <select value={page} onChange={e => go(e.target.value)}>
              {[
                "Overview",
                "Discover jobs",
                "My applications",
                "Messages",
                "Developers",
                "Organizations",
                "My profile",
                "My CV",
                "Notifications",
                "Add complaint",
              ].map(label => <option key={label}>{label}</option>)}
            </select>
          </label>
        </nav>

        <main className="content">
          {page !== "Overview" &&
            <p className="profile-controls">
              <button onClick={() => go("Overview")}>← Overview</button>
            </p>
          }
          {children}
        </main>
      </div>
    </div>
  </div>;
}
