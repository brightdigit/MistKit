# Sources

Everything the outline and script are built from.

| Source | Location | Notes |
|--------|----------|-------|
| Article | [`Sources/MistKit/Documentation.docc/CloudKitAsYourBackend.md`](../../../Sources/MistKit/Documentation.docc/CloudKitAsYourBackend.md) | Written form of the talk, revised against the iOSDevUK recording; follows slide order |
| Slides (PDF) | [CloudKit-Backend-iOSDevUK.pdf](https://github.com/brightdigit/MistKit/releases/download/1.0.0-beta.5/CloudKit-Backend-iOSDevUK.pdf) | Attached to the `1.0.0-beta.5` release (~12 MB); see [`iOSDevUKTalk.md`](../../../Sources/MistKit/Documentation.docc/iOSDevUKTalk.md) |
| iOSDevUK recording | `audio/iosdevuk-2026-cloudkit-backend.m4a` *(local, gitignored)* | 38:49 · M4A (AAC LC, 48 kHz mono, 19 MB) · recorded 2026-09-09 at Aberystwyth University; kept out of git per [`.gitignore`](../.gitignore) |
| Swift Craft recording | TODO | |
| Transcript | [`transcript/iosdevuk-2026.srt`](transcript/iosdevuk-2026.srt), [`transcript/iosdevuk-2026.txt`](transcript/iosdevuk-2026.txt) | Transcribed locally with `mlx-whisper` (`whisper-large-v3-turbo`) and proofread for technical terms |
| Links shown in the talk | Article § "Links" | Reuse for the YouTube description |
| Blog: Rebuilding MistKit with Claude Code | [part 1](https://brightdigit.com/tutorials/rebuilding-mistkit-claude-code-part-1/), [part 2](https://brightdigit.com/tutorials/rebuilding-mistkit-claude-code-part-2/) | |

## Demo / B-roll sources in this repo

- [`Examples/MistDemo`](../../../Examples/MistDemo) — CLI, macOS app and web demo
- [`Examples/BushelCloud`](../../../Examples/BushelCloud) — server-to-server sync, GitHub Actions deployment
- [`Examples/CelestraCloud`](../../../Examples/CelestraCloud) — RSS sync, query filtering and sorting
- [`openapi.yaml`](../../../openapi.yaml) — the spec
