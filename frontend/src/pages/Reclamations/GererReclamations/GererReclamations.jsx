import Logo from "../../../components/Logo";
import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import Reclamation from "../Reclamation/Reclamation.jsx";
import DetailsReclamation from "../DetailsReclamation/DetailsReclamation.jsx";
import { getReclamations, updateReclamationStatus } from "../../../services/reclamationApi.js";
import { profileRequest } from "../../../services/profileApi";
import { statuts, libelleStatut } from "../../../data/statutsReclamation.js";
import styles from "./GererReclamations.module.css";

// Administrator: view, track and process complaints
// DEV-29: mobile version (2x2 tracking cards, single-column list, see the CSS)
function GererReclamations() {
  const navigate = useNavigate();
  const [reclamations, setReclamations] = useState(null);
  const [filtre, setFiltre] = useState("TOUTES");
  const [selection, setSelection] = useState(null);
  const [erreur, setErreur] = useState("");
  const [message, setMessage] = useState("");

  useEffect(() => {
    getReclamations()
      .then(setReclamations)
      .catch((e) => setErreur(e.message));
  }, []);

  async function enregistrerStatut(nouveauStatut) {
    setErreur("");
    setMessage("");
    try {
      const miseAJour = await updateReclamationStatus(selection.id, nouveauStatut);
      setReclamations(reclamations.map((r) => (r.id === miseAJour.id ? miseAJour : r)));
      setSelection(null);
      setMessage("Status updated: " + libelleStatut(nouveauStatut) + ".");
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
  const affichees = filtre === "TOUTES" ? liste : liste.filter((r) => r.status === filtre);
  const compter = (valeur) => liste.filter((r) => r.status === valeur).length;

  return (
    <div className={styles.page}>
      <header className={styles.topbar}>
        <div className={styles.marque}>
          <Logo />
          <span className={styles.etiquette}>Administration</span>
        </div>
        <button className={styles.deconnexion} onClick={deconnecter}>Log out</button>
      </header>

      <section className={styles.container}>
        <span className={styles.surtitre}>User support</span>
        <h1 className={styles.title}>Complaint management</h1>
        <p className={styles.intro}>
          Review the complaints sent by users, track their processing status
          and update it.
        </p>

        {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
        {message && <p className={styles.succes} role="status">{message}</p>}

        <div className={styles.stats} role="group" aria-label="Filter by status">
          <button
            className={`${styles.stat} ${styles.toutes} ${filtre === "TOUTES" ? styles.actif : ""}`}
            aria-pressed={filtre === "TOUTES"}
            onClick={() => setFiltre("TOUTES")}
          >
            <span>All</span>
            <strong>{liste.length}</strong>
          </button>
          {statuts.map((s) => (
            <button
              key={s.valeur}
              className={`${styles.stat} ${styles[s.valeur]} ${filtre === s.valeur ? styles.actif : ""}`}
              aria-pressed={filtre === s.valeur}
              onClick={() => setFiltre(s.valeur)}
            >
              <span>{s.libelle}</span>
              <strong>{compter(s.valeur)}</strong>
            </button>
          ))}
        </div>

        {affichees.length === 0 && (
          <p className={styles.vide}>No complaints in this category.</p>
        )}

        <div className={styles.reclamations}>
          {affichees.map((r) => (
            <Reclamation
              key={r.id}
              sujet={r.subject}
              auteur={r.authorName}
              date={r.createdAt}
              statut={r.status}
              onVoir={() => { setSelection(r); setMessage(""); }}
            />
          ))}
        </div>
      </section>

      {selection && (
        <DetailsReclamation
          reclamation={selection}
          onEnregistrer={enregistrerStatut}
          onFermer={() => setSelection(null)}
        />
      )}
    </div>
  );
}

export default GererReclamations;