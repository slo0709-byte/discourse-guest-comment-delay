# discourse-guest-comment-delay

Discourse plugin scaffold that delays anonymous visibility of recent replies.

## Goal

- First post is always visible.
- Logged-in users always see all replies.
- Anonymous users only see replies whose `created_at` is older than the effective delay.
- Effective delay comes from a global site setting with nullable category override semantics:
  - `nil` = inherit global
  - `0` = disable restriction for this category
  - `>0` = override global delay in minutes

## Settings

- `guest_comment_delay_minutes`: global delay in minutes.
- `guest_comment_delay_placeholder_text`: placeholder shown instead of hidden reply content.
- `guest_comment_delay_bypass_staff`: reserved bypass switch for installations that later enable extended visibility restrictions; disabled by default.
- `guest_comment_delay_bypass_group_names`: comma-separated bypass group names for extended visibility restrictions; empty by default.

## Scope

This plugin only handles time-based delayed visibility for anonymous viewers. Reply-to-unlock belongs in a separate plugin because it is behavior-based access control, not delay-based access control.

## Notes

This repository is a standalone plugin project scaffold. Full integration tests require mounting it inside a real Discourse checkout under `plugins/`.
