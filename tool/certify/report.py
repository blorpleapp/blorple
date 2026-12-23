"""Writes the results table of docs/MODEL_CERTIFICATION.md.

Reads JSON lines from the certification runs (REPORT_FILE on a computer, or
the CERT lines of a phone run) and replaces the part between the markers.

Usage: python tool/certify/report.py results.jsonl [more.jsonl ...]
"""
import json
import pathlib
import sys

DOC = pathlib.Path(__file__).resolve().parents[2] / "docs" / "MODEL_CERTIFICATION.md"
START, END = "<!-- results -->", "<!-- /results -->"

latest = {}
for name in sys.argv[1:]:
    for line in open(name, encoding="utf-8"):
        line = line[line.find("{"):].strip() if "{" in line else ""
        if line:
            row = json.loads(line)
            latest[row["model"], row["device"]] = row

rows = sorted(latest.values(), key=lambda r: (r["bytes"], r["device"]))
extra = ["Thinks before it answers", "Calls a tool"]
out = [
    "| Model | File | Memory | Phone from | Checked on | Certified | Thinking | Tools |",
    "| --- | ---: | ---: | ---: | --- | --- | --- | --- |",
]
notes = []
for r in rows:
    passed = {c["name"]: c["passed"] for c in r["checks"]}
    phone = f"{r['smallestPhoneGb']} GB" if r["smallestPhoneGb"] else "over 16 GB"
    device = r["device"]
    if device in ("windows", "linux", "macos"):
        device = f"Computer ({device})"
    else:
        device += f", {r['tokensPerSecond']:.1f} tok/s"
    out.append(
        f"| {r['model']} | {r['bytes'] / 1e6:,.0f} MB | {r['memoryGb']:.1f} GB | {phone} | {device} | "
        f"{'Yes' if r['certified'] else 'No'} | "
        + " | ".join("Yes" if passed.get(n) else "No" for n in extra)
        + " |"
    )
    failed = [c for c in r["checks"] if c["needed"] and not c["passed"]]
    for c in failed:
        reply = " ".join(c["reply"].split()).replace("|", "/")
        notes.append(f"- **{r['model']}**, {c['name'].lower()}: \"{reply}\"")
if notes:
    out += ["", "What failed:", "", *notes]

text = DOC.read_text(encoding="utf-8")
head, rest = text.split(START)
DOC.write_text(
    head + START + "\n" + "\n".join(out) + "\n" + END + rest.split(END)[1],
    encoding="utf-8",
    newline="\n",
)
print(f"{len(rows)} results written to {DOC}")
