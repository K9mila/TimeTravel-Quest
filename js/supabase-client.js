import { SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY } from './config.js';

let clientPromise;
export const isConfigured = Boolean(SUPABASE_URL && SUPABASE_PUBLISHABLE_KEY);
export async function getClient() {
  if (!isConfigured) return null;
  if (!clientPromise) {
    clientPromise = import('https://esm.sh/@supabase/supabase-js@2')
      .then(({ createClient }) => createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY))
      .catch(error => { clientPromise = undefined; throw error; });
  }
  return clientPromise;
}

export async function getSession() {
  const db = await getClient();
  if (!db) return null;
  const { data, error } = await db.auth.getSession();
  if (error) throw error;
  return data.session;
}

export async function authenticate(email, password, register = false) {
  const db = await getClient();
  if (!db) throw new Error('NOT_CONFIGURED');
  const result = register
    ? await db.auth.signUp({ email, password })
    : await db.auth.signInWithPassword({ email, password });
  if (result.error) throw result.error;
  return result.data;
}

export async function logout() {
  const db = await getClient();
  if (db) {
    const { error } = await db.auth.signOut();
    if (error) throw error;
  }
}
