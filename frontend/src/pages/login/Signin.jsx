import Logo from "../../components/Logo";

import { useState } from "react";
import { Link, useLocation, useNavigate } from "react-router-dom";
import { accountRoutes } from "../../data/accountRoutes";
import "./css/Signin.css";
import { sessionRequest } from "../../services/profileApi";

function SignIn() {

  // Stocker les valeurs saisies
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");

  // Gérer les messages et le chargement
  const [message, setMessage] = useState("");
  const [loading, setLoading] = useState(false);

  // Permettre la navigation entre les pages
  const navigate = useNavigate();
  const location = useLocation();
  const returnTo = location.state?.returnTo;

  // Fonction exécutée lors de la soumission du formulaire
  const handleSubmit = async (e) => {
    e.preventDefault();

    // Vérifier que les champs ne sont pas vides
    if (!email.trim() || !password) {
      setMessage("Please fill in both fields.");
      return;
    }

    setLoading(true);
    setMessage("");

    try {
      // Envoyer les identifiants au backend Spring Boot
      const response = await sessionRequest("/auth/signin", "POST", { email: email.trim(), password });

      // Vérifier si la connexion a réussi
      if (!response.ok) {
        if (response.status === 401 || response.status === 400) {
          setMessage("Incorrect email or password. Please try again.");
          return;
         }
         setMessage("Sign-in failed. Please try again.");
          return;
        }

      const { role } = await response.json();
      const dashboard = accountRoutes[role];
      if (!dashboard) {
        setMessage("No workspace is available for this account.");
        return;
      }
      const applicationPath = typeof returnTo === "string"
        && returnTo.startsWith("/developer-dashboard/jobs?job=")
        ? returnTo
        : dashboard;
      navigate(role === "DEVELOPER" ? applicationPath : dashboard, { replace: true });
    } catch (error) {
      setMessage(error.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="signin-page">

      <form className="signin-form" onSubmit={handleSubmit}>

        <div className="signin-brand"><Logo /></div>
        <h2>Welcome Back</h2>
        <p>Connect to your DevOnDeck account</p>

        <label>Email</label>
        <input
          type="email"
          placeholder="Enter your email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
        />

        <label>Password</label>
        <input
          type="password"
          placeholder="Enter your password"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
        />

        <button type="submit" disabled={loading}>
          {loading ? "Connecting..." : "Sign In"}
        </button>

        {message && (
          <p className="signin-message">{message}</p>
        )}

        <p>
          Don't have an account?{" "}
          <Link to="/signup?role=developer" state={{ returnTo }}>Create a developer account</Link>
        </p>

      </form>

    </div>
  );
}

export default SignIn;
