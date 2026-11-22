import { initLanguage, t, getLanguage } from './translations.js';
import { isConfigured, getSession, authenticate, logout } from './supabase-client.js';
import { createGame } from './game.js';
import { demoData } from './demo-data.js';
import { canSolve } from './state.js';

const $ = selector => document.querySelector(selector);
const escape = value => String(value).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const text = (object, field) => getLanguage() === 'en' ? object[field + '_en'] ?? object[field] : object[field] ?? object[field + '_bg'];
const onMission = document.body.dataset.page === 'mission';
const dialog = $('#dialog');
let game = null, busy = false, modalState = null, feedback = '', authStatus = '', mode = 'loading';
let lastFocus;
initLanguage();

function render() {
  $('#mode').textContent = t(mode);
  $('#invCount').textContent = game?.inventory ?? 0;
  if (!onMission) {
    $('#authMessage').textContent = authStatus ? t(authStatus) : '';
    return;
  }
  const state = game?.state ?? { seen: [false,false,false], attempts: 0 };
  $('#clues').innerHTML = demoData.objects.map((o, i) => `<div class="clue ${state.seen[i] ? 'found' : ''}">${state.seen[i] ? '✓' : '○'} ${escape(state.seen[i] ? o[getLanguage()] : t('undiscovered'))}</div>`).join('');
  $('#bars').innerHTML = state.seen.map(seen => `<i class="${seen ? 'on' : ''}"></i>`).join('');
  $('#clueCount').textContent = `${state.seen.filter(Boolean).length} / 3`;
  $('#solve').disabled = !game || !canSolve(state.seen) || busy;
  $('#attemptCount').textContent = `${t('attempts')}: ${state.attempts}`;
  $('#storageWarning').hidden = !game || game.storageOK;
  document.querySelectorAll('[data-object]').forEach(button => {
    const index = Number(button.dataset.object);
    button.disabled = !game || busy;
    button.classList.toggle('found', state.seen[index]);
    button.setAttribute('aria-label', `${t('inspect')}: ${demoData.objects[index][getLanguage()]}`);
  });
  $('#eraCards').innerHTML = ['egypt','antiquity','medieval'].map((era, i) => `<div class="era ${i ? 'locked' : ''}"><b>0${i + 1}</b><div><strong>${t(era)}</strong><small>${t(i ? 'soon' : game?.state.completed ? 'completed' : 'available')}</small></div></div>`).join('');
}

function showModal(kind, index) {
  modalState = { kind, index }; feedback = '';
  if (!dialog.open) lastFocus = document.activeElement;
  drawModal();
  if (!dialog.open) dialog.showModal();
  $('#modal button')?.focus();
}
function closeModal() {
  if (busy) return;
  dialog.close(); modalState = null; lastFocus?.focus();
}
function button(action, label, primary=false) {
  return `<button type="button" class="${primary ? 'primary' : 'ghost'}" data-action="${action}" ${busy ? 'disabled' : ''}>${escape(t(label))}</button>`;
}
function drawModal() {
  if (!modalState) return;
  const { kind, index } = modalState;
  let body = '';
  if (kind === 'clue') {
    const o = demoData.objects[index];
    body = `<div class="icon">${o.icon}</div><p class="eyebrow">${t('object')} ${index + 1} / 3</p><h2 id="modalTitle">${escape(o[getLanguage()])}</h2><p>${escape(text(o,'text'))}</p><a href="${o.source}" target="_blank" rel="noopener noreferrer">${t('source')}</a><div class="row">${button('close','continue',true)}</div>`;
  } else if (kind === 'quiz') {
    const q = game.quest;
    body = `<p class="eyebrow">${t('decide')}</p><h2 id="modalTitle">${escape(text(q,'prompt'))}</h2><p>${t('questionText')}</p>${q.options.map(o => `<button type="button" class="option" data-answer="${escape(o.id)}" ${busy ? 'disabled' : ''}>${escape(text(o,'text'))}</button>`).join('')}<div role="status">${feedback ? `<p class="feedback">${escape(feedback === 'hint' ? text(q,'hint') : t(feedback))}</p>` : ''}</div><div class="row">${button('hint','hint')}${button('close','back')}</div>`;
  } else if (kind === 'success') {
    body = `<div class="icon">✨</div><p class="eyebrow">${t('restored')}</p><h2 id="modalTitle">${t('wellDone')}</h2><p>${escape(text(game.quest,'explanation'))}</p><div class="feedback success">📜 ${t('reward')}</div><div class="row">${button('inventory','inventory',true)}${button('close','back')}</div>`;
  } else if (kind === 'reset') {
    body = `<h2 id="modalTitle">${t('confirmReset')}</h2>${feedback ? `<p role="alert">${t(feedback)}</p>` : ''}<div class="row">${button('confirmReset','reset',true)}${button('inventory','cancel')}</div>`;
  } else if (kind === 'inventory') {
    body = `<p class="eyebrow">${t('collection')}</p><h2 id="modalTitle">${t('yourInventory')}</h2><p class="feedback">${game?.inventory ? '📜 ' + t('reward') : t('empty')}</p>${feedback ? `<p role="alert">${t(feedback)}</p>` : ''}<div class="row">${button('close','continue',true)}${game ? button('reset','reset') : ''}</div>`;
  } else {
    body = `<h2 id="modalTitle">${t('mapTitle')}</h2><p>${t('mapText')}</p>${['egypt','antiquity','medieval','renaissance','industrial'].map((era,i) => `<div class="clue">0${i+1} · ${t(era)} · ${t(i ? 'soon' : game?.state.completed ? 'completed' : 'available')}</div>`).join('')}<div class="row">${button('close','continue',true)}</div>`;
  }
  $('#modal').innerHTML = body;
  if (dialog.open) $('#modal button:not(:disabled)')?.focus();
}

$('#modal').addEventListener('click', async event => {
  const b = event.target.closest('button');
  if (!b || busy) return;
  const action = b.dataset.action;
  if (action === 'close') closeModal();
  if (action === 'inventory') showModal('inventory');
  if (action === 'hint') { game.useHint(); feedback = 'hint'; drawModal(); $('#modal [data-action="hint"]')?.focus(); render(); }
  if (action === 'reset') showModal('reset');
  if (action === 'confirmReset') {
    busy = true; drawModal();
    try { await game.reset(); busy = false; closeModal(); }
    catch (error) { console.error(error); feedback = 'saveError'; }
    finally { busy = false; render(); drawModal(); }
  }
  if (b.dataset.answer) {
    busy = true; drawModal(); render();
    try {
      const correct = await game.submit(b.dataset.answer);
      busy = false;
      if (correct) showModal('success');
      else { feedback = 'wrong'; drawModal(); $('#modal [data-answer]')?.focus(); }
    } catch (error) { console.error(error); feedback = 'saveError'; }
    finally { busy = false; render(); drawModal(); }
  }
});
dialog.addEventListener('cancel', event => { event.preventDefault(); closeModal(); });
$('#mapButton').addEventListener('click', () => { if (!busy) showModal('map'); });
$('#inventoryButton').addEventListener('click', () => { if (!busy) showModal('inventory'); });
document.addEventListener('languagechange', () => {
  render(); drawModal();
  if (onMission && !$('#loadError').hidden) $('#loadError').textContent = t('loadError');
});

if (onMission) {
  document.querySelectorAll('[data-object]').forEach(b => b.addEventListener('click', () => {
    if (!game || busy) return;
    const index = Number(b.dataset.object); game.inspect(index); render(); showModal('clue',index);
  }));
  $('#solve').addEventListener('click', () => { if (game && canSolve(game.state.seen) && !busy) showModal('quiz'); });
  $('#reloadButton').addEventListener('click', () => location.reload());
  try { game = await createGame(); mode = game.online ? 'cloud' : isConfigured ? 'guest' : 'notConfigured'; }
  catch (error) {
    console.error(error); mode = 'loadError';
    $('#loadError').textContent = t('loadError'); $('#loadError').hidden = false; $('#reloadButton').hidden = false;
  }
} else {
  async function updateAccount() {
    const session = await getSession();
    mode = session ? 'cloud' : isConfigured ? 'guest' : 'notConfigured';
    $('#authForm').hidden = Boolean(session) || !isConfigured;
    $('#signout').hidden = !session;
    game = await createGame();
    render();
  }
  $('#authForm').addEventListener('submit', async event => {
    event.preventDefault(); if (busy) return;
    busy = true;
    const register = event.submitter?.value === 'signup';
    $('#authForm').querySelectorAll('button').forEach(b => b.disabled = true);
    authStatus = 'loading'; render();
    try {
      const data = await authenticate($('#email').value.trim(), $('#password').value, register);
      $('#password').value = '';
      authStatus = register && !data.session ? 'confirmEmail' : 'authReady';
      await updateAccount();
    } catch (error) { console.error(error); authStatus = 'authError'; }
    finally { busy = false; $('#authForm').querySelectorAll('button').forEach(b => b.disabled = false); render(); }
  });
  $('#signout').addEventListener('click', async () => {
    if (busy) return; busy = true;
    try { await logout(); authStatus = ''; await updateAccount(); }
    catch (error) { console.error(error); authStatus = 'authError'; }
    finally { busy = false; render(); }
  });
  try { await updateAccount(); }
  catch (error) { console.error(error); mode = 'loadError'; authStatus = 'loadError'; }
}
render();
