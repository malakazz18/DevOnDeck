
import { useEffect, useRef, useState } from "react";
import "./RecruiterApplications.css";
import {
  profileRequest,
  sessionRequest
} from "../../services/profileApi";

const API = "/recruiter/applications";

const STATUS_LABELS = {
  SENT: "Pending",
  ACCEPTED: "Accepted",
  REJECTED: "Rejected",
};

export default function RecruiterApplications() {

  const [applications, setApplications] = useState([]);
  const [selected, setSelected] = useState(null);
  const [filter, setFilter] = useState("ALL");
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);
  const [revision, setRevision] = useState(0);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const statusSectionRef = useRef(null);

  useEffect(() => {
    if (selected) {
      statusSectionRef.current?.scrollIntoView({
        behavior: "smooth",
        block: "start",
      });
    }
  }, [selected]);

  // Récupérer les candidatures depuis le backend
  function reloadApplications() {
    setLoading(true);
    setError("");
    setRevision(value => value + 1);
  }

  useEffect(() => {
    let active = true;
    profileRequest(API)
      .then(data => { if (active) setApplications(data); })
      .catch(err => { if (active) setError(err.message); })
      .finally(() => { if (active) setLoading(false); });
    return () => { active = false; };
  }, [revision]);

  // Consulter les détails d'une candidature
  async function viewApplication(id) {
    setBusy(true);
    setError("");
    setMessage("");
    setSelected(null);

    try {
      const data = await profileRequest(`${API}/${id}`);
      setSelected(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  }

  // Modifier le statut
  async function updateStatus(id, status) {
    setBusy(true);
    setError("");
    setMessage("");

    try {
      const updated = await profileRequest(
        `${API}/${id}/status`,
        "PATCH",
        { status }
      );

      setApplications(previous =>
        previous.map(application =>
          application.id === id ? updated : application
        )
      );

      setSelected(previous =>
        previous?.application.id === id
          ? { ...previous, application: updated }
          : previous
      );

      setMessage("Application status updated successfully.");

    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  }

  // Télécharger le CV du candidat
  async function downloadCV(id, filename) {
    setBusy(true);
    setError("");
    setMessage("");

    try {
      const response = await sessionRequest(
        `${API}/${id}/cv`
      );

      if (response.status === 401) {
        window.location.replace("/signin");
        return;
      }

      if (response.status === 403) {
        setError("You do not have permission to download this CV.");
        return;
      }

      if (response.status === 404) {
        setError("The candidate CV was not found.");
        return;
      }

      if (!response.ok) {
        setError("Unable to download the candidate CV.");
        return;
      }

      const blob = await response.blob();

      const url = window.URL.createObjectURL(blob);

      const link = document.createElement("a");

      link.href = url;
      link.download = filename || "candidate-cv";

      document.body.appendChild(link);

      link.click();

      link.remove();

      setTimeout(() => {
        window.URL.revokeObjectURL(url);
      }, 1000);

      setMessage("CV download started successfully.");

    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  }

  // Calcul des statistiques
  const pending = applications.filter(
    a => a.status === "SENT"
  ).length;

  const accepted = applications.filter(
    a => a.status === "ACCEPTED"
  ).length;

  const rejected = applications.filter(
    a => a.status === "REJECTED"
  ).length;

  // Recherche et filtrage
  const filteredApplications = applications.filter(a => {

    const text = [
      a.firstName,
      a.lastName,
      a.jobTitle
    ].join(" ").toLowerCase();

    return (
      (filter === "ALL" || a.status === filter) &&
      text.includes(search.trim().toLowerCase())
    );
  });

  // Formatage de la date
  function formatDate(date) {
    return date
      ? new Date(date).toLocaleDateString("en-GB")
      : "—";
  }

  return (
    <section className="recruiter-applications">

      {/* En-tête */}
      <header className="applications-heading">

        <p>ORGANIZATION / APPLICATIONS</p>

        <h1>Manage Applications</h1>

        <p>
          Review candidates and manage your recruitment process.
        </p>

      </header>

      {/* Statistiques */}
      <div className="applications-stats">

        <div className="application-stat total">
          <span>Total Applications</span>
          <h2>{applications.length}</h2>
        </div>

        <div className="application-stat pending">
          <span>Pending</span>
          <h2>{pending}</h2>
        </div>

        <div className="application-stat accepted">
          <span>Accepted</span>
          <h2>{accepted}</h2>
        </div>

        <div className="application-stat rejected">
          <span>Rejected</span>
          <h2>{rejected}</h2>
        </div>

      </div>

      {/* Recherche et filtres */}
      <div className="applications-filters">

        <input
          type="search"
          placeholder="Search candidates or job titles..."
          aria-label="Search applications"
          value={search}
          onChange={e => setSearch(e.target.value)}
        />

        <select
          aria-label="Filter by status"
          value={filter}
          onChange={e => setFilter(e.target.value)}
        >
          <option value="ALL">All statuses</option>
          <option value="SENT">Pending</option>
          <option value="ACCEPTED">Accepted</option>
          <option value="REJECTED">Rejected</option>
        </select>

        <button
          onClick={reloadApplications}
          disabled={loading || busy}
        >
          Refresh
        </button>

      </div>

      {/* Message d'erreur */}
      {error && (
        <p className="applications-error" role="alert">
          {error}
        </p>
      )}

      {/* Message de confirmation */}
      {message && (
        <p className="applications-success" role="status">
          {message}
        </p>
      )}

      {/* Liste des candidatures */}
      <div className="applications-list">

        {loading ? (

          <p role="status">Loading applications...</p>

        ) : filteredApplications.length === 0 ? (

          <div className="applications-empty">

            <h2>No applications found</h2>

            <p>
              {applications.length === 0
                ? "You have not received any applications yet."
                : "No applications match your search."}
            </p>

          </div>

        ) : (

          filteredApplications.map(application => (

            <article
              className="application-card"
              key={application.id}
            >

              <div className="application-avatar">
                {application.firstName?.[0]}
                {application.lastName?.[0]}
              </div>

              <div className="application-info">

                <h3>
                  {application.firstName} {application.lastName}
                </h3>

                <p>{application.jobTitle}</p>

                <small>
                  Applied on {formatDate(application.appliedAt)}
                </small>

              </div>

              <span
                className={`application-status ${application.status.toLowerCase()}`}
              >
                {STATUS_LABELS[application.status] || application.status}
              </span>

              <button
                disabled={busy || loading}
                onClick={() => viewApplication(application.id)}
              >
                View application
              </button>

            </article>

          ))

        )}

      </div>

      {/* Détails de la candidature */}
      {selected && (

        <article className="application-details">

          <div className="application-details-header">

            <h2>Application Details</h2>

            <button
              disabled={busy}
              onClick={() => setSelected(null)}
            >
              Close
            </button>

          </div>

          {/* Informations du candidat */}
          <h3>
            {selected.application.firstName}{" "}
            {selected.application.lastName}
          </h3>

          <p>
            <strong>Position:</strong>{" "}
            {selected.application.jobTitle}
          </p>

          <p>
            <strong>Email:</strong>{" "}
            {selected.email || "Not provided"}
          </p>

          <p>
            <strong>Phone:</strong>{" "}
            {selected.phone || "Not provided"}
          </p>

          <p>
            <strong>Status:</strong>{" "}
            <span
              className={`application-status ${selected.application.status.toLowerCase()}`}
            >
              {STATUS_LABELS[selected.application.status]
                || selected.application.status}
            </span>
          </p>

          {/* Lettre de motivation */}
          <h3>Cover Letter</h3>

          <p>
            {selected.coverLetter || "No cover letter provided."}
          </p>

          {/* CV du candidat */}
          <h3>Candidate CV</h3>

          {selected.cv ? (

            <div className="application-cv">

              <h4>Professional Summary</h4>
              <p>{selected.cv.summary || "Not provided"}</p>

              <h4>Skills</h4>
              <p>{selected.cv.skills || "Not provided"}</p>

              <h4>Experience</h4>
              <p>{selected.cv.experience || "Not provided"}</p>

              <h4>Education</h4>
              <p>{selected.cv.education || "Not provided"}</p>

              {/* Éléments supplémentaires du CV */}
              {selected.cv.entries?.map((entry, index) => (

                <div key={index}>

                  <h4>{entry.title}</h4>

                  <p>
                    {entry.category} — {entry.organization}
                  </p>

                  <p>{entry.description}</p>

                </div>

              ))}

              {/* Téléchargement du fichier CV */}
              {selected.cv.hasDocument && (

                <div className="application-cv-download">

                  <p>
                    <strong>Attached CV:</strong>{" "}
                    {selected.cv.filename || "CV"}
                  </p>

                  <button
                    className="download-cv-button"
                    disabled={busy}
                    onClick={() =>
                      downloadCV(
                        selected.application.id,
                        selected.cv.filename
                      )
                    }
                  >
                    Download CV
                  </button>

                </div>

              )}

            </div>

          ) : (

            <p>No CV available.</p>

          )}

          {/* Modification du statut */}
          <h3 ref={statusSectionRef}>Update Application Status</h3>

          {selected.application.status !== "ACCEPTED" && (
          <div className="application-actions">

            <button
              className="accept-button"
              disabled={
                busy ||
                loading ||
                selected.application.status === "ACCEPTED"
              }
              onClick={() =>
                updateStatus(
                  selected.application.id,
                  "ACCEPTED"
                )
              }
            >
              Accept
            </button>

            <button
              className="reject-button"
              disabled={
                busy ||
                loading ||
                selected.application.status === "REJECTED"
              }
              onClick={() =>
                updateStatus(
                  selected.application.id,
                  "REJECTED"
                )
              }
            >
              Reject
            </button>

            <button
              className="pending-button"
              disabled={
                busy ||
                loading ||
                selected.application.status === "SENT"
              }
              onClick={() =>
                updateStatus(
                  selected.application.id,
                  "SENT"
                )
              }
            >
              Set as pending
            </button>

          </div>
          )}

          {/* Feedback visible dans les détails */}
          {busy && (
            <p role="status">Processing your request...</p>
          )}

          {error && (
            <p className="applications-error" role="alert">
              {error}
            </p>
          )}

          {message && (
            <p className="applications-success" role="status">
              {message}
            </p>
          )}

        </article>

      )}

    </section>
  );
}
