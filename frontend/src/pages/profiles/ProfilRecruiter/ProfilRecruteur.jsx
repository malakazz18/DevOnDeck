import { useEffect, useState } from "react";
import FormulaireProfil from "../FormulaireProfil/FormulaireProfil.jsx";
import { getRecruiterProfile, updateRecruiterProfile } from "../../../services/recruiterApi.js";
import styles from "./ProfilRecruteur.module.css";

// DEV-15: manage the recruiter profile (view + edit)
// DEV-26: mobile version (stacked header and cards, see the CSS)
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
      setMessage("Profile updated successfully.");
      window.scrollTo({ top: 0, behavior: "smooth" });
    } catch (e) {
      setEnEdition(false);
      setErreur(e.message);
    }
  }

  if (!profil && !erreur) return <p role="status">Loading…</p>;

  const initiale = profil?.companyName?.charAt(0).toUpperCase() || "C";
  const siteValide = profil?.website && /^https?:\/\//i.test(profil.website);

  return (
    <section className={styles.page}>
      {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
      {message && <p className={styles.succes} role="status">{message}</p>}

      {profil && (
        <>
          <header className={styles.entete}>
            <div className={styles.logo} aria-hidden="true">{initiale}</div>

            <div className={styles.identite}>
              <span className={styles.surtitre}>Company profile</span>
              <h1 className={styles.nom}>{profil.companyName}</h1>
              <p>{profil.domain || "Industry not provided"}</p>
              <p>{profil.location || "Location not provided"}</p>
            </div>

            <button
              className={styles.modifier}
              onClick={() => { setEnEdition(true); setMessage(""); }}
            >
              Edit my profile
            </button>
          </header>

          <div className={styles.grille}>
            <article className={styles.carte}>
              <h2>About the company</h2>
              <p className={styles.description}>
                {profil.description || "No description yet."}
              </p>
            </article>

            <article className={styles.carte}>
              <h2>Information</h2>
              <dl className={styles.infos}>
                <div>
                  <dt>Contact person</dt>
                  <dd>{profil.firstName} {profil.lastName}</dd>
                </div>
                <div>
                  <dt>Email</dt>
                  <dd>{profil.email}</dd>
                </div>
                <div>
                  <dt>Phone</dt>
                  <dd>{profil.phone || "Not provided"}</dd>
                </div>
                <div>
                  <dt>Website</dt>
                  <dd>
                    {siteValide
                      ? <a href={profil.website} target="_blank" rel="noreferrer">{profil.website}</a>
                      : (profil.website || "Not provided")}
                  </dd>
                </div>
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