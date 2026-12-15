import { useState } from "react";
import useVerrouillageDefilement from "../../../hooks/useVerrouillageDefilement.js";
import styles from "./FormulaireProfil.module.css";

function FormulaireProfil(props) {
  const [prenom, setPrenom] = useState(props.profil.firstName || "");
  const [nom, setNom] = useState(props.profil.lastName || "");
  const [telephone, setTelephone] = useState(props.profil.phone || "");
  const [entreprise, setEntreprise] = useState(props.profil.companyName || "");
  const [domaine, setDomaine] = useState(props.profil.domain || "");
  const [localisation, setLocalisation] = useState(props.profil.location || "");
  const [siteWeb, setSiteWeb] = useState(props.profil.website || "");
  const [description, setDescription] = useState(props.profil.description || "");
  const [erreurs, setErreurs] = useState({});

  // Phone: the page behind stops scrolling, Esc closes the popup
  useVerrouillageDefilement(props.onAnnuler);

  function effacerErreur(champ) {
    setErreurs((prev) => {
      const nouvellesErreurs = { ...prev };
      delete nouvellesErreurs[champ];
      return nouvellesErreurs;
    });
  }

  function validerFormulaire() {
    let erreursTemp = {};

    if (prenom.trim() === "") {
      erreursTemp.prenom = "First name is required";
    }
    if (nom.trim() === "") {
      erreursTemp.nom = "Last name is required";
    }
    if (entreprise.trim() === "") {
      erreursTemp.entreprise = "Company name is required";
    }
    if (telephone.trim() !== "" && !/^[0-9+ ]{8,15}$/.test(telephone.trim())) {
      erreursTemp.telephone = "Phone number must contain 8 to 15 digits";
    }
    if (siteWeb.trim() !== "" && !/^https?:\/\/.+/.test(siteWeb.trim())) {
      erreursTemp.siteWeb = "Website must start with http:// or https://";
    }
    if (description.length > 2000) {
      erreursTemp.description = "Description must not exceed 2000 characters";
    }

    setErreurs(erreursTemp);
    return Object.keys(erreursTemp).length === 0;
  }

  function handleSubmit(e) {
    e.preventDefault();

    if (!validerFormulaire()) return;

    // Field names expected by the backend (ProfileUpdate)
    props.onEnregistrer({
      firstName: prenom,
      lastName: nom,
      phone: telephone.trim(),
      companyName: entreprise,
      domain: domaine.trim(),
      location: localisation.trim(),
      website: siteWeb.trim(),
      description: description,
    });
  }

  return (
    <div className={styles.overlay}>
      <form
        className={styles.popup}
        onSubmit={handleSubmit}
        noValidate
        role="dialog"
        aria-modal="true"
        aria-labelledby="titre-profil"
      >
        <h3 id="titre-profil">Edit my profile</h3>

        <div className={styles.deux}>
          <div className={styles.formGroup}>
            <label htmlFor="profil-prenom">First name</label>
            <input
              id="profil-prenom"
              type="text"
              autoComplete="given-name"
              className={erreurs.prenom ? styles.inputError : ""}
              value={prenom}
              onChange={(e) => { setPrenom(e.target.value); effacerErreur("prenom"); }}
            />
            {erreurs.prenom && <span className={styles.errorMessage}>{erreurs.prenom}</span>}
          </div>

          <div className={styles.formGroup}>
            <label htmlFor="profil-nom">Last name</label>
            <input
              id="profil-nom"
              type="text"
              autoComplete="family-name"
              className={erreurs.nom ? styles.inputError : ""}
              value={nom}
              onChange={(e) => { setNom(e.target.value); effacerErreur("nom"); }}
            />
            {erreurs.nom && <span className={styles.errorMessage}>{erreurs.nom}</span>}
          </div>
        </div>

        <div className={styles.formGroup}>
          <label htmlFor="profil-telephone">Phone</label>
          <input
            id="profil-telephone"
            type="text"
            inputMode="tel"
            autoComplete="tel"
            className={erreurs.telephone ? styles.inputError : ""}
            value={telephone}
            onChange={(e) => { setTelephone(e.target.value); effacerErreur("telephone"); }}
          />
          {erreurs.telephone && <span className={styles.errorMessage}>{erreurs.telephone}</span>}
        </div>

        <div className={styles.formGroup}>
          <label htmlFor="profil-entreprise">Company</label>
          <input
            id="profil-entreprise"
            type="text"
            autoComplete="organization"
            className={erreurs.entreprise ? styles.inputError : ""}
            value={entreprise}
            onChange={(e) => { setEntreprise(e.target.value); effacerErreur("entreprise"); }}
          />
          {erreurs.entreprise && <span className={styles.errorMessage}>{erreurs.entreprise}</span>}
        </div>

        <div className={styles.deux}>
          <div className={styles.formGroup}>
            <label htmlFor="profil-domaine">Industry</label>
            <input
              id="profil-domaine"
              type="text"
              placeholder="e.g. Web development"
              value={domaine}
              onChange={(e) => setDomaine(e.target.value)}
            />
          </div>

          <div className={styles.formGroup}>
            <label htmlFor="profil-localisation">Location</label>
            <input
              id="profil-localisation"
              type="text"
              placeholder="e.g. Tunis, Tunisia"
              autoComplete="address-level2"
              value={localisation}
              onChange={(e) => setLocalisation(e.target.value)}
            />
          </div>
        </div>

        <div className={styles.formGroup}>
          <label htmlFor="profil-site">Website</label>
          <input
            id="profil-site"
            type="text"
            inputMode="url"
            autoCapitalize="none"
            placeholder="https://www.example.com"
            className={erreurs.siteWeb ? styles.inputError : ""}
            value={siteWeb}
            onChange={(e) => { setSiteWeb(e.target.value); effacerErreur("siteWeb"); }}
          />
          {erreurs.siteWeb && <span className={styles.errorMessage}>{erreurs.siteWeb}</span>}
        </div>

        <div className={styles.formGroup}>
          <label htmlFor="profil-description">Company description</label>
          <textarea
            id="profil-description"
            rows="5"
            className={erreurs.description ? styles.inputError : ""}
            value={description}
            onChange={(e) => { setDescription(e.target.value); effacerErreur("description"); }}
          />
          <span className={styles.compteur}>{description.length} / 2000</span>
          {erreurs.description && <span className={styles.errorMessage}>{erreurs.description}</span>}
        </div>

        <div className={styles.buttons}>
          <button type="submit" className={styles.submitButton}>Save</button>
          <button type="button" className={styles.resetButton} onClick={props.onAnnuler}>Cancel</button>
        </div>
      </form>
    </div>
  );
}

export default FormulaireProfil;