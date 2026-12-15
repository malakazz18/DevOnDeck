
const API_URL = "http://localhost:8080/api/auth";

// Inscription Developer
export const registerDeveloper = async (data) => {
  const response = await fetch(`${API_URL}/register/developer`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json"
    },
    body: JSON.stringify(data)
  });

  const result = await response.json();

  if (!response.ok) {
    throw new Error(
      result.detail || result.message || "Developer registration failed."
    );
  }

  return result;
};

// Inscription Recruiter
export const registerRecruiter = async (data) => {
  const response = await fetch(`${API_URL}/register/recruiter`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json"
    },
    body: JSON.stringify(data)
  });

  const result = await response.json();

  if (!response.ok) {
    throw new Error(
      result.detail || result.message || "Recruiter registration failed."
    );
  }

  return result;
};
