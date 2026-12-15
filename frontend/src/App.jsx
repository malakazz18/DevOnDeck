
import { BrowserRouter, Routes, Route, Navigate } from "react-router-dom";

import Signup from "./pages/login/Signup";
import SignIn from "./pages/login/Signin";
import { Dashboard } from "./pages/profiles/Dashboards";
import Visitor from "./pages/visitor/Visitor.jsx";
import AuthChoice from "./pages/visitor/AuthChoice";
import GererReclamations from "./pages/Reclamations/GererReclamations/GererReclamations";

function App() {
  return (
    <BrowserRouter>
      <Routes>
        <Route path="/signin" element={<SignIn />} />
        <Route path="/signup" element={<Signup />} />
        <Route path="/developer-dashboard" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/developer-dashboard/developers/:id?" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/recruiter-dashboard" element={<Dashboard role="RECRUITER" />} />
        <Route path="/recruiter-dashboard/developers/:id" element={<Dashboard role="RECRUITER" />} />
        <Route path="/developer-dashboard/messages" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/recruiter-dashboard/messages" element={<Dashboard role="RECRUITER" />} />
        <Route path="/recruiter-dashboard/profile" element={<Dashboard role="RECRUITER" />} />
        <Route path="/" element={<Visitor />} />
        <Route path="/developers" element={<Visitor section="Developers" />} />
        <Route path="/recruiters" element={<Visitor section="For organizations" />} />
        <Route path="/developer-dashboard/jobs" element={<Dashboard role="DEVELOPER" />} />
        <Route path="/visitor" element={<Visitor />} />
        <Route path="/auth-choice" element={<AuthChoice />} />
        <Route path="/admin-dashboard" element={<Dashboard role="ADMIN"><GererReclamations /></Dashboard>} />
        <Route path="/recruiter-dashboard/reclamations" element={<Dashboard role="RECRUITER" />} />        <Route path="/developer-dashboard/organizations" element={<Dashboard role="DEVELOPER" />}/>
        <Route path="/developer-dashboard/organizations/:id" element={<Dashboard role="DEVELOPER" />}/>
        <Route path="/recruiter-dashboard/jobs" element={<Dashboard role="RECRUITER" />}/>
        <Route path="/recruiter-dashboard/applications" element={<Dashboard role="RECRUITER" />}/>
      </Routes>
    </BrowserRouter>
  );
}

export default App;

