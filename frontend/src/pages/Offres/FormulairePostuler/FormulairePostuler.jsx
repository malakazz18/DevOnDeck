import { useState } from "react";
import useVerrouillageDefilement from "../../../hooks/useVerrouillageDefilement.js";
import styles from "./FormulairePostuler.module.css";

function FormulairePostuler(props) {
  const [lettre, setLettre] = useState("");
  const [erreur, setErreur] = useState("");

  // Phone: the page behind stops scrolling, Esc closes the popup
  useVerrouillageDefilement(props.onAnnuler);

  function handleSubmit(e) {
    e.preventDefault();

    if (lettre.length > 3000) {
      setErreur("The cover letter must not exceed 3000 characters");
      return;
    }
    props.onEnvoyer(lettre);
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
            onChange={(e) => { setLettre(e.target.value); setErreur(""); }}
            placeholder="Introduce yourself in a few lines"
          />
          <span className={styles.compteur}>{lettre.length} / 3000</span>
          {erreur && <span className={styles.errorMessage}>{erreur}</span>}
        </div>

        <p className={styles.note}>
          Your CV saved in “My CV” will be sent with your application.
        </p>

        <div className={styles.buttons}>
          <button type="submit" className={styles.submitButton}>Send my application</button>
          <button type="button" className={styles.resetButton} onClick={props.onAnnuler}>Cancel</button>
        </div>
      </form>
    </div>
  );
}

export default FormulairePostuler;