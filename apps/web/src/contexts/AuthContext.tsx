"use client";
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from "react";
import { onIdTokenChanged, signOut as fbSignOut, type User } from "firebase/auth";
import { ADMIN_CLAIM, type CustomerProfile } from "@threadloop/shared";
import { auth } from "@/lib/firebase/client";
import { api } from "@/lib/utils/api";

interface AuthState {
  user: User | null;
  isAdmin: boolean;
  loading: boolean;
  /**
   * The signed-in customer's signup details. `null` = signed in but not registered yet,
   * `undefined` = still loading (or it couldn't be loaded). Always `null` for the admin.
   */
  profile: CustomerProfile | null | undefined;
  /** The details couldn't be loaded (server unreachable). */
  profileError: boolean;
  /** Use after saving, so every screen shows the new details at once. */
  setProfile: (p: CustomerProfile) => void;
  signOut: () => Promise<void>;
}

const Ctx = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<{ user: User | null; isAdmin: boolean; loading: boolean }>({ user: null, isAdmin: false, loading: true });
  const [loaded, setLoaded] = useState<{ uid: string; profile: CustomerProfile | null } | null>(null);
  const request = useRef(0);
  const [failed, setFailed] = useState<string | null>(null);

  useEffect(
    () =>
      onIdTokenChanged(auth, async (u) => {
        if (!u) return setState({ user: null, isAdmin: false, loading: false });
        const t = await u.getIdTokenResult();
        setState({ user: u, isAdmin: t.claims[ADMIN_CLAIM] === true, loading: false });
      }),
    [],
  );

  const uid = state.user && !state.isAdmin ? state.user.uid : null;
  useEffect(() => {
    setFailed(null);
    if (!uid) return setLoaded(null);
    const id = ++request.current;
    const load = (triesLeft: number) =>
      api<{ profile: CustomerProfile | null }>("/api/customers/me")
        .then((r) => id === request.current && setLoaded({ uid, profile: r.profile }))
        .catch(() => {
          if (id !== request.current) return;
          if (triesLeft) setTimeout(() => load(triesLeft - 1), 1500);
          else setFailed(uid);
        });
    load(2);
  }, [uid]);

  const setProfile = useCallback((profile: CustomerProfile) => {
    request.current++; // an older request still in flight must not overwrite this
    if (auth.currentUser) setLoaded({ uid: auth.currentUser.uid, profile });
  }, []);

  const value = useMemo<AuthState>(() => {
    const profile = state.loading ? undefined : !uid ? null : loaded?.uid === uid ? loaded.profile : undefined;
    return { ...state, profile, profileError: !!uid && failed === uid && profile === undefined, setProfile, signOut: () => fbSignOut(auth) };
  }, [state, uid, loaded, failed, setProfile]);
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}

export function useAuth() {
  const v = useContext(Ctx);
  if (!v) throw new Error("useAuth outside AuthProvider");
  return v;
}
