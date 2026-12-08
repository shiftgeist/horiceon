---
name: create-ticket
description: Draft, rewrite, or review Jira tickets in the igus CTH style, including summaries, descriptions, and acceptance criteria. Use for requests to write a Jira ticket, Story, Bug, Task, or Spike, or to improve an existing ticket's wording.
---

# Jira ticket writing

Always write tickets in English, regardless of the request language. Keep the labels `Description` and `AC`. Return the Jira summary separately from the description body. Draft by default; publish only when asked, using the project's Jira tooling.

## Standard ticket

Keep the ticket as short as possible while still making it clear how to implement and verify. Omit details that do not affect either.

- **Summary:** Name the affected feature and the requested change in one line.
- **Description:** In one or two sentences, state what needs to change and where. Add context only if it affects the work. Link to the exact design, test page, or related ticket when available.
- **AC:** State what someone can observe to confirm the ticket is done. One sentence is enough for one outcome. Use separate bullets for independent outcomes. Include relevant conditions and expected results.
- **TLDR:** End every Jira body with a one-sentence recap of the ticket. Place it last, after `Open questions` if present.

Use plain labels on their own lines in the Jira body:

```text
Description
Resetting search leaves the query in the search field.

AC
Resetting search clears the search field.

TLDR
Resetting search clears the query from the search field.
```

## Adjust to the work

- **Story or Task:** Describe the desired change directly. A user-story sentence is optional.
- **Bug:** Give the observed behavior and the relevant trigger; put the expected behavior under `AC`. Add reproduction steps if the trigger is unclear.
- **Spike:** State the question to resolve and the expected output, such as a recommendation with trade-offs.
- **Larger ticket:** Use short bullet groups for requirements or scenarios when they improve readability. Keep the acceptance criteria easy to find.

Draft first, even when information is missing. If unresolved questions affect scope, implementation, or acceptance, include them in the ticket body under `Open questions` as unchecked items, e.g. `- [ ] How can we do ABC?`. Refine the draft once the user answers: update the relevant text and remove resolved questions. Omit the section when no questions remain. The `TLDR` label and its recap always remain the last part of the body, even when `Open questions` is present.

Never invent requirements, links, or credentials, and never copy credentials from a source ticket. Empty and placeholder-only tickets are not style examples.

Style reference: CTH tickets created by Lars Hendrik Jansen, including CTH-705 for a concise task, CTH-695 for a spike, and CTH-533 and CTH-554 for longer specifications.
