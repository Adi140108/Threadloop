export function authError(code: string) {
  const m: Record<string, string> = {
    "auth/invalid-credential": "That email and password don't match.",
    "auth/wrong-password": "That email and password don't match.",
    "auth/user-not-found": "No account with that email. Create one instead.",
    "auth/email-already-in-use": "That email already has an account. Sign in instead.",
    "auth/weak-password": "Use at least 8 characters for your password.",
    "auth/invalid-email": "Enter a valid email address.",
    "auth/too-many-requests": "Too many tries. Wait a minute and try again.",
    "auth/popup-closed-by-user": "Google sign-in was closed before it finished.",
    "auth/popup-blocked": "Your browser blocked the Google window. Allow pop-ups for this site, then try again.",
    "auth/cancelled-popup-request": "Google sign-in was closed before it finished.",
    "auth/unauthorized-domain": "Google sign-in isn't allowed on this address. Open the site at localhost, or add the address in Firebase.",
    "auth/network-request-failed": "Can't reach the sign-in service. Check your connection.",
    "auth/operation-not-allowed": "This sign-in method isn't turned on yet in Firebase.",
    "auth/configuration-not-found": "Sign-in isn't set up yet in Firebase (Authentication → Get started).",
  };
  return m[code] || "Couldn't sign you in. Try again.";
}
