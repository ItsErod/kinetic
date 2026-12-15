#!/usr/bin/env python3
"""Adds the coding jobs lane to the M5 worker (~/kinetic-m5-worker/worker.py). Idempotent, keeps a backup.
Does not touch the model swap (prio-watch.sh, sync_model) or the battery and memory guards: the lane calls the worker's own llm().
Alternation: when both queues have work the worker runs one KINETIC job, then one generic job, then one KINETIC job again."""
import os
import shutil
import sys

P = os.path.expanduser("~/kinetic-m5-worker/worker.py")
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
    status('working' if jid else 'idle', jid, title)
    try:
        d = json.load(open(Q + '/status.json'))
        d['project'] = project; d['lane'] = 'coding-jobs' if jid else ''
        json.dump(d, open(Q + '/status.json', 'w'), indent=1)
    except Exception: pass
def cj_init():
    global CJ
    try:
        import sys as _csys
        _csys.path.insert(0, CJ_DIR)
        import cj_lane
        def complete(system, user, max_tokens=3500):
            return llm(system, user, max_tokens), ''
        CJ = cj_lane.Lane('m5', '__SERVER__', complete, big=lambda: '30b' in file_model(), model=cur_model, log=log,
                          set_status=cj_status, is_infra_error=lambda e: isinstance(e, InfraError))
        log('coding jobs lane ready')
    except Exception as e:
        log('coding jobs lane not available: ' + str(e)[:150])
'''.replace('__SERVER__', SERVER)

anchor = "log('m5 worker started')"
assert anchor in s
s = s.replace(anchor, block + "\n" + anchor + "\ncj_init()", 1)

old = "        jobs = open_jobs()\n        if not jobs:\n            status('refilling')"
new = ("        jobs = open_jobs()\n"
       "        if CJ is not None:\n"
       "            try:\n"
       "                try: sync_model()\n"
       "                except InfraError: raise\n"
       "                except Exception as e: log('sync_model error ' + str(e)[:150])\n"
       "                PIN[0] = file_model()\n"
       "                try: ran = CJ.generic_turn(bool(jobs))\n"
       "                finally: PIN[0] = None\n"
       "                if ran: status('idle'); time.sleep(5); continue\n"
       "            except Exception as e: log('coding jobs lane error ' + str(e)[:150])\n"
       "        if not jobs:\n            status('refilling')")
assert old in s, "refill anchor"
s = s.replace(old, new, 1)

old = "        try: run_job(jobs[0][2])\n        finally: PIN[0] = None\n"
assert old in s
s = s.replace(old, old + "        if CJ is not None: CJ.note_kinetic()\n", 1)
open(P, "w").write(s)
print("patched, backup at " + P + ".bak-dec15-codingjobs")


