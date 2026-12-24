#!/usr/bin/env python3
"""Score transcripts against the benchmark sentences.

usage: score.py SET transcripts.jsonl [...]     (SET is dev, heldout, final or final2)

Each transcript line is {"f": "SET_NN_VOICE.mp3", "h": "text"}, where NN is the
sentence number starting at 00. Prints word error rate and the share of
[bracketed] legal terms that came out right, before and after the rules.
"""
import collections, json, os, re, shutil, subprocess, sys, tempfile
import jiwer

HERE = os.path.dirname(os.path.abspath(__file__))
# The hook reads legal-fixes.txt from its own folder, as when installed.
TMP = tempfile.mkdtemp()
HOOK = shutil.copy(os.path.join(HERE, "..", "mac", "transcription"), TMP)
shutil.copy(os.path.join(HERE, "..", "legal-fixes.txt"), TMP)


def norm(s):
    s = s.lower().replace("’", "'").replace("hon'ble", "honble").replace("-", " ")
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s]", " ", s)).strip()


def rules(s):
    r = subprocess.run(
        ["perl", HOOK], input=s.encode(), capture_output=True, check=True,
        env={**os.environ, "HANDY_HOOK_TEST": "1"})
    return r.stdout.decode()


def main():
    refs = [l.strip() for l in open(f"{HERE}/{sys.argv[1]}.txt", encoding="utf-8") if l.strip()]
    rows = [json.loads(l) for p in sys.argv[2:] for l in open(p, encoding="utf-8")]
    rows.sort(key=lambda r: r["f"])
    out = [rules(r["h"]) for r in rows]
    for name, hyps in (("plain", [r["h"] for r in rows]), ("rules", out)):
        ref, hyp, terms, missed = [], [], 0, collections.Counter()
        for r, h in zip(rows, hyps):
            s = refs[int(r["f"].split("_")[1])]
            ref.append(norm(s.replace("[", "").replace("]", "")))
            hyp.append(norm(h))
            for t in re.findall(r"\[(.+?)\]", s):
                terms += 1
                if f" {norm(t)} " not in f" {hyp[-1]} ":
                    missed[t] += 1
        bad = sum(missed.values())
        print(f"{name}: {len(rows)} clips, word error rate {jiwer.wer(ref, hyp):.1%}, "
              f"legal terms right {terms - bad}/{terms} ({1 - bad / terms:.1%})")
        if os.environ.get("SHOW"):
            print("  missed:", dict(missed.most_common()))


main()
shutil.rmtree(TMP)
