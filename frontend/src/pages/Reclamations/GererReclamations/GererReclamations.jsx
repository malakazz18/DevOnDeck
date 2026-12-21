import Logo from "../../../components/Logo";
import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import Reclamation from "../Reclamation/Reclamation.jsx";
import DetailsReclamation from "../DetailsReclamation/DetailsReclamation.jsx";
import { getReclamations, updateReclamationReply, updateReclamationStatus } from "../../../services/reclamationApi.js";
import { getAdminDashboardStats } from "../../../services/adminDashboardApi.js";
import { profileRequest } from "../../../services/profileApi";
import { statuts, libelleStatut } from "../../../data/statutsReclamation.js";
import styles from "./GererReclamations.module.css";

function GererReclamations() {
  const navigate = useNavigate();
  const [reclamations, setReclamations] = useState(null);
  const [stats, setStats] = useState(null);
  const [selection, setSelection] = useState(null);
  const [erreur, setErreur] = useState("");
  const [statsErreur, setStatsErreur] = useState("");
  const [message, setMessage] = useState("");

  function chargerStats(isActive = () => true) {
    return getAdminDashboardStats()
      .then(data => {
        if (isActive()) {
          setStats(data);
          setStatsErreur("");
        }
      })
      .catch(e => { if (isActive()) setStatsErreur(e.message); });
  }

  useEffect(() => {
    let active = true;
    getReclamations()
      .then(data => { if (active) setReclamations(data); })
      .catch(e => { if (active) setErreur(e.message); });
    chargerStats(() => active);
    return () => { active = false; };
  }, []);

  async function enregistrerStatut(nouveauStatut) {
    setErreur("");
    setMessage("");
    try {
      const miseAJour = await updateReclamationStatus(selection.id, nouveauStatut);
      setReclamations((current) => current.map((r) => (r.id === miseAJour.id ? miseAJour : r)));
      setSelection(null);
      await chargerStats();
      setMessage("Status updated: " + libelleStatut(nouveauStatut) + ".");
    } catch (e) {
      setSelection(null);
      setErreur(e.message);
    }
  }

  async function enregistrerReponse(reponse) {
    setErreur("");
    setMessage("");
    try {
      const miseAJour = await updateReclamationReply(selection.id, reponse);
      setReclamations((current) => current.map((r) => (r.id === miseAJour.id ? miseAJour : r)));
      setSelection(null);
      setMessage("Reply sent to the complainant.");
    } catch (e) {
      setSelection(null);
      setErreur(e.message);
    }
  }

  async function deconnecter() {
    try {
      await profileRequest("/auth/logout", "POST");
    } finally {
      navigate("/signin", { replace: true });
    }
  }

  if (!reclamations && !erreur) return <p role="status">Loading…</p>;
  const liste = reclamations || [];
  const cartes = stats ? [
    ["Developers", stats.developerCount],
    ["Recruiters", stats.recruiterCount],
    ["Registered users", stats.userCount],
    ["All job offers", stats.offerCount],
    ["Published offers", stats.publishedOfferCount],
    ["Applications", stats.applicationCount],
    ["Open complaints", stats.openReclamationCount],
    ["Resolved complaints", stats.resolvedReclamationCount],
  ] : [];

  return (
    <div className={styles.page}>
      <header className={styles.topbar}>
        <div className={styles.marque}><Logo /><span className={styles.etiquette}>Administration</span></div>
        <button className={styles.deconnexion} onClick={deconnecter}>Log out</button>
      </header>

      <section className={styles.container}>
        <h1 className={styles.title}>Admin dashboard</h1>
        <p className={styles.intro}>Site overview and complaint management.</p>
        {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
        {message && <p className={styles.succes} role="status">{message}</p>}

        <section className={styles.statsSection} aria-label="Site statistics">
          <div className={styles.statsHeading}>
            <div><h2>Site statistics</h2><p>Current totals from the shared database</p></div>
            <button type="button" onClick={() => chargerStats()}>Refresh</button>
          </div>
          {statsErreur && <p className={styles.erreur} role="alert">{statsErreur}</p>}
          {!stats && !statsErreur && <p role="status">Loading statistics…</p>}
          {stats && <div className={styles.statsGrid}>
            {cartes.map(([label, value], index) => (
              <article className={`${styles.statCard} ${styles[`accent${index % 4}`]}`} key={label}>
                <span>{label}</span><strong>{value}</strong>
              </article>
            ))}
          </div>}
        </section>

        <h2 className={styles.sectionTitle}>Complaint management</h2>
        <div className={styles.tableau}>
          {statuts.map((s) => {
            const colonne = liste.filter((r) => r.status === s.valeur);
            return (
              <section key={s.valeur} className={`${styles.colonne} ${styles[s.valeur]}`}>
                <h3 className={styles.entete}>{s.libelle} · {colonne.length}</h3>
                {colonne.length === 0 && <p className={styles.vide}>No complaints.</p>}
                {colonne.map((r) => (
                  <Reclamation key={r.id} sujet={r.subject} auteur={r.authorName} date={r.createdAt}
                    onVoir={() => { setSelection(r); setMessage(""); }} />
                ))}
              </section>
            );
          })}
        </div>
      </section>

      {selection && <DetailsReclamation reclamation={selection} onEnregistrer={enregistrerStatut}
        onRepondre={enregistrerReponse} onFermer={() => setSelection(null)} />}
    </div>
  );
}

export default GererReclamations;
