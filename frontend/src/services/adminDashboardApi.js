import { sessionRequest } from "./profileApi";

export async function getAdminDashboardStats() {
  const response = await sessionRequest("/admin/dashboard/stats");
  if (response.status === 401) {
    window.location.replace("/signin");
    throw new Error("Please sign in again.");
  }
  if (!response.ok) {
    throw new Error(response.status === 403
      ? "This page is reserved for administrators."
      : "Unable to load site statistics.");
  }
  return response.json();
}
