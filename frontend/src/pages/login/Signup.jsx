import Logo from "../../components/Logo";
import ExperienceFields from "../profiles/ExperienceFields";
import { useState } from "react";
import { Link, useLocation, useSearchParams } from "react-router-dom";
import PhoneInput, {
  isValidPhoneNumber
} from "react-phone-number-input";
import "react-phone-number-input/style.css";
import "./css/Signup.css";
import "./css/DeveloperSignup.css";
import "./css/RecruiterSignup.css";
// Données
import { roles } from "../../data/roles";
import { skills } from "../../data/skills";
import {
  initialRole,
  initialFormData
} from "../../data/signupData";
// Communication avec Spring Boot
import {
  registerDeveloper,
  registerRecruiter
} from "../../services/authService";
function Signup() {
  // Rôle choisi : developer ou recruiter
  const [params] = useSearchParams();
  const location = useLocation();
  const returnTo = location.state?.returnTo;
  const [role, setRole] = useState(() => params.get("role") === "recruiter" ? "recruiter" : initialRole);
  // Informations du formulaire
  const [formData, setFormData] = useState({
    ...initialFormData,
    skills: [...initialFormData.skills]
  });
  // Messages
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  // Chargement
  const [loading, setLoading] = useState(false);
  // CHANGER LE ROLE
  const handleRoleChange = (newRole) => {
    setRole(newRole);
    setError("");
    setSuccess("");
  };
  // REUPERER LES VALEURS DES CHAMPS
  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({
      ...prev,
      [name]: value
    }));
    setError("");
    setSuccess("");
  };
  // RECUPERER LE TELEPHONE
  const handlePhoneChange = (value) => {
    setFormData((prev) => ({
      ...prev,
      phone: value || ""
    }));
    setError("");
  };
  // SELECTIONNER / DESELECTIONNER UNE COMPETENCE
  const handleSkillChange = (skill) => {
    setFormData((prev) => {
      const updatedSkills = prev.skills.includes(skill)
        ? prev.skills.filter((item) => item !== skill)
        : [...prev.skills, skill];
      return {
        ...prev,
        skills: updatedSkills
      };
    });
    setError("");
  };
  // VERIFIER ET ENVOYER LE FORMULAIRE
  const handleSubmit = async (e) => {
    e.preventDefault();
    setError("");
    setSuccess("");
    // VERIFICATION TELEPHONE
    if (
      !formData.phone ||
      !isValidPhoneNumber(formData.phone)
    ) {
      setError("Please enter a valid phone number.");
      return;
    }
    let dataToSend;
    // ==============================
    // INSCRIPTION DEVELOPER
    // ==============================
    if (role === "developer") 
      {
      // Vérifier les compétences
        if (formData.skills.length === 0) 
          {
            setError("Please select at least one skill.");
            return;
          }
      // Vérifier le mot de passe
        const password = formData.password;
        if (password.length < 8) 
          {
            setError("Password must contain at least 8 characters.");
            return;
          }
        if (!/[A-Z]/.test(password)) 
          {
            setError("Password must contain at least one uppercase letter.");
            return;
          }
        if (!/[0-9]/.test(password)) 
          {
            setError("Password must contain at least one number.");
            return;
          }
        if (!/[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/~`;']/.test(password))
          {
            setError("Password must contain at least one special character.");
            return;
          }
      //Vérifier la confirmation
        if (formData.password !== formData.confirmPassword) 
          {
            setError("Passwords do not match.");
            return;
          }
      // Préparer les données pour Spring Boot
      dataToSend = 
      {
        firstName: formData.firstName,
        lastName: formData.lastName,
        email: formData.email,
        password: formData.password,
        phone: formData.phone,
        // Transformer le tableau en String
        skills: formData.skills.join(", "),
        education: formData.education,
        workExperience: formData.workExperience,
        portfolio: formData.portfolio
      };
    }
    // ==============================
    // INSCRIPTION RECRUITER
    // ==============================
    else if (role === "recruiter") 
    {
      // Vérifier le nom de l'entreprise
      if (!formData.companyName.trim()) 
      {
        setError("Please enter your company name.");
        return;
      }
      // Vérifier la sécurité du mot de passe
        const password = formData.companyPassword;
        if (password.length < 8) 
          {
            setError("Password must contain at least 8 characters.");
            return;
          }
        if (!/[A-Z]/.test(password)) 
          {
            setError("Password must contain at least one uppercase letter.");
            return;
          }
        if (!/[0-9]/.test(password)) 
          {
            setError("Password must contain at least one number.");
            return;
          }
        if (!/[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/~`;']/.test(password))
          {
            setError("Password must contain at least one special character.");
            return;
          }
      // Vérifier la confirmation
      if (formData.companyPassword!==formData.confirmCompanyPassword) 
        {
          setError("Passwords do not match.");
          return;
        }
      // Préparer les données pour Spring Boot
      dataToSend = 
      {
        email: formData.companyEmail,
        password: formData.companyPassword,
        phone: formData.phone,
        companyName: formData.companyName,
        website: formData.website,
        description: formData.description
      };
    }
    try 
    {
      setLoading(true);
      // ENVOYER LES DONNEES VERS LA BONNE API
      if (role === "developer") {
        await registerDeveloper(dataToSend);
      } else {
        await registerRecruiter(dataToSend);
      }
      // MESSAGE DE SUCCES
      setSuccess
      (
        "Account created successfully!"
      );
      // REINITIALISER LE FORMULAIRE
      setFormData({
        ...initialFormData,
        skills: []
      });
    } catch (err) {
      console.error("Registration error:", err);
      setError
      (
        err.message || "Registration failed."
      );
    } 
    finally 
    {
      setLoading(false);
    }
  };
  return (
    <div className={`signup-page ${role}-page`}>
      {/* ==============================
          PARTIE GAUCHE
      ============================== */}
      <div className="signup-left">
        <h1><Logo /></h1>
        {role === "developer" ? (
          <div className="left-content">
            <span className="welcome-tag">
              FOR DEVELOPERS
            </span>
            <h2>
              Turn your skills into
              <span> opportunities.</span>
            </h2>
            <p>
              Showcase your talent, connect with companies
              and discover exciting career opportunities.
            </p>
            <div className="left-decoration">
              <span>Code.</span>
              <span>Create.</span>
              <span>Grow.</span>
            </div>
          </div>
        ) : (
          <div className="left-content">
            <span className="welcome-tag">
              FOR RECRUITERS
            </span>
            <h2>
              Find the talent that
              <span> moves you forward.</span>
            </h2>
            <p>
              Discover talented developers, connect with
              professionals and build your dream team.
            </p>
            <div className="left-decoration">
              <span>Discover.</span>
              <span>Connect.</span>
              <span>Recruit.</span>
            </div>
          </div>
        )}
        <div className="left-footer">
          <p>
            © 2026 DevOnDeck. All rights reserved.
          </p>
        </div>
      </div>
      {/* ==============================
          PARTIE DROITE
      ============================== */}
      <div className="signup-right">
        <div className={`signup-container ${role}-signup`}>
          {/* TITRE */}
          <div className="form-header">
            <span className="form-tag">
              JOIN OUR COMMUNITY
            </span>
            <h2>
              Create your account
            </h2>
            <p className="signup-subtitle">
              Start your journey with DevOnDeck.
            </p>
          </div>
          {/* CHOIX DU ROLE */}
          <div className="role-selection">
            {roles.map((item) => (
              <button
                key={item.id}
                type="button"
                className={
                  role === item.value
                    ? "role-card active"
                    : "role-card"
                }
                onClick={() => handleRoleChange(item.value)}
                disabled={loading}
              >
                <span className="role-icon">
                  {item.icon}
                </span>
                <span className="role-title">
                  {item.label}
                </span>
                <span className="role-description">
                  {item.description}
                </span>
              </button>
            ))}
          </div>
          {/* FORMULAIRE */}
          <form onSubmit={handleSubmit}>
            {/* ==============================
                FORMULAIRE DEVELOPER
            ============================== */}
            {role === "developer" && (
              <>
                <h3 className="section-title">
                  Personal Information
                </h3>
                <div className="form-row">
                  <div className="form-group">
                    <label>
                      First Name *
                    </label>
                    <input
                      type="text"
                      name="firstName"
                      placeholder="Enter your first name"
                      value={formData.firstName}
                      onChange={handleChange}
                      required
                    />
                  </div>
                  <div className="form-group">
                    <label>
                      Last Name *
                    </label>
                    <input
                      type="text"
                      name="lastName"
                      placeholder="Enter your last name"
                      value={formData.lastName}
                      onChange={handleChange}
                      required
                    />
                  </div>
                </div>
                <div className="form-group">
                  <label>
                    Email Address *
                  </label>
                  <input
                    type="email"
                    name="email"
                    placeholder="example@email.com"
                    value={formData.email}
                    onChange={handleChange}
                    required
                  />
                </div>
                <div className="form-group">
                  <label>
                    Phone Number *
                  </label>
                  <PhoneInput
                    international
                    defaultCountry="TN"
                    value={formData.phone}
                    onChange={handlePhoneChange}
                    placeholder="Enter phone number"
                    disabled={loading}
                  />
                </div>
                <h3 className="section-title">
                  Professional Information
                </h3>
                {/* SKILLS */}
                <div className="form-group">
                  <label>
                    Skills *
                  </label>
                  <p className="skills-description">
                    Select all the skills you have.
                  </p>
                  <div className="skills-checkbox-container">
                    {skills.map((skill, index) => (
                      <label
                        key={index}
                        className={
                          formData.skills.includes(skill)
                            ? "skill-checkbox selected"
                            : "skill-checkbox"
                        }
                      >
                        <input
                          type="checkbox"
                          checked={formData.skills.includes(skill)}
                          onChange={() => handleSkillChange(skill)}
                          disabled={loading}
                        />
                        <span>
                          {skill}
                        </span>
                      </label>
                    ))}
                  </div>
                  {/* COMPETENCES SELECTIONNEES */}
                  <div className="selected-skills">
                    <span>
                      Selected skills: {formData.skills.length}
                    </span>
                    {formData.skills.length > 0 && (
                      <div className="selected-skills-list">
                        {formData.skills.map((skill) => (
                          <span
                            key={skill}
                            className="selected-skill-tag"
                          >
                            {skill}
                            <button
                              type="button"
                              onClick={() => handleSkillChange(skill)}
                              disabled={loading}
                              aria-label={`Remove ${skill}`}
                            >
                              ×
                            </button>
                          </span>
                        ))}
                      </div>
                    )}
                  </div>
                </div>
                <div className="form-group">
                  <label>
                    Education *
                  </label>
                  <input
                    type="text"
                    name="education"
                    placeholder="Your degree or university"
                    value={formData.education}
                    onChange={handleChange}
                    required
                  />
                </div>
                <ExperienceFields value={formData.workExperience}
                  onChange={workExperience => setFormData(prev => ({ ...prev, workExperience }))} />
                <div className="form-group">
                  <label>
                    Portfolio / GitHub
                  </label>
                  <input
                    type="url"
                    name="portfolio"
                    placeholder="https://github.com/username"
                    value={formData.portfolio}
                    onChange={handleChange}
                  />
                </div>
                <h3 className="section-title">
                  Security
                </h3>
                <div className="form-row">
                  <div className="form-group">
                    <label>
                      Password *
                    </label>
                    <input
                      type="password"
                      name="password"
                      placeholder="Minimum 8 characters"
                      value={formData.password}
                      onChange={handleChange}
                      minLength={8}
                      required
                    />
                  </div>
                  <div className="form-group">
                    <label>
                      Confirm Password *
                    </label>
                    <input
                      type="password"
                      name="confirmPassword"
                      placeholder="Confirm password"
                      value={formData.confirmPassword}
                      onChange={handleChange}
                      required
                    />
                  </div>
                </div>
              </>
            )}
            {/* ==============================
                FORMULAIRE RECRUITER
            ============================== */}
            {role === "recruiter" && (
              <>
                <h3 className="section-title">
                  Company Information
                </h3>
                <div className="form-group">
                  <label>
                    Company Name *
                  </label>
                  <input
                    type="text"
                    name="companyName"
                    placeholder="Enter your company name"
                    value={formData.companyName}
                    onChange={handleChange}
                    required
                  />
                </div>
                <div className="form-group">
                  <label>
                    Company Email *
                  </label>
                  <input
                    type="email"
                    name="companyEmail"
                    placeholder="company@example.com"
                    value={formData.companyEmail}
                    onChange={handleChange}
                    required
                  />
                </div>
                <div className="form-group">
                  <label>
                    Phone Number *
                  </label>
                  <PhoneInput
                    international
                    defaultCountry="TN"
                    value={formData.phone}
                    onChange={handlePhoneChange}
                    placeholder="Enter phone number"
                    disabled={loading}
                  />
                </div>
                <div className="form-group">
                  <label>
                    Company Website
                  </label>
                  <input
                    type="url"
                    name="website"
                    placeholder="https://company.com"
                    value={formData.website}
                    onChange={handleChange}
                  />
                </div>
                <div className="form-group">
                  <label>
                    Company Description *
                  </label>
                  <textarea
                    name="description"
                    placeholder="Describe your company..."
                    value={formData.description}
                    onChange={handleChange}
                    rows={4}
                    required
                  />
                </div>
                <h3 className="section-title">
                  Security
                </h3>
                <div className="form-row">
                  <div className="form-group">
                    <label>
                      Password *
                    </label>
                    <input
                      type="password"
                      name="companyPassword"
                      placeholder="Minimum 8 characters"
                      value={formData.companyPassword}
                      onChange={handleChange}
                      minLength={8}
                      required
                    />
                  </div>
                  <div className="form-group">
                    <label>
                      Confirm Password *
                    </label>
                    <input
                      type="password"
                      name="confirmCompanyPassword"
                      placeholder="Confirm password"
                      value={formData.confirmCompanyPassword}
                      onChange={handleChange}
                      required
                    />

                  </div>

                </div>

              </>

            )}
            {/* ==============================
                MESSAGES
            ============================== */}

            {error && (
              <div
                className="error-message"
                role="alert"
              >
                {error}
              </div>

            )}
            {success && (
              <div
                className="success-message"
                role="status"
              >
                {success}
                {role === "developer" && typeof returnTo === "string"
                  && returnTo.startsWith("/developer-dashboard/jobs?job=") && (
                    <> <Link to="/signin" state={{ returnTo }}>Sign in to continue applying</Link></>
                  )}
              </div>

            )}
            {/* BOUTON D'INSCRIPTION */}
            <button
              type="submit"
              className="signup-button"
              disabled={loading}
            >

              {loading
                ? "Creating account..."
                : "Create Account"
              }

            </button>


          </form>

        </div>

      </div>

    </div>

  );

}
export default Signup;
