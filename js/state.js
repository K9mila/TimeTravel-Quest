// Чисти функции: могат да се проверят без браузър и без Supabase.
export function normalizeProgress(raw) {
  return {
    seen: [0, 1, 2].map(i => raw?.seen?.[i] === true),
    completed: raw?.completed === true,
    attempts: Number.isSafeInteger(raw?.attempts) && raw.attempts >= 0 ? raw.attempts : 0,
    hintUsed: raw?.hintUsed === true
  };
}

export function canSolve(seen) {
  return Array.isArray(seen) && seen.length === 3 && seen.every(value => value === true);
}

export function checkChoice(quest, optionId) {
  if (!quest.options.some(option => option.id === optionId)) throw new Error('INVALID_OPTION');
  return quest.correct_answer === optionId;
}

export function readLocal(key, fallback = null) {
  try { return JSON.parse(localStorage.getItem(key)) ?? fallback; }
  catch { return fallback; }
}

export function writeLocal(key, value) {
  try { localStorage.setItem(key, JSON.stringify(value)); return true; }
  catch { return false; }
}
