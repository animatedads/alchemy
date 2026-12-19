# Changelog

## 0.1-dev1 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

First build of the Cornerman Teach client: capture rules, teach window over DevTools, Teach Terminal
(local server, WebSocket, pty4j, prompt marks), protocol dialogue masking, outbox, run log, jpackage script.
Speech-to-text, pairing and upload are not in this build.

## 0.1-dev2 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

Speech-to-text narration (sealed TT21-TT27): Vosk 0.3.45 offline, off by default, push-to-talk (button or F8),
restricted command grammar, narration as NOTE with spoken-number masking (including misheard digits), mic
muted on secret-field focus and on password prompts (echo off in line mode, probed on the pty's slave).
Speech controls on the terminal page and the teach-window panel; narration in captures.
