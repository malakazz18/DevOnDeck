
import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { recruiterDashboardRequest } from "../../services/profileApi";
import "./recruiter-dashboard.css";

export default function RecruiterOverview({ user }) {
  const navigate = useNavigate();

  const [dashboard, setDashboard] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    let active = true;

    async function loadDashboard() {
      try {
        const data = await recruiterDashboardRequest();

        if (active) {
          setDashboard(data);
        }
      } catch (err) {
        if (active) {
          setError(err.message);
        }
      } finally {
        if (active) {
          setLoading(false);
        }
      }
    }

    loadDashboard();

    return () => {
      active = false;
    };
  }, []);

  if (loading) {
    return <div className="dashboard-loading">Loading dashboard...</div>;
  }

  if (error) {
    return <div className="dashboard-error">{error}</div>;
  }

  const stats = [
    {
      label: "Active Jobs",
      value: dashboard.activeJobs,
      style: "blue"
    },
    {
      label: "Total Applications",
      value: dashboard.totalApplications,
      style: "yellow"
    },
    {
      label: "In Progress",
      value: dashboard.inProgress,
      style: "white"
    },
    {
      label: "Company",
      value: dashboard.companyName || "Not specified",
      style: "white"
    }
  ];

  const recentApplications = dashboard.recentApplications || [];

  return (
    <div className="recruiter-dashboard">

      {/* HEADER */}
      <header className="recruiter-heading">
        <div>
          <span className="dashboard-date">
            ORGANIZATION / OVERVIEW
          </span>

          <h1>
            Good morning,{" "}
            <em>{user.firstName || "Recruiter"}.</em>
          </h1>

          <p>
            Here is an overview of your recruitment activity.
          </p>
        </div>

        <div className="dashboard-actions">
          <button
            className="btn-secondary"
            onClick={() =>
              navigate("/recruiter-dashboard/developers")
            }
          >
            Search Talent
          </button>

          <button
            className="btn-primary"
            onClick={() =>
              navigate("/recruiter-dashboard/jobs")
            }
          >
            Publish a Job +
          </button>
        </div>
      </header>

      {/* STATISTICS */}
      <section className="recruiter-stats">
        {stats.map((stat) => (
          <article
            className={`recruiter-stat ${stat.style}`}
            key={stat.label}
          >
            <span>{stat.label}</span>
            <strong>{stat.value}</strong>
          </article>
        ))}
      </section>

      {/* DASHBOARD CONTENT */}
      <div className="recruiter-grid">

        <div className="recruiter-main-column">

          {/* RECENT APPLICATIONS */}
          <section className="recruiter-panel">
            <div className="panel-heading">
              <div>
                <span className="panel-eyebrow">
                  RECRUITMENT ACTIVITY
                </span>
                <h2>Recent Applications</h2>
              </div>

              <button
                className="panel-link"
                onClick={() =>
                  navigate("/recruiter-dashboard/applications")
                }
              >
                Manage All →
              </button>
            </div>

            {recentApplications.length === 0 ? (
              <p className="empty-message">
                No applications received yet.
              </p>
            ) : (
              recentApplications.map((application) => (
                <article
                  className="candidate-row"
                  key={application.id}
                >
                  <div className="candidate-avatar">
                    {application.firstName?.[0] || "?"}
                    {application.lastName?.[0] || ""}
                  </div>

                  <div className="candidate-info">
                    <strong>
                      {application.firstName}{" "}
                      {application.lastName}
                    </strong>

                    <span>{application.jobTitle}</span>
                  </div>

                  <span className="application-status">
                    {application.status}
                  </span>
                </article>
              ))
            )}
          </section>

          {/* RECRUITMENT OVERVIEW */}
          <section className="recruiter-panel">
            <div className="panel-heading">
              <div>
                <span className="panel-eyebrow">
                  YOUR PERFORMANCE
                </span>
                <h2>Recruitment Overview</h2>
              </div>
            </div>

            <div className="overview-metric">
              <span>Total Applications</span>
              <strong>{dashboard.totalApplications}</strong>
            </div>

            <div className="overview-metric">
              <span>Applications In Progress</span>
              <strong>{dashboard.inProgress}</strong>
            </div>

            <div className="overview-metric">
              <span>Active Job Listings</span>
              <strong>{dashboard.activeJobs}</strong>
            </div>
          </section>

        </div>

        {/* RIGHT COLUMN */}
        <aside className="recruiter-side-column">

          <section className="recruiter-panel">
            <span className="panel-eyebrow">
              RECRUITMENT HEALTH
            </span>

            <h2>Application Overview</h2>

            <div className="funnel-item">
              <span>All Applications</span>
              <strong>{dashboard.totalApplications}</strong>

              <div className="funnel-track">
                <div style={{ width: "100%" }} />
              </div>
            </div>

            <div className="funnel-item">
              <span>In Progress</span>
              <strong>{dashboard.inProgress}</strong>

              <div className="funnel-track">
                <div
                  style={{
                    width: `${
                      dashboard.totalApplications
                        ? dashboard.inProgress /
                          dashboard.totalApplications * 100
                        : 0
                    }%`
                  }}
                />
              </div>
            </div>

            <p className="funnel-note">
              Application statistics are based on your
              organization's job listings.
            </p>
          </section>

          <section className="recruiter-panel">
            <span className="panel-eyebrow">
              QUICK ACCESS
            </span>

            <h2>Manage Your Workspace</h2>

            <button
              className="quick-action"
              onClick={() =>
                navigate("/recruiter-dashboard/profile")
              }
            >
              Company Profile →
            </button>

            <button
              className="quick-action"
              onClick={() =>
                navigate("/recruiter-dashboard/developers")
              }
            >
              Find Developers →
            </button>

            <button
              className="quick-action"
              onClick={() =>
                navigate("/recruiter-dashboard/messages")
              }
            >
              Messages →
            </button>
          </section>

        </aside>
      </div>
    </div>
  );
}
