import styles from "./Reclamation.module.css";

function Reclamation(props) {
  const date = new Date(props.date).toLocaleDateString("en-GB");

  return (
    <article className={styles.reclamation}>
      <h3 className={styles.sujet}>{props.sujet}</h3>
      <p className={styles.infos}>{props.auteur} · {date}</p>

      <button className={styles.voir} onClick={props.onVoir}>View details</button>
    </article>
  );
}

export default Reclamation;