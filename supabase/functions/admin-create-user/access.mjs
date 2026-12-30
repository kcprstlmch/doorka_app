// Inputs come exclusively from the validated session and server-managed metadata.
export function allowAdmin(user, claims, allowed = "") {
  if (!user?.id || !user.email_confirmed_at || user.is_anonymous ||
      claims?.sub !== user.id || claims.aal !== "aal2") return false;
  const ids = allowed.split(",").map((id) => id.trim()).filter(Boolean);
  return ids.includes(user.id) || user.app_metadata?.doorka_admin === true;
}
