"""Builds quizfragen_en.json: finds the English Open Trivia DB original of each German question.

Usage:
  NODE_USE_ENV_PROXY=1 node fetch.mjs opentdb_en.json        # downloads all questions (about 10 minutes)
  python3 match.py ../../data/quizfragen_de.json opentdb_en.json ../../data/quizfragen_en.json

The API has no ids that match the German file, so questions are paired by content: only questions
with the same category, difficulty and type are compared, scored by similar answers (names, numbers,
cognates such as Schweden/Sweden) and shared words in the question text. Pairs that are not clearly
better than the runner-up are skipped, those questions stay German in the English app.
"""
import collections, itertools, json, re, sys, unicodedata
from difflib import SequenceMatcher

STOP = set('the and of in for with from this that what which who was were is are has have had '
           'der die das und von mit ein eine einer ist war wer wie was welche welcher welches im dem den des zu auf'.split())


def norm(text):
    text = unicodedata.normalize('NFKD', text).encode('ascii', 'ignore').decode().lower()
    return re.sub(r'[^a-z0-9]+', ' ', text).strip()


def sim(a, b):
    a, b = norm(a), norm(b)
    if not a or not b:
        return 0.0
    return 1.0 if a == b else SequenceMatcher(None, a, b).ratio()


def tokens(text):
    return {t for t in norm(text).split() if (len(t) >= 3 or t.isdigit()) and t not in STOP}


def fuzzy_overlap(a, b):
    hits = sum(1 for t in a if t in b or any(len(t) >= 5 and SequenceMatcher(None, t, u).ratio() >= 0.8 for u in b))
    return hits / max(1, min(len(a), len(b)))


def score(de, en):
    s = 0.0
    if de['typ'] == 'multiple':
        s += 3 * sim(de['richtige_antwort'], en['correct_answer'])
        s += sum(max(sim(w, x) for x in en['incorrect_answers']) for w in de['falsche_antworten'])
    elif (de['richtige_antwort'].strip().lower() in ('wahr', 'true')) != (en['correct_answer'] == 'True'):
        return -1
    s += 3 * fuzzy_overlap(tokens(de['frage']), tokens(en['question']))
    nd, ne = set(re.findall(r'\d+', de['frage'])), set(re.findall(r'\d+', en['question']))
    if nd or ne:
        s += 2 * len(nd & ne) / len(nd | ne) - (1 if nd != ne else 0)
    return s


def match(german, english):
    buckets = collections.defaultdict(lambda: ([], []))
    for q in german:
        buckets[(q['kategorie'], q['schwierigkeit'], q['typ'])][0].append(q)
    for q in english:
        buckets[(q['category'], q['difficulty'], q['type'])][1].append(q)
    pairs = {}
    for (_, _, typ), (ds, es) in buckets.items():
        if not ds or not es:
            continue
        ranked = {i: sorted(((score(d, e), j) for j, e in enumerate(es)), reverse=True) for i, d in enumerate(ds)}
        candidates = sorted(((sc, i, j) for i, r in ranked.items() for sc, j in r[:3]), reverse=True)
        min_score = 2.5 if typ == 'multiple' else 0.9
        used_de, used_en = set(), set()
        for sc, i, j in candidates:
            if i in used_de or j in used_en or sc < min_score:
                continue
            runner_up = next((s for s, jj in ranked[i] if jj != j and jj not in used_en), 0)
            if sc - runner_up < 1.0:
                continue
            used_de.add(i)
            used_en.add(j)
            pairs[ds[i]['id']] = es[j]
    return pairs


def main(de_path, en_path, out_path):
    german = json.load(open(de_path, encoding='utf-8'))
    pairs = match(german, json.load(open(en_path, encoding='utf-8')))
    out = []
    for d in german:
        e = pairs.get(d['id'])
        if not e:
            continue
        wrong = e['incorrect_answers']
        if d['typ'] == 'multiple':
            # Same order as the German wrong answers, so stored answer indices mean the same in both languages.
            wrong = max(itertools.permutations(wrong),
                        key=lambda p: sum(sim(d['falsche_antworten'][i], p[i]) for i in range(3)))
        out.append({'id': d['id'], 'kategorie': d['kategorie'], 'schwierigkeit': d['schwierigkeit'], 'typ': d['typ'],
                    'frage': e['question'].strip(), 'richtige_antwort': e['correct_answer'].strip(),
                    'falsche_antworten': [w.strip() for w in wrong]})
    json.dump(out, open(out_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(f'{len(out)} of {len(german)} questions matched')


if __name__ == '__main__':
    main(*sys.argv[1:4])
