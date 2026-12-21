# Agent operations

How Claude sessions working on this repository are configured, and what is enforced by
configuration versus followed as policy. The policy itself is
`.claude/rules/resource-management.md`; this page doesn't repeat it.

## Where things live

| File | Loaded | Purpose |
|---|---|---|
| `CLAUDE.md` | Every session and cloud project thread, at start | Entry point: project facts, commands, non-negotiable rules |
| `.claude/rules/resource-management.md` | Every session and thread, at start (no `paths` filter) | Model routing, delegation, context, usage modes, guardrails |
| `.claude/agents/*.md` | Every session and thread, as subagent types | Model-pinned subagents (below) |
| `.claude/settings.json` | Local terminal / desktop sessions and single-repo cloud sessions only | `model: sonnet`, `CLAUDE_CODE_SUBAGENT_MODEL=sonnet` |
| `docs/PROJECT_STATE.md` | Read on demand (CLAUDE.md says read it first) | Active work, blockers, decisions, next steps |

## Subagents and their models

Each `model` field below is a real runtime assignment: Claude Code runs the subagent on
that model whatever the parent session runs on (unless the Agent call passes its own
`model`, or `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` is set, which this repo does not set).

| Agent | Model | Tools | Use |
|---|---|---|---|
| `Explore` | haiku | Read, Grep, Glob, Bash; no CLAUDE.md | Read-only discovery. Overrides the built-in Explore, which would otherwise run on the parent's model (Opus) |
| `systems-architect` | opus | all but Agent | Architecture, systems design, critical review; outputs a plan |
| `systems-engineer` | opus | all but Agent | Complex combat engineering, difficult debugging |
| `implementer` | sonnet | all but Agent | Routine implementation, content/asset integration, UI |
| `qa-reviewer` | sonnet | all but Agent | QA, regression, one routine review pass |
| `doc-writer` | haiku | Read, Grep, Glob, Edit, Write, Bash | Mechanical docs |

Subagents can't spawn subagents (`Agent` is removed), which prevents agent loops and
supervisor chains. Built-in `general-purpose`/`claude` agents without a `model` use
`CLAUDE_CODE_SUBAGENT_MODEL` (Sonnet) where settings `env` applies, and the parent's model
otherwise; prefer the named agents.

## The main session model (coordinator and threads)

In a Claude Code **project** (the setup used here), the coordinator's model and the
default model and effort for new threads are set in **Project settings > General**
(Coordinator; Threads). The host manages the model there
(`CLAUDE_CODE_PROVIDER_MANAGED_BY_HOST`), and cloud threads ignore a repository's
`.claude/settings.json` `model`, `env`, hooks and permissions. So the `model: sonnet` in
`settings.json` only takes effect in local or single-repository sessions. Setting
Coordinator = Sonnet and Threads = Sonnet in Project settings is a one-time manual step
(it can't be done from a repository or from inside a session).

A thread can't move itself to another model without James asking in his own words, so
Opus work inside a Sonnet thread runs through the Opus subagents above. Project docs
allow one task to run on a different model when the task asks for it; whether the
coordinator can pick a thread's model on its own is not documented, so the subagents are
the routing mechanism that is guaranteed to work.

## Validating this configuration

```sh
claude plugin validate .claude/agents   # frontmatter of every agent file parses
python3 -m json.tool .claude/settings.json
```

Agent files are read when a session starts, so a new session is the first one to see a
change. Locally, Claude Code ignores `model` in a committed `settings.json` until the folder
is trusted (the trust prompt on first open).

In a session, `/agents` and the Agent tool's list of types show the agents; `/tasks`
shows the model each running subagent uses.

## Usage telemetry

None of the session types used here exposes the plan's five-hour or weekly usage to
Claude. `/usage` exists in the terminal, and **Project settings > Usage** shows token use
by thread; neither is readable by the agent. The usage modes in the rules file therefore
run on figures James volunteers.
