// Downloads all verified Open Trivia DB questions with a session token, 50 per request (see match.py).
import { writeFileSync } from 'node:fs';
const out = process.argv[2];
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const get = async (url) => (await fetch(url)).json();
const { token } = await get('https://opentdb.com/api_token.php?command=request');
const all = [];
let amount = 50;
for (;;) {
  await sleep(5500);
  const res = await get(`https://opentdb.com/api.php?amount=${amount}&token=${token}&encode=url3986`);
  if (res.response_code === 0) {
    for (const q of res.results) {
      const d = (s) => decodeURIComponent(s);
      all.push({ category: d(q.category), type: d(q.type), difficulty: d(q.difficulty), question: d(q.question),
        correct_answer: d(q.correct_answer), incorrect_answers: q.incorrect_answers.map(d) });
    }
    console.log(`got ${all.length}`);
    writeFileSync(out, JSON.stringify(all));
  } else if (res.response_code === 5) {
    await sleep(3000); // rate limited, try again
  } else if (res.response_code === 1 || res.response_code === 4) {
    if (amount === 1) break; // nothing left
    amount = amount > 10 ? 10 : 1; // fewer than requested left: fetch the rest in smaller steps
  } else {
    console.log('unexpected response', res); break;
  }
}
writeFileSync(out, JSON.stringify(all));
console.log(`done: ${all.length} questions`);
