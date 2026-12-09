#!/bin/sh
# SPDX-License-Identifier: MPL-2.0
# projdump's JSON (tests/scenarios/projdump.xy: a project scripted, saved, opened again and read out) against what the
# script wrote. From the repository; needs ./build.sh --host.
set -e
OUT=app/build/scenarios/projdump
mkdir -p "$OUT"
app/build/host/loom_host tests/scenarios/projdump.xy "$OUT" > "$OUT/log.txt" 2>&1 || { tail -5 "$OUT/log.txt"; exit 1; }
python3 - "$OUT/projdump.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
def pat(t, p): return d["tracks"][t - 1]["patterns"][p - 1]
def ev(t, p): return {e["step"]: e for e in pat(t, p)["events"]}
assert d["loom8"] == 1 and d["slot"] == 2 and d["tempo"] == 96.0, (d["slot"], d["tempo"])
assert d["limits"]["steps"] >= 64 and len(d["kit_notes"]) == d["limits"]["sounds"] == 11
k = ev(1, 1)
assert d["tracks"][0]["kit"] and sorted(k) == [1, 3, 5, 7, 9, 11, 13, 15, 16]
assert [s["k"] for s in k[5]["sounds"]] == [1, 2, 3] and k[5]["vel"] == 110
assert k[5]["sounds"][2] == {"k": 3, "vel": 45} and k[5]["sounds"][0] == {"k": 1, "vel": 100}
assert k[13]["vel"] == 127 and k[16]["sounds"] == [{"k": 3, "cond": 75}]
assert pat(1, 2)["steps"] == 32 and pat(1, 2)["loop"] == [1, 16] and sorted(ev(1, 2)) == [1, 9, 17, 25, 28]
b = ev(2, 1)
assert d["tracks"][1]["engine"] == "knit" and d["tracks"][1]["name"] == "round sub"
assert b[1]["notes"] == [36] and b[1]["len"] == 8 and b[1]["comp"] == [3, 2]
assert b[5]["notes"] == [36, 48] and b[5]["len"] == 2 and b[5]["nudge"] == 6 and b[5]["vel"] == 90
assert b[9]["cond"] == 50 and b[9]["len"] == 16
c = pat(3, 1)
assert c["scale"] == "4" and c["halves"] == 8 and ev(3, 1)[5]["notes"] == [62, 65, 69, 72]
assert pat(3, 2)["scale"] == "h" and pat(3, 2)["halves"] == 1 and pat(3, 2)["nlen"] == 80
assert sorted(ev(4, 1)) == [1] and pat(4, 1)["locks"] == 1
assert pat(4, 2)["events"] == [] and pat(4, 2)["locks"] == 0 and pat(4, 2)["steps"] == 16
s = d["scenes"]
assert [x["n"] for x in s] == [1, 2, 3] and s[1]["pats"][:3] == [2, 1, 2] and s[1]["mute"][:3] == [0, 0, 1] and s[1]["aux_pats"] == [3, 2] and s[1]["aux_mute"] == [0, 1]
assert d["song"]["slots"] == [{"scene": 1, "bars": 4}, {"scene": 2, "bars": 4}, {"scene": 3, "bars": 2}]
print("projdump: ok")
PY
