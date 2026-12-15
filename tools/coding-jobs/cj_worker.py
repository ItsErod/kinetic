#!/usr/bin/env python3
"""Standalone coding jobs worker for machines that do not run the KINETIC workers (the Xeon, the gaming PC).

It polls the coding jobs server (pull model), runs one job at a time with a local model, and posts the result back.

Examples:
  python3 cj_worker.py --machine xeon --server http://100.86.236.115:8792 --backend ollama --model qwen2.5-coder:7b
  python cj_worker.py --machine pc --server http://100.86.236.115:8792 --backend openai --url http://127.0.0.1:1234/v1 --model qwen/qwen2.5-coder-14b
"""
import argparse
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cj_lane  # noqa: E402
from cj_common import now  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--machine", required=True, choices=["m1", "m5", "xeon", "pc"])
    ap.add_argument("--server", required=True)
    ap.add_argument("--backend", choices=["ollama", "openai"], default="ollama")
    ap.add_argument("--url", default="")
    ap.add_argument("--model", required=True)
    ap.add_argument("--big", action="store_true", help="this machine runs a big model, so it may take jobs marked needs the big model")
    ap.add_argument("--poll", type=int, default=20)
    a = ap.parse_args()
    if a.backend == "ollama":
        complete = cj_lane.ollama_backend(a.url or "http://127.0.0.1:11434", a.model)
    else:
        complete = cj_lane.openai_backend(a.url or "http://127.0.0.1:1234/v1", a.model)
    lane = cj_lane.Lane(a.machine, a.server, complete, big=lambda: a.big, model=lambda: a.model,
                        log=lambda m: print(now() + " " + m, flush=True))
    print(now() + " coding jobs worker " + a.machine + " started, server " + a.server, flush=True)
    while True:
        try:
            ran = lane.generic_turn(False)
        except Exception as e:
            print(now() + " error " + str(e)[:200], flush=True)
            ran = False
        time.sleep(2 if ran else a.poll)


if __name__ == "__main__":
    main()

