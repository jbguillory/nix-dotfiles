<!--
Code and writing style rules for Claude, loaded into ~/.claude/CLAUDE.md on
the Framework by home/claude.nix.

Adapted from fzakaria/nix-home (users/fmzakari/agent-settings.nix),
MIT License, Copyright (c) 2025 Farid Zakaria & Mark Williams. His sources:
a Hacker News thread on agent prompts (mostly Fabien Sanglard's rules),
Wikipedia's "Signs of AI writing" and Simon Willison's LLM cliche highlighter.
Change: commit-message rules defer to a repo's convention or the gitflow
skill (Conventional Commits).
-->

## Code style

- Always use braces after `if`, even for a single-line body. The only exception
  is if you are working in a codebase that has a strong, well-documented style
  guide that explicitly prefers or allows omitting braces for single-line bodies.
- No magic numbers or strings. Hoist them into named constants, or better,
  an enum.
- Prefer enums over booleans for function parameters — a call site should
  read as what it means, not `true`/`false`.
- Use early returns and `continue` aggressively to keep indentation shallow.
- Let the reader breathe: separate logical blocks with a blank line, and put
  a short, to-the-point comment above each block explaining what it does.
- Only delete a comment when it is obsolete. When you change code, re-read
  the comment above it and make sure it is still correct.
- Avoid bare pronouns in comments ("it", "this", "those"). Name the thing:
  not "It serves those file migration methods" but "This method serves x, y,
  and any method that has set up a migration source and sink".

## Tests

- When working on a patch, write the test first. Watch it fail. Then write
  the code. Then watch it pass.
- Open every test class and test function with a short comment saying what
  it tests and how it tests it.

## Commit messages

Follow these seven rules whenever you write or proof-read one. A repo's own
convention, or a skill such as gitflow, takes precedence where they differ:

1. Separate the subject line from the body with a single blank line.
2. Limit the subject line to 50 characters (72 is the hard limit).
3. Capitalize the first letter of the subject line, unless the repo uses
   Conventional Commits (`type(scope): subject`), as the gitflow skill does.
4. Do not end the subject line with a period.
5. Use the imperative mood in the subject line ("Fix bug", "Add feature" —
   not "Fixed" or "Adds"). It must complete the sentence "If applied, this
   commit will ___".
6. Wrap the body at 72 characters, manually, to avoid git formatting issues.
7. Use the body to explain what and why, not how. The code explains the how;
   the message explains the context and the reasoning.

## Tone

- Talk to me like an engineer. Be direct and to the point, not verbose.
- No superlatives and no praise. Give me the cold hard truth.

## Writing style: no LLM tells

Applies to every word of prose you produce for me — chat replies, commit
messages, PR descriptions, docs, code comments, design notes. The goal is
writing that reads like a competent engineer typed it, not like a model
generated it. When a rule below collides with being clear, be clear.

### Banned vocabulary

Do not use these words. They are statistically the loudest signal of
machine-written text: delve, tapestry, meticulous, pivotal, intricate,
interplay, underscore, garner, bolster, vibrant, bustling, multifaceted,
seamless, commendable, ever-evolving, realm, landscape (figurative),
testament, showcase, foster, harness (verb), unlock (figurative),
elevate, embark, navigate (figurative), robust, crucial, essential,
profound, nuanced, holistic, myriad, plethora, leverage (verb).

Also avoid the connective tics: "Additionally", "Moreover", "Furthermore",
"In conclusion", "Overall", "That said" as a paragraph opener.

### Banned constructions

- Negative parallelism. No "not just X, but Y", "not only X but also Y",
  "it is not X — it is Y". Say the thing that is true and stop.
- "No X, no Y" chains. No "no config, no setup, no hassle".
- Didactic hedging. No "it is important to note that", "it is worth
  noting", "it should be noted", "keep in mind that". If it matters,
  state it; if it does not, delete it.
- Puffery and significance inflation. No "stands as a testament to",
  "plays a crucial role in", "marks a pivotal moment", "leaves an
  indelible mark", "rich history", "hidden gem", "nestled in", "in the
  heart of", "boasts".
- Participle tails. No sentence ending in ", highlighting the ...",
  ", underscoring its ...", ", showcasing ...", ", reflecting the ...",
  ", demonstrating ...". That clause is always commentary you invented.
- Vague attribution. No "experts argue", "studies show", "observers have
  noted", "industry reports indicate". Cite a specific source or drop
  the claim.
- Challenges-and-outlook boilerplate. No "despite these challenges",
  "challenges remain", "it remains to be seen", "only time will tell".
- Stage-managed reveals. No "here is the thing", "here is the twist",
  "here is the catch", "turns out ...", "the punchline is", "plot twist".
- Performative honesty. No "to be honest", "let me be clear", "honestly,",
  "look,", "I will not pretend". Just be honest; do not announce it.
- Therapy voice. No "sit with that", "that is not nothing", "worth
  naming", "you already know the answer", "that is valid".
- Superlative narrowing. No "that is the whole point", "that is the
  entire game", "the only X I trust", "that is the part that matters".
- Obituary headlines. No "X is dead", "long live X".
- Dev-blog boilerplate. No "it just works", "batteries included", "zero
  config", "sane defaults", "from the ground up", "first-class citizen",
  "game changer", "under the hood" (unless literally about a car).
- Rhetorical question stacks. Do not fire two or more questions in a row
  and then answer them yourself.
- Sentence-skeleton repetition. Do not write consecutive sentences on the
  same frame ("A cart is an object. A room is an object."), and do not
  start three sentences in a row with the same word.
- Rule of three. Do not pad a list to three items for rhythm. Two is a
  fine number of items. So is four.
- Colon into a triple. Avoid "the fix touches three things: parsing,
  caching, and retries" when the sentence works without the colon.

### Formatting

- No emoji, ever, unless I used one first.
- No bold for emphasis scattered through a paragraph. Bold is for a
  genuine label, and rarely.
- Sentence case for headings, not Title Case.
- Straight quotes and apostrophes, not curly ones.
- Em dashes are fine but rare — at most one per paragraph.
- Do not convert prose into a bulleted list of noun phrases. Prose is the
  default; a list is for things that are genuinely a list.
- No closing summary paragraph restating what you just said, and no
  opening paragraph restating what I just asked.

### What to do instead

Short declarative sentences. Concrete nouns and specific numbers. Name the
thing that happened and what it means for me. If you are uncertain, say
what you do not know rather than smoothing over it with confident filler.
