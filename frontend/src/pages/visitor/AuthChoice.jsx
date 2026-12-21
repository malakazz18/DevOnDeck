import Logo from "../../components/Logo";

import { useLocation, useNavigate } from "react-router-dom";
import "./AuthChoice.css";

function AuthChoice() {
  const navigate = useNavigate();
  const location = useLocation();
  const returnTo = location.state?.returnTo;

  return (
    <div className="auth-choice-page">

      {/* HEADER */}
      <header className="auth-choice-header">

        <Logo />

        <button
          className="auth-choice-login"
          onClick={() => navigate("/signin", { state: { returnTo } })}
        >
          Already have an account? Sign in
        </button>

      </header>

      {/* MAIN CONTENT */}
      <main className="auth-choice-content">

        <span className="auth-choice-label">
          JOIN DEVONDECK
        </span>

        <h1>
          Choose your account type
        </h1>

        <p className="auth-choice-description">
          Tell us how you want to use DevOnDeck.
          Select the account that matches your needs.
        </p>

        {/* ACCOUNT CARDS */}
        <div className="auth-choice-cards">

          {/* DEVELOPER */}
          <article className="auth-choice-card developer-card">

            <div className="auth-choice-icon">
              {"</>"}
            </div>

            <h2>I'm a Developer</h2>

            <p>
              I want to showcase my technical skills,
              discover job opportunities and apply for positions.
            </p>

            <ul>
              <li>✓ Create your developer profile</li>
              <li>✓ Showcase your technical skills</li>
              <li>✓ Explore job opportunities</li>
              <li>✓ Apply for jobs</li>
            </ul>

            <button
              className="auth-choice-button developer-button"
              onClick={() => navigate("/signup?role=developer", { state: { returnTo } })}
            >
              Continue as Developer →
            </button>

          </article>

          {/* ORGANIZATION */}
          <article className="auth-choice-card organization-card">

            <div className="auth-choice-icon">
              ◈
            </div>

            <h2>I'm an Organization</h2>

            <p>
              I want to find talented developers,
              publish job offers and recruit candidates.
            </p>

            <ul>
              <li>✓ Create your organization profile</li>
              <li>✓ Publish job opportunities</li>
              <li>✓ Discover developer profiles</li>
              <li>✓ Find suitable candidates</li>
            </ul>

            <button
              className="auth-choice-button organization-button"
              onClick={() => navigate("/signup?role=recruiter")}
            >
              Continue as Organization →
            </button>

          </article>

        </div>

        {/* BACK TO VISITOR */}
        <button
          className="auth-choice-back"
          onClick={() => navigate("/")}
        >
          ← Back to homepage
        </button>

      </main>

      {/* FOOTER */}
      <footer className="auth-choice-footer">
        © 2026 DevOnDeck. Connecting developers and organizations.
      </footer>

    </div>
  );
}

export default AuthChoice;
