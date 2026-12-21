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

  const lignes = [
    ["Company name", profil?.companyName],
    ["Industry", profil?.domain],
    ["Location", profil?.location],
    ["About", profil?.description],
    ["Contact person", [profil?.firstName, profil?.lastName].filter(Boolean).join(" ")],
    ["Email", profil?.email],
    ["Phone", profil?.phone],
    ["Website", profil?.website],
  ];

  return (
    <section className={styles.page}>
      {erreur && <p className={styles.erreur} role="alert">{erreur}</p>}
      {message && <p className={styles.succes} role="status">{message}</p>}

      {profil && (
        <>
          <header className={styles.entete}>
            <div className={styles.logo} aria-hidden="true">{initiale}</div>
            <h1 className={styles.nom}>Company profile</h1>
            <button
              className={styles.modifier}
              onClick={() => { setEnEdition(true); setMessage(""); }}
            >
              Edit profile
            </button>
          </header>

          <dl className={styles.liste}>
            {lignes.map(([titre, valeur]) => (
              <div key={titre} className={styles.ligne}>
                <dt>{titre}</dt>
                <dd>
                  {titre === "Website" && siteValide
                    ? <a href={valeur} target="_blank" rel="noreferrer">{valeur}</a>
                    : valeur || <span className={styles.vide}>Not added</span>}
                </dd>
              </div>
            ))}
          </dl>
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