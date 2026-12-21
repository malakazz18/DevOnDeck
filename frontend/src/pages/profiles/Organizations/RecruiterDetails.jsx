
import { useEffect, useState } from "react";
import { Link, useParams } from "react-router-dom";
import { sessionRequest } from "../../../services/profileApi";
import "./RecruiterDetails.css";

export default function RecruiterDetails() {
  const { id } = useParams();

  const [company, setCompany] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    let active = true;

    async function loadCompany() {
      try {
        const response = await sessionRequest(`/recruiters/${id}`);

        if (!response.ok) {
          if (response.status === 404) {
            throw new Error("Organization not found.");
          }
          throw new Error("Unable to load organization details.");
        }

        const data = await response.json();

        if (active) setCompany(data);
      } catch (err) {
        if (active) setError(err.message);
      } finally {
        if (active) setLoading(false);
      }
    }

    loadCompany();

    return () => {
      active = false;
    };
  }, [id]);

  if (loading) return <p>Loading organization...</p>;

  if (error) {
    return (
      <section className="organization-details-page">
        <Link to="/developer-dashboard/organizations">
          ← Back to organizations
        </Link>
        <p role="alert">{error}</p>
      </section>
    );
  }

  if (!company) return null;

  const validWebsite = company.website &&
    /^https?:\/\//i.test(company.website);

  const jobs = Array.isArray(company.jobs) ? company.jobs : [];

  return (
    <section className="organization-details-page">
      <Link
        className="organization-back"
        to="/developer-dashboard/organizations"
      >
        ← Back to organizations
      </Link>

      <header className="organization-profile-header">
        <div className="organization-logo organization-large-logo">
          {company.companyName?.charAt(0).toUpperCase() || "O"}
        </div>

        <div>
          <span className="organization-eyebrow">ORGANIZATION PROFILE</span>
          <h1>{company.companyName}</h1>
          <p>{company.domain || "General domain"}</p>
          <p>{company.location || "Location not specified"}</p>
        </div>
      </header>

      <div className="organization-details-grid">
        <article className="organization-about">
          <h2>About the organization</h2>
          <p>
            {company.description || "No description available yet."}
          </p>

          {validWebsite && (
            <p className="organization-website">
              Website:{" "}
              <a href={company.website} target="_blank" rel="noreferrer">
                {company.website}
              </a>
            </p>
          )}
        </article>

        <aside className="organization-summary">
          <h2>Company information</h2>
          <p><strong>Domain:</strong> {company.domain || "Not specified"}</p>
          <p><strong>Location:</strong> {company.location || "Not specified"}</p>
          <p><strong>Website:</strong> {validWebsite ? "Available" : "Not provided"}</p>
        </aside>
      </div>

      <section className="organization-jobs">
        <div className="organization-jobs-heading">
          <h2>Job opportunities</h2>
          <span>{jobs.length} {jobs.length === 1 ? "offer" : "offers"}</span>
        </div>

        {jobs.length > 0 ? (
          <div className="organization-jobs-list">
            {jobs.map(job => (
              <article className="organization-job-card" key={job.id}>
                <div>
                  <h3>{job.title}</h3>
                  <p>{job.location || "Location not specified"}</p>
                  <p>
                    {job.contractType || "Contract not specified"}
                    {job.workMode ? ` · ${job.workMode}` : ""}
                  </p>
                  {job.description && <p>{job.description}</p>}
                  <Link to={`/developer-dashboard/jobs?job=${job.id}`}>View offer and skill match →</Link>
                </div>
                <span className="organization-job-date">
                  {job.postedAt
                    ? new Date(job.postedAt).toLocaleDateString()
                    : ""}
                </span>
              </article>
            ))}
          </div>
        ) : (
          <p className="organization-no-jobs">
            This organization has not published any job offers yet.
          </p>
        )}
      </section>
    </section>
  );
}
