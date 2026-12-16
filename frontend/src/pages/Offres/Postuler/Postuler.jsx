import { useEffect, useState } from "react";
import Offre from "../Offre/Offre.jsx";
import FormulairePostuler from "../FormulairePostuler/FormulairePostuler.jsx";
import { getAllJobs, getMyApplications, applyToJob } from "../../../services/jobsApi.js";
import styles from "./Postuler.module.css";

const libellesStatut = { SENT: "Sent" };

// DEV-6: apply to job offers
// DEV-24: mobile version (one-column grid, full-screen form panel)
function Postuler() {
  const [offres, setOffres] = useState(null);
  const [candidatures, setCandidatures] = useState([]);
  const [offreChoisie, setOffreChoisie] = useState(null);
  const [erreur, setErreur] = useState("");
  const [message, setMessage] = useState("");

  useEffect(() => {
    Promise.all([getAllJobs(), getMyApplications()])
      .then(([listeOffres, listeCandidatures]) => {
        setOffres(listeOffres);
        setCandidatures(listeCandidatures);
      })
      .catch((e) => setErreur(e.message));
  }, []);

  // ids of the offers I already applied to
  const dejaPostule = candidatures.map((c) => c.jobId);

  async function envoyer(lettre) {
    setErreur("");
    setMessage("");
    try {
      await applyToJob(offreChoisie.id, lettre);
      setMessage("Application sent for “" + offreChoisie.title + "”.");
      setOffreChoisie(null);
      setCandidatures(await getMyApplications());
    } catch (e) {
      setOffreChoisie(null);
      setErreur(e.message);
    }
    // On phones the page is long: scroll up to see the confirmation
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  if (!offres && !erreur) return <p role="status">Loading…</p>;

  return (
    <section className={styles.page}>
      <header className={styles.entete}>
        <span className={styles.surtitre}>Opportunities</span>
        <h1 className={styles.titre}>Job offers</h1>
        <p className={styles.intro}>
          Browse the published offers and apply in a few clicks.
          Your saved CV is sent with your application.
        </p>
      </header>

      {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
      {message && <p className={styles.succes} role="status">{message}</p>}

      {offres && offres.length === 0 && (
        <p className={styles.vide}>No offers available at the moment.</p>
      )}
      {offres && offres.length > 0 && (
        <p className={styles.compte}>
          {offres.length} offer{offres.length > 1 ? "s" : ""} available
        </p>
      )}

      <div className={styles.offres}>
        {(offres || []).map((offre) => (
          <Offre
            key={offre.id}
            titre={offre.title}
            entreprise={offre.companyName}
            lieu={offre.location}
            contrat={offre.contractType}
            mode={offre.workMode}
            competences={offre.requiredSkills}
            description={offre.description}
          >
            {dejaPostule.includes(offre.id) ? (
              <button disabled>Already applied</button>
            ) : (
              <button onClick={() => setOffreChoisie(offre)}>Apply</button>
            )}
          </Offre>
        ))}
      </div>

      <h2 className={styles.sousTitre}>My applications</h2>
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

export default Postuler;