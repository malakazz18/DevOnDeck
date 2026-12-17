import { useEffect, useState } from "react";
import useVerrouillageDefilement from "../../../hooks/useVerrouillageDefilement.js";
import { sessionRequest } from "../../../services/profileApi";
import styles from "./FormulairePostuler.module.css";

function FormulairePostuler(props) {
  const [lettre, setLettre] = useState("");
  const [erreur, setErreur] = useState("");
  const [sending, setSending] = useState(false);

  // CV déjà enregistré (null = pas encore connu)
  const [cv, setCv] = useState(null);
  const [fichier, setFichier] = useState(null);
  const [erreurCv, setErreurCv] = useState("");
  const [envoi, setEnvoi] = useState(false);

  // Téléphone : la page derrière ne défile plus, Échap ferme le popup
  useVerrouillageDefilement(props.onAnnuler);

  // Au chargement du popup : le développeur a-t-il déjà un CV ?
  useEffect(() => {
    sessionRequest("/workspace/cv")
      .then((response) => (response.ok ? response.json() : null))
      .then((data) => {
        if (data) {
          setCv({
            filename: data.filename,
            hasSummary: Boolean((data.fields?.summary || "").trim()),
          });
        }
      })
      .catch(() => {}); // si ça échoue, le serveur vérifiera au moment d'envoyer
  }, []);

  const aDejaUnCv = Boolean(cv && (cv.filename || cv.hasSummary));

  async function handleSubmit(e) {
    e.preventDefault();
    setErreur("");
    setErreurCv("");

    if (lettre.length > 3000) {
      setErreur("The cover letter must not exceed 3000 characters");
      return;
    }

    if (fichier) {
      if (!/\.pdf$/i.test(fichier.name)) {
        setErreurCv("Choose a PDF file.");
        return;
      }
      if (fichier.size > 10 * 1024 * 1024) {
        setErreurCv("The PDF must be  10 MB or smaller.");
        return;
      }
    }
     else if (cv && !aDejaUnCv) {
      setErreurCv("Attach your CV (PDF) to apply.");
      return;
    }

    setEnvoi(true);

    // 1) Si un PDF est choisi, on l'enregistre d'abord comme CV du développeur
    if (fichier) {
      try {
        const body = new FormData();
        body.append("file", fichier);
        const response = await sessionRequest("/workspace/cv/file", "PUT", body);
        if (response.status === 401) {
          window.location.replace("/signin");
          return;
        }
        if (!response.ok) {
          setErreurCv("Could not upload your CV. Choose a valid PDF up to 10 MB.");
          setEnvoi(false);
          return;
        }
      } catch (error) {
        setErreurCv(error.message);
        setEnvoi(false);
        return;
      }
    }

    // 2) Puis on envoie la candidature (le parent ferme le popup)
    try {
  await props.onEnvoyer(lettre);
} catch (error) {
  setErreur(error.message);
  setEnvoi(false);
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

        <div className={styles.cv}>
          <label htmlFor="cv-pdf" className={styles.cvLabel}>Your CV</label>

          {cv === null && <p>Checking your saved CV…</p>}
          {cv && cv.filename && (
            <p>
              CV on file: <strong>{cv.filename}</strong>. It will be sent with your
              application. Attach a new PDF below to replace it.
            </p>
          )}
          {cv && !cv.filename && cv.hasSummary && (
            <p>
              No PDF yet: the summary saved in “My CV” will be sent. You can also
              attach a PDF below.
            </p>
          )}
          {cv && !aDejaUnCv && (
            <p>You have no CV yet. Attach a PDF (up to 5 MB) to apply.</p>
          )}

          <input
            id="cv-pdf"
            className={styles.fichier}
            type="file"
            accept=".pdf,application/pdf"
            onChange={(e) => { setFichier(e.target.files[0] || null); setErreurCv(""); }}
          />
          {erreurCv && <span className={styles.errorMessage}>{erreurCv}</span>}
        </div>

        <div className={styles.buttons}>
          <button type="submit" className={styles.submitButton} disabled={envoi}>
            {envoi ? "Sending…" : "Send my application"}
          </button>
          <button type="button" className={styles.resetButton} onClick={props.onAnnuler} disabled={envoi}>
            Cancel
          </button>
        </div>
      </form>
    </div>
  );
}

export default FormulairePostuler;
