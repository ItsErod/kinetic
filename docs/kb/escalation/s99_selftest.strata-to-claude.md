# Escalation s99_selftest: s99_selftest

- job: s99_selftest
- title: s99_selftest
- file: godot/scripts/util/escalation_selftest.gd
- from: strata
- to: claude
- at: 2026-12-13 22:15 Toronto time
- attempts_on_strata: 2
- last_error: gate failed twice
- chain: m1 > m5 > strata > claude

## Spec

FILE: godot/scripts/util/escalation_selftest.gd
Escalation self test only, do not build.
