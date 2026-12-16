
import { useState } from "react";
import { Link } from "react-router-dom";
import { createReclamation } from "../../../services/reclamationApi.js";
import styles from "./EnvoyerReclamation.module.css";

function EnvoyerReclamation() {
  const [sujet, setSujet] = useState("");
  const [message, setMessage] = useState("");
  const [info, setInfo] = useState("");
  const [erreur, setErreur] = useState("");
  const [envoi, setEnvoi] = useState(false);

  async function handleSubmit(e) {
    e.preventDefault();
    setInfo("");
    setErreur("");
    setEnvoi(true);

    try {
      await createReclamation(sujet, message);
      setInfo("Your complaint has been submitted successfully. We will review it as soon as possible.");
      setSujet("");
      setMessage("");
    } catch (err) {
      setErreur(err.message);
    } finally {
      setEnvoi(false);
    }
  }

  return (
    <div className={styles.page}>
      <form className={styles.carte} onSubmit={handleSubmit}>
        <h1 className={styles.titre}>Submit a Complaint</h1>

        <p className={styles.intro}>
          Having an issue? Describe it below, and the administrator will get back to you.
        </p>

        {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
        {info && <p className={styles.succes} role="status">{info}</p>}

        <div className={styles.groupe}>
          <label htmlFor="sujet">Subject</label>
          <input
            id="sujet"
            value={sujet}
            onChange={(e) => setSujet(e.target.value)}
            placeholder="e.g. Login issue"
            maxLength={255}
            required
          />
        </div>

        <div className={styles.groupe}>
          <label htmlFor="message">Message</label>
          <textarea
            id="message"
            value={message}
            onChange={(e) => setMessage(e.target.value)}
            placeholder="Describe your issue in detail..."
            maxLength={3000}
            required
          />
          <span className={styles.compteur}>{message.length} / 3000</span>
        </div>

        <button type="submit" className={styles.bouton} disabled={envoi}>
          {envoi ? "Submitting..." : "Submit"}
        </button>
      </form>
    </div>
  );
}

export default EnvoyerReclamation;
