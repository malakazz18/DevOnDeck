import { useEffect, useState } from "react";
import { Link, useSearchParams } from "react-router-dom";
import useJobMatches from "../../profiles/useJobMatches";
import Offre from "../Offre/Offre.jsx";
import FormulairePostuler from "../FormulairePostuler/FormulairePostuler.jsx";
import { getMyApplications, applyToJob, applyToOffer } from "../../../services/jobsApi.js";
import styles from "./Postuler.module.css";

const libellesStatut = { SENT: "Sent" };

// DEV-6: apply to job offers
// DEV-24: mobile version (one-column grid, full-screen form panel)
function Postuler({ skills }) {
  const [params] = useSearchParams();
  const selected = params.get("job");
  const { listings, error, explanation, warning } = useJobMatches(skills);
  const offres = selected ? listings?.filter(job => job.key === selected) : listings;
  const [candidatures, setCandidatures] = useState(null);
  const [offreChoisie, setOffreChoisie] = useState(null);
  const [erreur, setErreur] = useState("");
  const [message, setMessage] = useState("");

  useEffect(() => {
    let active = true;
    getMyApplications()
      .then(data => { if (active) setCandidatures(data); })
      .catch(e => { if (active) setErreur(e.message); });
    return () => { active = false; };
  }, []);

  const dejaPostule = new Set(candidatures?.map(c =>
    c.offerId != null ? "offer-" + c.offerId : "job-" + c.jobId));

  async function envoyer(lettre) {
    setErreur("");
    setMessage("");
    const apply = offreChoisie.source === "offer" ? applyToOffer : applyToJob;
    const candidature = await apply(offreChoisie.id, lettre);
    setCandidatures(previous => [candidature, ...(previous || [])]);
    setMessage("Application sent for “" + offreChoisie.title + "”.");
    setOffreChoisie(null);
    // On phones the page is long: scroll up to see the confirmation
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  if (error) return <p role="alert">{error}</p>;
  if (!offres) return <p role="status">Loading…</p>;

  return (
    <section className={styles.page}>
      <header className={styles.entete}>
        {selected ? <Link className={styles.back} to="/developer-dashboard/jobs">← All offers</Link>
          : <span className={styles.surtitre}>Opportunities</span>}
        <h1 className={styles.titre}>{selected ? "Job offer" : "Discover jobs"}</h1>
        <p className={styles.intro}>{explanation}</p>
        {warning && <p role="status">{warning}</p>}
      </header>

      {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
      {message && <p className={styles.succes} role="status">{message}</p>}

      {offres.length === 0 && (
        <p className={styles.vide}>{selected ? "This offer is no longer available." : "No offers available at the moment."}</p>
      )}
      {!selected && offres.length > 0 && (
        <p className={styles.compte}>
          {offres.length} offer{offres.length > 1 ? "s" : ""} available
        </p>
      )}

      <div className={selected ? styles.detail : styles.offres}>
        {offres.map((offre) => {
          const recruiterUserId = offre.source === "offer" ? offre.recruiterId : offre.recruiterUserId;
          return (
            <Offre
              key={offre.key}
              titre={offre.title}
              entreprise={offre.companyName}
              lieu={offre.location}
              contrat={offre.contractType}
              mode={offre.workMode}
              match={offre}
              detail={Boolean(selected)}
              description={offre.description}
            >
              {dejaPostule.has(offre.key) ? (
                <button disabled>Already applied</button>
              ) : (
                <button disabled={!candidatures && !erreur} onClick={() => setOffreChoisie(offre)}>Apply</button>
              )}
              {recruiterUserId && (
                <Link className={styles.contact} to="/developer-dashboard/messages"
                  state={{ contactId: recruiterUserId }}>Message recruiter →</Link>
              )}
            </Offre>
          );
        })}
      </div>

      {offreChoisie && (
        <FormulairePostuler
          offre={offreChoisie}
          onEnvoyer={envoyer}
          onAnnuler={() => setOffreChoisie(null)}
        />
      )}
    </section>
  );
}

export function MyApplications() {
  const [candidatures, setCandidatures] = useState(null);
  const [erreur, setErreur] = useState("");

  useEffect(() => {
    let active = true;
    getMyApplications()
      .then(data => { if (active) setCandidatures(data); })
      .catch(error => { if (active) setErreur(error.message); });
    return () => { active = false; };
  }, []);

  if (erreur) return <p className={styles.erreur} role="alert">{erreur}</p>;
  if (!candidatures) return <p role="status">Loading…</p>;

  return (
    <section className={styles.page}>
      <header className={styles.entete}>
        <h1 className={styles.titre}>My applications</h1>
      </header>
      {candidatures.length === 0 && (
        <p className={styles.vide}>You haven't applied yet.</p>
      )}
      <ul className={styles.candidatures}>
        {candidatures.map((c) => (
          <li key={c.id}>
            <div className={styles.candidature}>
              <strong>{c.jobTitle}</strong>
              <span>{c.companyName}</span>
            </div>
            <div className={styles.suivi}>
              <span className={styles.statut}>{libellesStatut[c.status] || c.status}</span>
              <small>{new Date(c.appliedAt).toLocaleDateString("en-GB")}</small>
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}

export default Postuler;
