import test from 'node:test';
import assert from 'node:assert/strict';
import { normalizeProgress, canSolve, checkChoice } from '../js/state.js';
import { demoData } from '../js/demo-data.js';
import { createGame } from '../js/game.js';

test('повреден локален прогрес не отключва загадката', () => {
 assert.deepEqual(normalizeProgress({seen:[true,'yes',1],attempts:-8}).seen,[true,false,false]);
 assert.equal(normalizeProgress({attempts:-8}).attempts,0);
 assert.equal(canSolve([]),false);
 assert.equal(canSolve([true,true,false]),false);
 assert.equal(canSolve([true,true,true]),true);
});
test('само известен option ID може да бъде отговор', () => {
 assert.equal(checkChoice(demoData.quest,'ticket'),true);
 assert.equal(checkChoice(demoData.quest,'brush'),false);
 assert.throws(()=>checkChoice(demoData.quest,'injected'),/INVALID_OPTION/);
});
test('целият локален цикъл: заключване, грешка, награда, повторение, презареждане, reset',async()=>{
 const store = new Map();
 globalThis.localStorage={getItem:k=>store.get(k)??null,setItem:(k,v)=>store.set(k,v)};
 const game=await createGame();
 await assert.rejects(()=>game.submit('ticket'),/INSPECT_FIRST/);
 for(let i=0;i<3;i++) game.inspect(i);
 assert.equal(await game.submit('brush'),false);
 assert.equal(game.state.attempts,1);
 game.useHint();
 assert.equal(await game.submit('ticket'),true);
 assert.equal(game.inventory,1);
 await game.submit('ticket');
 assert.equal(game.inventory,1);
 assert.equal(game.state.attempts,2);
 const reloaded=await createGame();
 assert.equal(reloaded.state.completed,true);
 assert.equal(reloaded.state.hintUsed,true);
 await reloaded.reset();
 assert.equal(reloaded.inventory,0);
 assert.equal(reloaded.state.attempts,0);
 assert.deepEqual(reloaded.state.seen,[false,false,false]);
});
test('забранен localStorage не прекъсва играта',async()=>{
 globalThis.localStorage={getItem:()=>{throw Error('blocked')},setItem:()=>{throw Error('blocked')}};
 const game=await createGame();
 game.inspect(0);
 assert.equal(game.state.seen[0],true);
 assert.equal(game.storageOK,false);
});
