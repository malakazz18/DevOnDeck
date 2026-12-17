import { useState } from "react";
import styles from "./FormulairePostuler.module.css";
import useVerrouillageDefilement from "../../../hooks/useVerrouillageDefilement";

function FormulairePostuler(props) {
  const [lettre, setLettre] = useState("");
  const [erreur, setErreur] = useState("");
  const [sending, setSending] = useState(false);

  // Phone: the page behind stops scrolling, Esc closes the popup
  useVerrouillageDefilement(() => { if (!sending) props.onAnnuler(); });

  async function handleSubmit(e) {
    e.preventDefault();
    if (sending) return;

    if (lettre.length > 3000) {
      setErreur("The cover letter must not exceed 3000 characters");
      return;
    }
    setSending(true);
    setErreur("");
    try {
      await props.onEnvoyer(lettre);
    } catch (error) {
      setErreur(error.message);
      setSending(false);
    }
  }

  return (
    <div className={styles.overlay}>
      <form
        className={styles.popup}
        onSubmit={handleSubmit}
        noValidate
        role="dialog"
        aria-modal="true"
        aria-labelledby="titre-postuler"
      >
        <div className={styles.offre}>
          <span className={styles.surtitre}>Application</span>
          <h3 id="titre-postuler">{props.offre.title}</h3>
          {props.offre.companyName && <p>{props.offre.companyName}</p>}
        </div>

        <div className={styles.formGroup}>
          <label htmlFor="lettre-motivation">Cover letter (optional)</label>
          <textarea
            id="lettre-motivation"
            rows="7"
            className={erreur ? styles.inputError : ""}
            value={lettre}
            disabled={sending}
            onChange={(e) => { setLettre(e.target.value); setErreur(""); }}
            placeholder="Introduce yourself in a few lines"
          />
          <span className={styles.compteur}>{lettre.length} / 3000</span>
          {erreur && <span role="alert" className={styles.errorMessage}>{erreur}</span>}
        </div>

        <p className={styles.note}>
          Save your CV in “My CV” before applying.
        </p>

        <div className={styles.buttons}>
          <button type="submit" disabled={sending} className={styles.submitButton}>
            {sending ? "Sending…" : "Send my application"}
          </button>
          <button type="button" disabled={sending} className={styles.resetButton} onClick={props.onAnnuler}>Cancel</button>
        </div>
      </form>
    </div>
  );
}

export default FormulairePostuler;
