# AGENTS.md

- I control the dev servers. You may ask me to restart them.

## Code

- Be lazy.
- Code and configuration are the source of truth for implementation behavior.
- Code is self-documenting. Do not write comments.
- Do not reinvent the wheel. Check existing tools and libraries before you propose custom code.
- When writing tests, write them before the application code.
- Not everything needs tests. Sometimes it's overkill.
- Internal tools, admin UIs, and scripts don't need the polish of public-facing services: functional and readable beats pixel-perfect, so skip custom styling, animations, extensive edge-case handling, and i18n unless asked.

## Documentation

- Do not duplicate pipeline rules, configuration values, types, or implementation details in documentation. Link to their authoritative sources.
- Keep documentation focused on rationale, consumer examples, and operator steps that code does not explain.
- Update existing documentation.

## Final report

- Only if the final report is longer than 5 lines, add a `## TLDR` section after it.
- Short reports (5 lines or fewer) get no TLDR.

<!-- model:cost-check -->

Delegation

Before starting a task, check whether it is mechanical.

Mechanical means: commands, find, find-and-replace, rename, reformat, move files, add imports, boilerplate, commit messages, grep/search, summarizing a file.

This does not include: debugging, root-cause analysis, design or architecture decisions, writing new logic, code review, security-sensitive changes, refactors that need understanding of the code, complex edits (changes where multiple pieces of code depend on each other logically), and anything with ambiguous requirements.

Rule of thumb: if the edit can't be described as one exact, self-contained change per location, it isn't mechanical.

Whole task is mechanical: spawn @quick with the full task. Don't do it yourself and don't ask me.
Part of a bigger task is mechanical: spawn @quick for that part, then continue with the rest.
Independent mechanical steps: spawn several @quick agents in parallel.

Give @quick everything it needs (paths, exact change, expected output). It has no context from this conversation.

<!-- /model:cost-check -->

<!-- headroom:memory-instructions -->

## Memory

Use the `headroom_memory` MCP server for persistent cross-session knowledge.

**Before** answering questions about prior decisions, conventions, project context,
architecture, user preferences, org info, codenames, debugging history, or anything
from past sessions — call `memory_search` first.

**After** making durable decisions, discovering conventions, or learning important
facts — call `memory_save` to persist them for future sessions.

Memory is your first source of truth for anything not visible in the current conversation.

<!-- /headroom:memory-instructions -->

<!-- headroom:serena-instructions -->

## Serena — Symbol-First Code Navigation

Serena's MCP tools expose this project's code as a symbol graph backed by a
language server. **Prefer these tools over reading whole files** — they return
only the code you need, cutting context usage sharply. Read a file end-to-end
only when a symbol view is insufficient (non-code files, or when you need the
surrounding glue).

### Preferred workflow

- `get_symbols_overview(<file>)` — list a file's top-level symbols before opening it.
- `find_symbol(<name>)` — fetch a symbol's definition/body instead of reading the file.
- `find_referencing_symbols(<name>)` — find call sites / usages instead of grepping.
- `find_declaration(<name>)` — jump to where a symbol is defined.

## Rule

Reach for a symbol tool first; fall back to reading a whole file only when the
symbol view does not answer the question.

<!-- /headroom:serena-instructions -->
