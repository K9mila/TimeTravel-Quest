/* Автоматични тестове за TimeTravel Quest
   Пускане: node tests/unit.test.js   (нужен е само Node.js 18+, без допълнителни пакети)
   Тестовете взимат истинските функции от index.html, така че проверяват кода, който играе играчът. */
const fs = require('fs'), path = require('path'), vm = require('vm');
const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');

/* взима кода на функция/константа от index.html по името ѝ */
function grab(name) {
  let i = html.indexOf(`function ${name}(`);
  if (i >= 0) {                                   // функция: до затварящата ѝ скоба
    let k = html.indexOf('{', html.indexOf(')', i)), d = 0;
    for (; k < html.length; k++) { if (html[k] === '{') d++; else if (html[k] === '}' && --d === 0) break; }
    return html.slice(i, k + 1);
  }
  i = html.indexOf(`const ${name}=`);              // кратка функция на един ред
  if (i >= 0) return html.slice(i, html.indexOf('\n', i));
  throw new Error('Не намерих ' + name + ' в index.html');
}
const names = ['starsFor', 'playerForm', 'levelFor', 'hintPrice', 'scoreTask', 'scoreTimeline', 'checkName', 'checkEmail', 'checkPass', 'secOpen', 'ottoAlive'];
const ctx = { S: null, Math, console };
vm.createContext(ctx);
vm.runInContext('const LV={HELP:1,NORM:2,EXP:3};' + names.map(grab).join('\n') + ';this.API={' + names.join(',') + ',LV};', ctx);
const A = ctx.API, LV = A.LV;

let passed = 0, failed = 0;
function test(name, fn) {
  try { fn(); passed++; console.log('  ✓ ' + name); }
  catch (e) { failed++; console.log('  ✗ ' + name + '\n      ' + e.message); }
}
function eq(got, want) { if (got !== want) throw new Error(`очаквано ${JSON.stringify(want)}, получено ${JSON.stringify(got)}`); }
const st = (stars) => { // играч с решени задачи с дадения брой звезди
  const res = {}, hist = [];
  stars.forEach((s, i) => { const id = 't' + i; hist.push(id); res[id] = { w: 3 - s, h: 0 }; });
  return { hist, res };
};

console.log('\nЗвезди');
test('T01 0 грешки и 0 подсказки → 3 звезди', () => eq(A.starsFor(0, 0), 3));
test('T02 1 грешка → 2 звезди', () => eq(A.starsFor(1, 0), 2));
test('T03 грешка + подсказка → 1 звезда', () => eq(A.starsFor(1, 1), 1));

console.log('\nФорма и ниво (адаптивна трудност)');
test('T04 нов играч (под 2 задачи) няма форма → ниво Нормално', () => { eq(A.playerForm(st([3])), null); eq(A.levelFor(null), LV.NORM); });
test('T05 броят се само последните 3 резултата', () => eq(A.playerForm(st([1, 1, 3, 3, 3])), 3));
test('T06 форма 2,67 → Експерт', () => eq(A.levelFor(A.playerForm(st([3, 3, 2]))), LV.EXP));
test('T07 форма 2,33 → Нормално', () => eq(A.levelFor(A.playerForm(st([3, 2, 2]))), LV.NORM));
test('T08 форма 1,67 → Помощ', () => eq(A.levelFor(A.playerForm(st([1, 2, 2]))), LV.HELP));

console.log('\nТочки');
test('T09 Нормално, 1 грешка → 75 т.', () => eq(A.scoreTask({ wrong: 1, lvl: LV.NORM }), 75));
test('T10 Експерт без грешки → 100 + 25 бонус = 125 т.', () => eq(A.scoreTask({ lvl: LV.EXP }), 125));
test('T11 Експерт с подсказка → подсказката струва 50 → 50 т.', () => eq(A.scoreTask({ hints: 1, lvl: LV.EXP }), 50));
test('T12 Помощ започва от 75 т.', () => eq(A.scoreTask({ lvl: LV.HELP }), 75));
test('T13 никога под 25 т. (много грешки)', () => eq(A.scoreTask({ wrong: 9, hints: 1 }), 25));
test('T14 повторно решаване или преговор → 0 т.', () => { eq(A.scoreTask({ first: false }), 0); eq(A.scoreTask({ review: true }), 0); });
test('T15 хронология: 150 − 25 × подсказки − 10 × проверки, минимум 50', () => { eq(A.scoreTimeline({ hints: 1, checks: 2 }), 105); eq(A.scoreTimeline({ hints: 9, checks: 9 }), 50); });

console.log('\nПроверка на формите (вход и регистрация)');
test('T16 празно име → грешка; име на кирилица с интервал → приема се', () => { eq(A.checkName(''), 'errEmpty'); eq(A.checkName('Мила Иванова'), ''); });
test('T17 име над 20 знака или със <script> → отказано', () => { eq(A.checkName('a'.repeat(21)), 'errName'); eq(A.checkName('<script>'), 'errName'); });
test('T18 имейл без @ → отказан; верен имейл → приет', () => { eq(A.checkEmail('mila.example.com'), 'errEmail'); eq(A.checkEmail('mila@example.com'), ''); });
test('T19 парола под 6 знака → отказана', () => { eq(A.checkPass('12345'), 'errPass'); eq(A.checkPass('123456'), ''); });

console.log('\nТайни епохи и Османската тайна');
test('T20 Тракия се отключва само след декодиран спомен на Ехо', () => {
  ctx.S = { fin: {} }; eq(A.secOpen({ id: 'thrace' }), false);
  ctx.S = { fin: { echo: 1 } }; eq(A.secOpen({ id: 'thrace' }), true);
});
test('T21 Османската епоха изчезва, ако Зурван е победен преди дедукцията', () => {
  ctx.S = { fin: { omen: 1 } }; eq(A.ottoAlive(), true);
  ctx.S = { fin: { omen: 1, boss: 1 } }; eq(A.ottoAlive(), false);
  ctx.S = { fin: { otto: 1, boss: 1 } }; eq(A.ottoAlive(), true);
});
test('T22 Османската епоха е отворена само след дедукцията в стаята на Зурван', () => {
  ctx.S = { fin: { room: 1 } }; eq(A.secOpen({ id: 'otto' }), false);
  ctx.S = { fin: { room: 1, otto: 1 } }; eq(A.secOpen({ id: 'otto' }), true);
});

console.log(`\n${passed} минали, ${failed} неуспешни\n`);
process.exit(failed ? 1 : 0);
