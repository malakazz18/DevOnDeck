import { useEffect, useState } from "react";
import FormulaireProfil from "../FormulaireProfil/FormulaireProfil.jsx";
import { getRecruiterProfile, updateRecruiterProfile } from "../../../services/recruiterApi.js";
import styles from "./ProfilRecruteur.module.css";

function ProfilRecruteur() {
  const [profil, setProfil] = useState(null);
  const [enEdition, setEnEdition] = useState(false);
  const [erreur, setErreur] = useState("");
  const [message, setMessage] = useState("");

  useEffect(() => {
    getRecruiterProfile()
      .then(setProfil)
      .catch((e) => setErreur(e.message));
  }, []);

  async function enregistrer(nouveauProfil) {
    setErreur("");
    setMessage("");
    try {
      setProfil(await updateRecruiterProfile(nouveauProfil));
      setEnEdition(false);
      setMessage("Profil mis à jour avec succès.");
      window.scrollTo({ top: 0, behavior: "smooth" });
    } catch (e) {
      setEnEdition(false);
      setErreur(e.message);
    }
  }

  if (!profil && !erreur) return <p role="status">Chargement…</p>;

  const siteValide = profil?.website && /^https?:\/\//i.test(profil.website);

  return (
    <section className={styles.page}>
      <header className={styles.tete}>
        <div>
          <span className={styles.surtitre}>Espace organisation</span>
          <h1 className={styles.titre}>
            {profil ? profil.companyName : "Profil"} <em>— profil</em>
          </h1>
          <p className={styles.sous}>
            Présentez votre entreprise aux développeurs et gardez vos informations à jour.
          </p>
        </div>
        {profil && (
          <button className={styles.modifier} onClick={() => { setEnEdition(true); setMessage(""); }}>
            Modifier mon profil
          </button>
        )}
      </header>

      {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
      {message && <p className={styles.succes} role="status">{message}</p>}

      {profil && (
        <>
          <div className={styles.stats}>
            <div className={`${styles.stat} ${styles.bleu}`}>
              <span>Domaine</span>
              <strong>{profil.domain || "Non renseigné"}</strong>
            </div>
            <div className={`${styles.stat} ${styles.beurre}`}>
              <span>Localisation</span>
              <strong>{profil.location || "Non renseignée"}</strong>
            </div>
            <div className={styles.stat}>
              <span>Téléphone</span>
              <strong>{profil.phone || "Non renseigné"}</strong>
            </div>
            <div className={styles.stat}>
              <span>Site web</span>
              <strong>
                {siteValide
                  ? <a href={profil.website} target="_blank" rel="noreferrer">{profil.website}</a>
                  : (profil.website || "Non renseigné")}
              </strong>
            </div>
          </div>

          <div className={styles.grille}>
            <article className={styles.carte}>
              <span className={styles.etiquette}>À propos</span>
              <h2>Description de l'entreprise</h2>
              <p className={styles.description}>
                {profil.description || "Aucune description pour le moment."}
              </p>
            </article>

            <article className={styles.carte}>
              <span className={styles.etiquette}>Contact</span>
              <h2>Responsable du recrutement</h2>
              <dl className={styles.infos}>
                <div><dt>Nom</dt><dd>{profil.firstName} {profil.lastName}</dd></div>
                <div><dt>E-mail</dt><dd>{profil.email}</dd></div>
              </dl>
            </article>
          </div>
        </>
      )}

      {enEdition && (
        <FormulaireProfil
          profil={profil}
          onEnregistrer={enregistrer}
          onAnnuler={() => setEnEdition(false)}
        />
      )}
    </section>
  );
}

export default ProfilRecruteur;