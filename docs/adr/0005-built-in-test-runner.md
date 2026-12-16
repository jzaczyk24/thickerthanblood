# 0005: Small built-in test runner instead of a test addon

Status: Accepted (2026-12-16)

## Context
We want automated tests from day one, runnable headless in CI. GUT and gdUnit4 are
capable but add an addon dependency that must track engine versions. The brief asks to
avoid unnecessary dependencies.

## Decision
- `tests/run_tests.gd` (a `SceneTree` script) discovers `tests/unit/test_*.gd`, runs each
  `test_*` method on a fresh instance of a `TestCase` subclass, supports `await`, and
  exits non-zero on failure.
- Integration tests instance real scenes, drive real input actions
  (`Input.action_press`) and step real physics frames.

## Consequences
- About 120 lines of test code we own. No mocking, parameterised tests or editor
  panel.
- If tests outgrow it, migrating to gdUnit4 or GUT is mechanical (same method-per-test
  shape).
