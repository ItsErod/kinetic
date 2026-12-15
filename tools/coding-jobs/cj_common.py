"""Shared helpers for the coding jobs server and workers (stdlib only, Python 3.9 or newer)."""
import datetime
import os
import re

EM = "\u2014"
# Anything that looks like a credential is masked in logs, verify output and summaries before it is stored or shown.
SECRET_RES = [
    re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----.*?(-----END [A-Z ]*PRIVATE KEY-----|$)", re.S),
    re.compile(r"\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}\b"),
    re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}\b"),
    re.compile(r"\bsk-[A-Za-z0-9_\-]{16,}\b"),
    re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
    re.compile(r"\bxox[abprs]-[A-Za-z0-9\-]{10,}\b"),
    re.compile(r"\beyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\b"),
    re.compile(r"(?i)\b(password|passwd|pwd|secret|token|api[_-]?key|apikey|authorization|bearer)\b(\s*[:=]\s*|\s+)(\"[^\"\n]{4,}\"|'[^'\n]{4,}'|[^\s\"']{6,})"),
]
# Used on added lines of a result: a hit means the job is refused, not just masked.
HARD_SECRET_RES = SECRET_RES[:7]
MASK = "[hidden]"


def redact(text):
    if not text:
        return text
    out = text
    for rx in SECRET_RES[:7]:
        out = rx.sub(MASK, out)
    out = SECRET_RES[7].sub(lambda m: m.group(1) + m.group(2) + MASK, out)
    return out


def has_secret(text):
    return any(rx.search(text or "") for rx in HARD_SECRET_RES)


def now():
    return datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")


def now_ts():
    return datetime.datetime.now().timestamp()


BAD_NAMES = re.compile(r"(^|/)(\.env[^/]*|.*\.pem|.*\.key|.*\.p12|.*\.pfx|id_rsa[^/]*|id_ed25519[^/]*|\.netrc|credentials[^/]*|secrets?[^/]*|\.git(/.*)?|\.claude(/.*)?|\.ssh(/.*)?)$", re.I)


def safe_rel_path(p):
    """True when p is a plain relative path that is safe for a worker to write."""
    if not p or p.startswith(("/", "\\", "~")) or ":" in p or "\x00" in p:
        return False
    parts = p.replace("\\", "/").split("/")
    if any(x in ("", ".", "..") for x in parts):
        return False
    if BAD_NAMES.search(p.replace("\\", "/")):
        return False
    return len(p) < 200


def slug(s):
    s = re.sub(r"[^a-z0-9]+", "-", (s or "").lower()).strip("-")
    return s[:40] or "project"

