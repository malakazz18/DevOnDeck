import { useEffect, useState } from "react";
import Offre from "../Offre/Offre.jsx";
import FormulairePostuler from "../FormulairePostuler/FormulairePostuler.jsx";
import { getAllJobs, getMyApplications, applyToJob } from "../../../services/jobsApi.js";
import styles from "./Postuler.module.css";

const libellesStatut = { SENT: "Envoyée" };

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

  const dejaPostule = candidatures.map((c) => c.jobId);

  async function envoyer(lettre) {
    setErreur("");
    setMessage("");
    try {
      await applyToJob(offreChoisie.id, lettre);
      setMessage("Candidature envoyée pour « " + offreChoisie.title + " ».");
      setOffreChoisie(null);
      setCandidatures(await getMyApplications());
    } catch (e) {
      setOffreChoisie(null);
      setErreur(e.message);
    }
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  if (!offres && !erreur) return <p role="status">Chargement…</p>;

  return (
    <section className={styles.page}>
      <header className={styles.entete}>
        <span className={styles.surtitre}>Opportunités</span>
        <h1 className={styles.titre}>Offres d'<em>emploi</em></h1>
        <p className={styles.intro}>
          Consultez les offres publiées et postulez en quelques clics.
          Votre CV enregistré est envoyé avec votre candidature.
        </p>
      </header>

      {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
      {message && <p className={styles.succes} role="status">{message}</p>}

      {offres && offres.length === 0 && <p className={styles.vide}>Aucune offre disponible pour le moment.</p>}
      {offres && offres.length > 0 && (
        <p className={styles.compte}>
          {offres.length} offre{offres.length > 1 ? "s" : ""} disponible{offres.length > 1 ? "s" : ""}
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
            {dejaPostule.includes(offre.id)
              ? <button disabled>Déjà postulé</button>
              : <button onClick={() => setOffreChoisie(offre)}>Postuler</button>}
          </Offre>
        ))}
      </div>

      <h2 className={styles.sousTitre}>Mes candidatures</h2>
      {candidatures.length === 0 && <p className={styles.vide}>Vous n'avez pas encore postulé.</p>}
      <ul className={styles.candidatures}>
        {candidatures.map((c) => (
          <li key={c.id}>
            <div className={styles.candidature}>
              <strong>{c.jobTitle}</strong>
              <span>{c.companyName}</span>
            </div>
            <div className={styles.suivi}>
              <span className={styles.statut}>{libellesStatut[c.status] || c.status}</span>
              <small>{new Date(c.appliedAt).toLocaleDateString("fr-FR")}</small>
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