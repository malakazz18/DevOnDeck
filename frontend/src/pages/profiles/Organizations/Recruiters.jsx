
import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { sessionRequest } from "../../../services/profileApi";
import "./Recruiters.css";

export default function Recruiters() {
  const [companies, setCompanies] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [query, setQuery] = useState("");
  const [domain, setDomain] = useState("");

  useEffect(() => {
    let active = true;

    async function loadCompanies() {
      try {
        const response = await sessionRequest("/recruiters");

        if (!response.ok) {
          throw new Error("Unable to load organizations. Please try again.");
        }

        const data = await response.json();

        if (active) {
          setCompanies(Array.isArray(data) ? data : []);
        }
      } catch (err) {
        if (active) setError(err.message);
      } finally {
        if (active) setLoading(false);
      }
    }

    loadCompanies();

    return () => {
      active = false;
    };
  }, []);

  const domains = [...new Set(
    companies.map(company => company.domain).filter(Boolean)
  )];

  const results = companies.filter(company => {
    const text = [
      company.companyName,
      company.domain,
      company.location,
      company.description
    ].join(" ").toLowerCase();

    return text.includes(query.trim().toLowerCase()) &&
      (!domain || company.domain === domain);
  });

  if (loading) return <p>Loading organizations...</p>;
  if (error) return <p role="alert">{error}</p>;

  return (
    <section className="organizations-page">
      <div className="organizations-heading">
        <span>DISCOVER COMPANIES</span>
        <h1>Explore organizations</h1>
        <p>Discover companies, their activities and career opportunities.</p>
      </div>

      <div className="organizations-filters">
        <input
          type="search"
          aria-label="Search organizations"
          placeholder="Search by company, domain or location..."
          value={query}
          onChange={e => setQuery(e.target.value)}
        />

        <select aria-label="Filter by domain" value={domain} onChange={e => setDomain(e.target.value)}>
          <option value="">All domains</option>
          {domains.map(item => (
            <option key={item} value={item}>{item}</option>
          ))}
        </select>
      </div>

      <p className="organizations-count" role="status">
        {results.length} {results.length === 1 ? "organization" : "organizations"} found
      </p>

      <div className="organizations-grid">
        {results.map(company => (
          <article className="organization-card" key={company.id}>
            <div className="organization-logo">
              {company.companyName?.charAt(0).toUpperCase() || "O"}
            </div>

            <h2>{company.companyName}</h2>
            <p className="organization-domain">
              {company.domain || "General"}
            </p>
            <p className="organization-location">
              {company.location || "Location not specified"}
            </p>
            <p className="organization-description">
              {company.description || "No description available."}
            </p>

            <Link to={`/developer-dashboard/organizations/${company.id}`}>
              View organization →
            </Link>
          </article>
        ))}
      </div>

      {results.length === 0 && (
        <p className="organizations-empty">
          No organizations match your search.
        </p>
      )}
    </section>
  );
}
