
import { BrowserRouter, Routes, Route, Navigate } from "react-router-dom";

import Visitor from "./pages/visitor/Visitor";
import AuthChoice from "./pages/visitor/AuthChoice";

import SignIn from "./pages/login/Signin";
import Signup from "./pages/login/Signup";

import { Dashboard } from "./pages/profiles/Dashboards";

import CreateOffer from "./pages/offers/CreateOffer";
import OffersList from "./pages/offers/OffersList";

function App() {
  return (
    <BrowserRouter>
      <Routes>
        {/* Public pages */}
        <Route path="/" element={<Visitor />} />
        <Route path="/auth-choice" element={<AuthChoice />} />
        <Route path="/signin" element={<SignIn />} />
        <Route path="/signup" element={<Signup />} />

        {/* Developer dashboard */}
        <Route
          path="/developer-dashboard/*"
          element={<Dashboard role="DEVELOPER" />}
        />

        {/* Recruiter dashboard */}
        <Route
          path="/recruiter-dashboard"
          element={<Dashboard role="RECRUITER" />}
        />
        <Route
          path="/recruiter-dashboard/developers/*"
          element={<Dashboard role="RECRUITER" />}
        />

        {/* Recruiter offers */}
        <Route
          path="/recruiter-dashboard/create"
          element={<CreateOffer />}
        />
        <Route
          path="/recruiter-dashboard/offers"
          element={<OffersList />}
        />

        {/* Unknown pages */}
        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </BrowserRouter>
  );
}

export default App;
