# ADR 0002: Driver instructions are limited to 200 characters

- **Status**: Accepted
- **Date**: 2026-12-21
- **Feature**: specs/002-stop-instructions (Screen 2, Instructions)
- **Changes**: the design's counter "/250" and spec FR-016/FR-017 (spec clarification, planning
  session 2026-12-21)

## Context

The design shows a counter "n/250" under the instructions field, and `backend/API.md` says
`instructions` "accepts up to 250 characters". The staging service keeps only the first 200 and
drops the rest without any error (`String(instructions).slice(0, 200)`, D16 in
`docs/api-notes.md`). A 230-character text sent on 2026-12-21 came back with 200 characters.

`slice` counts UTF-16 code units, not what a person sees as characters, so an emoji such as 👍 uses
2 of the 200.

## Problem

If the app allowed 250 characters, the driver would silently receive a shorter text than the
dispatcher wrote. Nobody would notice until a delivery went wrong.

## Decision

- The field accepts at most **200** characters, and the counter reads "n/200".
- Length is measured the way the service measures it: UTF-16 code units
  (`InstructionsPolicy.length`). The counter shows the same number as the limit check.
- Text is cut on a grapheme boundary, so an emoji is never split in half
  (`InstructionsPolicy.fit`). This can leave a text 1 unit under the limit.
- The limit lives in one constant, `InstructionsPolicy.maxLength`
  (`lib/domain/services/instructions_policy.dart`). The formatter, the counter text and the
  validation all read it.
- After `POST /v1/routes`, the echoed text is compared with what was sent. A mismatch is logged as
  a contract violation with the stop id and lengths only (instructions can contain personal data).

The user chose this option over "keep 250 and accept truncation" and "show 250 but block Finish
above 200".

## Rationale

The constitution makes the running service the source of truth (Principle II). What the driver
reads matters more than the number printed under the field. The design is otherwise unchanged.

## Consequences

- One visible difference from the design: "/200" instead of "/250" (`docs/decisions.md`).
- Emoji-heavy texts hold fewer visible characters than 200.
- **Going back to 250**: once the service keeps 250, change `InstructionsPolicy.maxLength` to 250
  and update FR-016/FR-017 and the tests that pin 200. Nothing else depends on the number.
