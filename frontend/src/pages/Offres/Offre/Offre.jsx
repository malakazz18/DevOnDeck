import { useState } from "react";
import styles from "./Offre.module.css";

function Offre(props) {
  const [afficher, setAfficher] = useState(false);

  function swap() {
    setAfficher(!afficher);
  }

  const competences = props.competences
    ? props.competences.split(",").map((c) => c.trim()).filter(Boolean)
    : [];

  const infos = [props.lieu, props.contrat, props.mode].filter(Boolean);
  const initiale = (props.entreprise || props.titre || "?").charAt(0).toUpperCase();

  return (
    <article className={styles.offre}>
      <div className={styles.entete}>
        <div className={styles.logo} aria-hidden="true">{initiale}</div>
        <div className={styles.titres}>
          <h2 className={styles.titre}>{props.titre}</h2>
          {props.entreprise && <p className={styles.entreprise}>{props.entreprise}</p>}
        </div>
      </div>

      <div className={styles.infos}>
        {infos.length === 0 && <span className={styles.puce}>No details provided</span>}
        {infos.map((info) => (
          <span key={info} className={styles.puce}>{info}</span>
        ))}
      </div>

      {competences.length > 0 && (
        <div className={styles.competences}>
          {competences.map((c) => (
            <span key={c}>{c}</span>
          ))}
        </div>
      )}

      {afficher && <p className={styles.description}>{props.description}</p>}

      <button type="button" className={styles.lien} onClick={swap} aria-expanded={afficher}>
        {afficher ? "Hide description" : "Show description"}
      </button>

      <div className={styles.actions}>{props.children}</div>
    </article>
  );
}

export default Offre;