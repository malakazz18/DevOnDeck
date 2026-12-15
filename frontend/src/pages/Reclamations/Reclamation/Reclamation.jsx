import styles from "./Reclamation.module.css";
import { libelleStatut } from "../../../data/statutsReclamation.js";

function Reclamation(props) {
  const date = new Date(props.date).toLocaleDateString("en-GB");

  return (
    <article className={styles.reclamation}>
      <div className={styles.entete}>
        <h2 className={styles.sujet}>{props.sujet}</h2>
        <span className={`${styles.badge} ${styles[props.statut]}`}>
          {libelleStatut(props.statut)}
        </span>
      </div>

      <p className={styles.auteur}>{props.auteur}</p>
      <p className={styles.date}>Received on {date}</p>

      <button className={styles.voir} onClick={props.onVoir}>View details</button>
    </article>
  );
}

export default Reclamation;