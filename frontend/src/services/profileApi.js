export const apiRoot = import.meta.env.VITE_API_ROOT ??
    (import.meta.env.DEV ? "/api" : "https://devondeck-7nnn.onrender.com/api");

async function fetchSession(path, options) {
  let response;
  try {
    response = await fetch(apiRoot + path, options);
  } catch (error) {
    if (!(error instanceof TypeError)) throw error;
    throw new Error("Cannot reach DevOnDeck. Check your connection and try again.");
  }
  if (response.status >= 500) {
    throw new Error("The DevOnDeck server is unavailable. Please try again shortly.");
  }
  return response;
}

export async function sessionRequest(path, method = "GET", body) {
  const options = { method, credentials: "include", headers: {} };
  if (method !== "GET") {
    const csrf = await fetchSession("/auth/csrf", { credentials: "include" });
    if (!csrf.ok) throw new Error("Could not verify your session. Please try again.");
    options.headers["X-CSRF-TOKEN"] = (await csrf.json()).token;
  }
  if (body instanceof FormData) {
    options.body = body;
  } else if (body !== undefined) {
    options.headers["Content-Type"] = "application/json";
    options.body = JSON.stringify(body);
  }
  return fetchSession(path, options);
}

export async function profileRequest(path, method, body) {
  const response = await sessionRequest(path, method, body);
  if (!response.ok) {
    if (response.status === 401) window.location.replace("/signin");
    const messages = {400: "Check your entries. Featured languages must be unique and limited to five.",
      403: "Your account does not have access to this page.",
      404: "Profile not found.", 409: "A profile already exists for this account."};
    const error = new Error(messages[response.status] || "The request failed. Please try again.");
    error.status = response.status;
    throw error;
  }
  return response.status === 204 ? null : response.json();
}

export async function recruiterDashboardRequest() {
  const response = await sessionRequest("/recruiter/dashboard");

  if (!response.ok) {
    if (response.status === 401) {
      window.location.replace("/signin");
    }

    if (response.status === 404) {
      throw new Error("Recruiter profile not found.");
    }

    throw new Error("Unable to load the recruitment dashboard.");
  }

  return response.json();
}
