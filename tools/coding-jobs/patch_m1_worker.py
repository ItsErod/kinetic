#!/usr/bin/env python3
"""Adds the coding jobs lane to the M1 KINETIC Godot worker (~/kinetic-godot-worker.py). Idempotent, keeps a backup.
Alternation: when both queues have work the worker runs one KINETIC job, then one generic job, then one KINETIC job again."""
import os
import shutil
import sys

P = os.path.expanduser("~/kinetic-godot-worker.py")
s = open(P).read()
if "coding-jobs lane" in s:
    print("already patched")
    sys.exit(0)
shutil.copy(P, P + ".bak-dec15-codingjobs")
SERVER = sys.argv[1] if len(sys.argv) > 1 else "http://100.86.236.115:8792"

block = '''
# ---- coding-jobs lane (Dec 15 2026): generic jobs from the coding jobs server alternate with the KINETIC queue ----
CJ_DIR = HOME + '/coding-jobs/app'
CJ = None
def cj_status(jid, title, project):
    # Same status.json the Worker Monitor reads, plus project and lane so the card shows which project the job belongs to.
    d = {'state': 'working' if jid else 'idle', 'job': jid, 'title': title, 'project': project, 'lane': 'coding-jobs' if jid else '',
         'model': cur_model(), 'backlog': len(glob.glob(Q + '/backlog/G*.md')), 'at': now()}
    json.dump(d, open(Q + '/status.json', 'w'), indent=1)
def cj_init():
    global CJ
    try:
        _sys.path.insert(0, CJ_DIR)
        import cj_lane
        def complete(system, user, max_tokens=3500):
            out, info = ollama(system + '\\n\\n' + user)
            return out, info.get('done_reason', '')
        CJ = cj_lane.Lane('m1', '__SERVER__', complete, big=lambda: False, model=cur_model, log=log, set_status=cj_status)
        log('coding jobs lane ready')
    except Exception as e:
        log('coding jobs lane not available: ' + str(e)[:150])
'''.replace('__SERVER__', SERVER)

anchor = "def run_model_job():"
assert anchor in s
s = s.replace(anchor, block + "\n" + anchor, 1)

old = "        p = next_job()\n        if not p:\n"
new = ("        p = next_job()\n"
       "        kin_waiting = bool(p) or bool(glob.glob(Q + '/backlog/G*.md'))\n"
       "        if CJ is not None:\n"
       "            try:\n"
       "                if CJ.generic_turn(kin_waiting): status('idle'); time.sleep(5); continue\n"
       "            except Exception as e: log('coding jobs lane error ' + str(e)[:150])\n"
       "        if not p:\n")
assert old in s
s = s.replace(old, new, 1)

old = "        try: run_job(p)\n        except Exception as e: log('error ' + str(e)); time.sleep(60)\n"
new = ("        try: run_job(p)\n        except Exception as e: log('error ' + str(e)); time.sleep(60)\n"
       "        if CJ is not None: CJ.note_kinetic()\n")
assert old in s
s = s.replace(old, new, 1)

old = "            status('idle'); time.sleep(120); continue"
assert old in s
s = s.replace(old, "            status('idle'); time.sleep(20); continue", 1)

old = "    log('godot worker started')\n"
assert old in s
s = s.replace(old, old + "    cj_init()\n", 1)
open(P, "w").write(s)
print("patched, backup at " + P + ".bak-dec15-codingjobs")

