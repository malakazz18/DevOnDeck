import { BrowserRouter, Routes, Route, Navigate } from "react-router-dom";

import Signup from "./pages/login/Signup";
import SignIn from "./pages/login/Signin";
import { Dashboard } from "./pages/profiles/Dashboards";

import Visitor from "./pages/visitor/Visitor.jsx";
import AuthChoice from "./pages/visitor/AuthChoice";
import GererReclamations from "./pages/Reclamations/GererReclamations/GererReclamations";

import CreateOffer from "./pages/offers/CreateOffer";
import OffersList from "./pages/offers/OffersList";

function App() {
  return (
    <BrowserRouter>
      <Routes>
        {/* Public pages */}
        <Route path="/" element={<Visitor />} />
        <Route path="/visitor" element={<Visitor />} />
        <Route path="/developers" element={<Visitor section="Developers" />} />
        <Route path="/recruiters" element={<Visitor section="For organizations" />} />
        <Route path="/auth-choice" element={<AuthChoice />} />
        <Route path="/signin" element={<SignIn />} />
        <Route path="/signup" element={<Signup />} />

        {/* Developer dashboard */}
        <Route path="/developer-dashboard" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/developer-dashboard/developers/:id?" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/developer-dashboard/messages" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/developer-dashboard/jobs" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/developer-dashboard/applications" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/developer-dashboard/organizations" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/developer-dashboard/organizations/:id" element={<Dashboard role="DEVELOPER" />} />

        {/* Recruiter dashboard */}
        <Route path="/developer-dashboard/reclamations" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/recruiter-dashboard" element={<Dashboard role="RECRUITER" />} />
        <Route path="/recruiter-dashboard/developers/:id?" element={<Dashboard role="RECRUITER" />} />
        <Route path="/recruiter-dashboard/messages" element={<Dashboard role="RECRUITER" />} />
        <Route path="/recruiter-dashboard/profile" element={<Dashboard role="RECRUITER" />} />
        <Route path="/recruiter-dashboard/reclamations" element={<Dashboard role="RECRUITER" />} />
        <Route path="/recruiter-dashboard/applications" element={<Dashboard role="RECRUITER" />} />
        <Route path="/recruiter-dashboard/notifications" element={<Dashboard role="RECRUITER" />} />

        {/* Recruiter offers */}
        <Route path="/recruiter-dashboard/create" element={<CreateOffer />} />
        <Route path="/recruiter-dashboard/offers" element={<OffersList />} />
        <Route path="/recruiter-dashboard/offers/:id/edit" element={<CreateOffer />} />

        {/* Admin */}
        <Route
          path="/admin-dashboard"
          element={
            <Dashboard role="ADMIN">
              <GererReclamations />
            </Dashboard>
          }
        />

        {/* Unknown pages */}
        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </BrowserRouter>
  );
}

export default App;
