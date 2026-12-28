---
name: codesearch
description: Search a codebase by meaning, with `codesearch <folder> "<what the code does>" -n 5`. Use it FIRST, before Grep or other text search, for every question about behaviour in a codebase, such as "how does checkout apply discounts", "where are invoices sent", "what decides the shipping cost" or "how does it prevent double payments". One call returns the best matching functions, which is cheaper than several text searches. Only skip it when the question contains an exact identifier, error message or the name of a library or program, or asks for every use of something; then use text search.
---

# Find code by what it does

`codesearch` ranks the functions, types and documents of a codebase by how close their meaning is to a description. It runs locally.

```sh
codesearch <folder> "<what the code does>" -n 5
```

```
src/mail/parser.rs:40-72  AlertParser.parse
    /// Reads the amount and the merchant from an alert email.
    pub fn parse(&self, email: &Email) -> Result<Alert> {
```

## When to use it

- **Start with `codesearch`** for how, where, what decides and how does it prevent questions. Everyday words such as "order", "user" or "request" are in too many places for text search.
- **Start with text search** when one word leads straight to the code, such as a function name, an error message or the name of a library or program. Also when you need every place that uses a name.

## How to use it

1. Describe one thing that the code does: `"check the admin password at login"`. A description works better than a single word. For two topics, search twice.
2. Search the root of the codebase, not a subfolder. Each folder that you search gets an index of its own.
3. Open the best results before you rely on them. The order is a guess about meaning, and there are always results, even when nothing fits. The right one is usually in the first five, but not always first.
4. Then use text search for the names you found, to see every place that uses them. `codesearch` does not find callers.
5. If nothing fits, describe it in other words, such as the effect instead of the cause, or raise `-n` to 15.

Add `--json` to get the full text of each result. It is long, so keep `-n` small.

## Good to know

- The first search in a codebase builds an index and can take from a few seconds to minutes. Allow it a long timeout. If it is interrupted, run it again and it continues.
- Later searches notice changed files on their own. There is no need for `--reindex`.
- Files that git ignores, hidden files and files above 1 MiB are not searched.
- "using keyword search only" means that Ollama is not running or the model is missing, so results are worse. Tell the user, and prefer your own text search.
