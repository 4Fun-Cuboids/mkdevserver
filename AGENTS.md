# Agent Guidelines

These rules are common to mkdevserver and every plugin in `plugins/`. Each plugin's own `AGENTS.md` or `CLAUDE.md` adds its specifics.

Write **CRISP** code ([Bitfield Consulting — CRISP code](https://bitfieldconsulting.com/posts/crisp-code)):

- **Correct** — Above everything else, the code must actually work and handle edge cases properly. Never sacrifice correctness for brevity or skip verifying tests and runtime behavior.
- **Readable** — Remove everything that makes code hard to understand. Clear names, logical flow, no cramped one-liners or unnecessary helper indirection.
- **Idiomatic** — Follow the conventions of each repo's language and tools to minimize cognitive friction.
- **Simple** — Prefer direct, frugal code over premature abstraction or clever tricks. Some repetition is better than an unnecessary abstraction.
- **Performant** — Last in priority after correctness and simplicity, but still exercise mechanical sympathy (avoid wasteful allocations, blocking the server main thread, or sloppy data structures).

## Software Design

Follow *A Philosophy of Software Design* (John Ousterhout):

- **Fight complexity** — Optimize for low cognitive load, minimal change amplification, and zero unknown unknowns; design strategically rather than patching tactically.
- **Deep modules** — Prefer small, simple interfaces backed by substantial functionality; avoid shallow wrappers and pass-through methods.
- **Pull complexity downward** — Hide implementation details inside modules so callers stay simple.
- **Define errors out of existence** — Shape APIs and defaults so edge cases work naturally instead of proliferating error branches.
- **Useful comments only** — Comment intent, invariants, and non-obvious why; never restate what the code already says.

## Conventions

- **Commits:** Prefix every commit message with `vibe:` (e.g. `vibe: Fix recipe reload`).
- **Git author:** The person you work for, as both author and committer (set `user.name` and `user.email`). Ask them for their name and email if you don't know them.
- **Workflow:** Commit straight to the default branch, one commit per change. No branches, no pull requests. Ask the owner before each commit so they can react.
- **Review:** Show a change as "Step N of M": one small inline diff per message, then 1-3 plain sentences on what it does and why. Wait for the owner's OK before the next step.
- **No AI traces:** Never attribute work to an AI. No `Co-Authored-By` or other trailers, no AI mentions or links in commits, code, comments, or docs.
- **Minimalistic style:** Keep code, comments, docs, and file count lean. Avoid wall-of-text slop, boilerplate, and unnecessary classes — preserve the minimal flavor of the codebase.
