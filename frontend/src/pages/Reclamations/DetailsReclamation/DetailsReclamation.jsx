import { useState } from "react";
import styles from "./DetailsReclamation.module.css";
import { statuts, libelleStatut } from "../../../data/statutsReclamation.js";
import useVerrouillageDefilement from "../../../hooks/useVerrouillageDefilement";
function DetailsReclamation(props) {
  const [statut, setStatut] = useState(props.reclamation.status);
  const [reponse, setReponse] = useState(props.reclamation.adminReply || "");

  // Phone: the page behind stops scrolling, Esc closes the popup
  useVerrouillageDefilement(props.onFermer);

  const recue = new Date(props.reclamation.createdAt).toLocaleString("en-GB");
  const modifiee = new Date(props.reclamation.updatedAt).toLocaleString("en-GB");

  function handleSubmit(e) {
    e.preventDefault();

    // Nothing to save if the status has not changed
    if (statut === props.reclamation.status) {
      props.onFermer();
      return;
    }
    props.onEnregistrer(statut);
  }

  return (
    <div className={styles.overlay}>
      <form
        className={styles.popup}
        onSubmit={handleSubmit}
        role="dialog"
        aria-modal="true"
        aria-labelledby="titre-reclamation"
      >
        <div className={styles.entete}>
          <span className={styles.surtitre}>Complaint #{props.reclamation.id}</span>
          <h3 id="titre-reclamation">{props.reclamation.subject}</h3>
          <span className={`${styles.badge} ${styles[props.reclamation.status]}`}>
            {libelleStatut(props.reclamation.status)}
          </span>
        </div>

        <dl className={styles.infos}>
          <div>
            <dt>Sent by</dt>
            <dd>{props.reclamation.authorName} ({props.reclamation.authorRole})</dd>
          </div>
          <div>
            <dt>Email</dt>
            <dd>{props.reclamation.authorEmail}</dd>
          </div>
          <div>
            <dt>Received on</dt>
            <dd>{recue}</dd>
          </div>
          <div>
            <dt>Last updated</dt>
            <dd>{modifiee}</dd>
          </div>
        </dl>

        <div className={styles.message}>
          <span className={styles.etiquette}>Message</span>
          <p>{props.reclamation.message}</p>
        </div>

        <div className={styles.reponse}>
          <label className={styles.etiquette} htmlFor="reponse-reclamation">Administrator reply</label>
          <textarea
            id="reponse-reclamation"
            value={reponse}
            maxLength={3000}
            rows={4}
            onChange={(e) => setReponse(e.target.value)}
            placeholder="Write a reply to the user..."
          />
        </div>

        <div className={styles.formGroup}>
          <label htmlFor="statut-reclamation">Processing status</label>
          <select
            id="statut-reclamation"
            value={statut}
            onChange={(e) => setStatut(e.target.value)}
          >
            {statuts.map((s) => (
              <option key={s.valeur} value={s.valeur}>{s.libelle}</option>
            ))}
          </select>
        </div>

        <div className={styles.buttons}>
          <button type="button" className={styles.resetButton}
            disabled={!reponse.trim()} onClick={() => props.onRepondre(reponse.trim())}>
            Send reply
          </button>
          <button type="submit" className={styles.submitButton}>Update status</button>
          <button type="button" className={styles.resetButton} onClick={props.onFermer}>Close</button>
        </div>
      </form>
    </div>
  );
}

export default DetailsReclamation;