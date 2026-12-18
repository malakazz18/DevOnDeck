import { useEffect, useState } from "react";
import useVerrouillageDefilement from "../../../hooks/useVerrouillageDefilement.js";
import { sessionRequest } from "../../../services/profileApi";
import styles from "./FormulairePostuler.module.css";

function uploadError(status) {
  if (status === 413) return "This PDF is larger than 10 MB.";
  if (status === 400 || status === 415) return "This file is not a valid PDF. Export it again as a PDF and retry.";
  if (status === 403) return "Your session has expired. Reload the page and sign in again.";
  return "The server could not save your CV (error " + status + "). Please try again.";
}

const taille = (octets) => (octets / 1024 / 1024 >= 1
  ? (octets / 1024 / 1024).toFixed(1) + " MB"
  : Math.max(1, Math.round(octets / 1024)) + " KB");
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
          setErreurCv(uploadError(response.status));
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
  <span className={styles.cvLabel}>Your CV</span>

  <p className={styles.cvStatut}>
    {cv === null && "Checking your saved CV…"}
    {cv && cv.filename && <>On file: <strong>{cv.filename}</strong>. It will be sent with your application.</>}
    {cv && !cv.filename && cv.hasSummary && "No PDF yet: the summary saved in “My CV” will be sent."}
    {cv && !aDejaUnCv && "You have no CV yet. Attach a PDF to apply."}
  </p>

  <label className={`${styles.depot} ${fichier ? styles.depotChoisi : ""} ${erreurCv ? styles.depotErreur : ""}`}>
    <input
      className={styles.fichier}
      type="file"
      accept=".pdf,application/pdf"
      disabled={envoi}
      onChange={(e) => { setFichier(e.target.files[0] || null); setErreurCv(""); }}
    />
    <span className={styles.depotBouton}>{fichier ? "Change file" : "Choose a PDF"}</span>
    <span className={styles.depotNom}>
      {fichier ? <><strong>{fichier.name}</strong> · {taille(fichier.size)}</> : "PDF only, up to 10 MB"}
    </span>
  </label>

  {erreurCv && <span role="alert" className={styles.errorMessage}>{erreurCv}</span>}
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
