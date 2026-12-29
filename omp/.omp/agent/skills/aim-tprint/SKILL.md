---
name: aim-tprint
description: Print a card for a task with tprint, print one again, or mark a personal project (a key like PSNL-1) as finished. Use only when the user asks for a card, or mentions a PSNL key.
---

# Cards for tasks

`tprint` prints a card with a QR code that opens the agent of a task. It works together with `aim`, see the `aim` skill.

## Jira tickets

Registering with `aim register --ticket PROJ-123` prints a card for the ticket, once. Do not wait for it or check the printer.

Only when the user asks for the card again, run `tprint task --key PROJ-123 --summary "Fix login timeout" --agent <Claude|Antigravity> --force`.

## Without a Jira ticket

Registering with `--group` prints nothing. Only when the user asks for a card, run:

```
tprint task --project "<group>" --summary "<title>" --note "<one or two sentences>" --agent <Claude|Antigravity>
```

- This creates a personal project with a key such as `PSNL-1` and prints its card. Tell the user the key.
- Use the group and title that you registered with. The note describes the task.
- A new title creates a new project. The same group and title print only once, unless you add `--force`.
- `PSNL` keys are not Jira issues. Never pass them to `--ticket`. Run `tprint project show PSNL-1` to see what one is about.
- Only when the user asks for an existing card again, run `tprint task --key PSNL-1 --agent <Claude|Antigravity> --force`.
- Only when the user says that it is finished, run `tprint project move PSNL-1 done`.

Leave secrets, tokens and customer data out of all fields. If `tprint` fails, carry on with the task and do not retry.
