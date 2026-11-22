import { demoData } from './demo-data.js';
import { getClient, getSession } from './supabase-client.js';
import { normalizeProgress, readLocal, writeLocal, canSolve, checkChoice } from './state.js';

export async function createGame() {
  // При неуспешна мрежова заявка грешката се показва; не симулираме онлайн успех.
  const session = await getSession();
  const db = session ? await getClient() : null;
  const key = 'tq-stage2-' + (session?.user.id ?? 'guest');
  let state = normalizeProgress(readLocal(key));
  let quest = structuredClone(demoData.quest);
  let inventory = state.completed ? 1 : 0;
  if (db) {
    const { data, error } = await db.from('quests').select('*').eq('id', demoData.questId).single();
    if (error) throw error;
    quest = data;
    const progress = await db.from('quest_progress').select('solved,attempts,hint_used').eq('quest_id', quest.id).maybeSingle();
    if (progress.error) throw progress.error;
    state.completed = progress.data?.solved === true;
    state.attempts = progress.data?.attempts ?? 0;
    state.hintUsed = progress.data?.hint_used === true;
    const reward = await db.from('inventory').select('artifact_id').eq('artifact_id', demoData.artifactId);
    if (reward.error) throw reward.error;
    inventory = reward.data.length;
  }
  if (!Array.isArray(quest.options) || quest.options.length !== 3) throw new Error('INVALID_QUEST');
  let storageOK = true;
  const persist = () => { storageOK = writeLocal(key, state); };
  persist();
  return {
    online: Boolean(db), quest,
    get state() { return structuredClone(state); },
    get inventory() { return inventory; },
    get storageOK() { return storageOK; },
    inspect(index) {
      if (!Number.isInteger(index) || index < 0 || index > 2) return;
      state.seen[index] = true; persist();
    },
    useHint() { state.hintUsed = true; persist(); },
    async submit(optionId) {
      if (!canSolve(state.seen)) throw new Error('INSPECT_FIRST');
      if (!quest.options.some(option => option.id === optionId)) throw new Error('INVALID_OPTION');
      let correct;
      if (db) {
        const { data, error } = await db.rpc('tq_submit_answer', {
          p_quest_id: quest.id, p_option_id: optionId, p_hint_used: state.hintUsed
        });
        if (error) throw error;
        correct = data.correct;
        state.attempts = data.attempts;
        state.completed = data.solved;
        inventory = data.awarded ? 1 : 0;
      } else {
        correct = checkChoice(quest, optionId);
        if (!state.completed) state.attempts++;
        state.completed ||= correct;
        inventory = state.completed ? 1 : 0;
      }
      persist();
      return correct;
    },
    async reset() {
      if (db) {
        const { error } = await db.rpc('tq_reset_era', { p_era_id: demoData.eraId });
        if (error) throw error;
      }
      state = normalizeProgress(null); inventory = 0; persist();
    }
  };
}
