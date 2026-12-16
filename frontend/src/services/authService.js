import { apiRoot } from "./profileApi.js";

async function register(role, data) {
  const response = await fetch(`${apiRoot}/auth/register/${role}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Accept: "application/json, application/problem+json" },
    body: JSON.stringify(data),
  });

  const body = (await response.text()).trim();
  let result = null;
  if (body) {
    try {
      result = JSON.parse(body);
    } catch {
      if (response.ok) throw new Error("Unexpected signup response. Try signing in to check your account.");
    }
  }

  if (!response.ok) {
    const fallback = response.status === 409
      ? "This email address is already registered."
      : `Registration failed (HTTP ${response.status}).`;
    throw new Error(result?.detail || result?.message || fallback);
  }
  return result;
}

export const registerDeveloper = (data) => register("developer", data);
export const registerRecruiter = (data) => register("recruiter", data);
