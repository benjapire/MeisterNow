# SalsaNOW — our own version (fork-ready tree)

A fork-ready copy of the upstream **SalsaNOW** source (+ our reimplementation artifacts).

## Layout
- `MeisterNOW/` — the .NET Framework 4.8 source project (copied from upstream `master`,
  assembly `MeisterNOW` v26.11.20.0).
- `BUILD.md` — how to build it (requires Windows + MSBuild; GitHub Actions recipe included).
- `SELFHOST.md` — how to stand up our own server/config side and re-brand the endpoints.
- `server/` — JSON schema templates for every remote config the app consumes.

## Two ways to use this
1. **Rebuild the same app** — build `MeisterNOW.sln` (BUILD.md), swap endpoints via
   `SELFHOST.md` if we want independence from upstream.
2. **Reimplement from scratch** — use the per-module map in `../SalsaNOW-build-blueprint.md`
   §3 as the porting guide; this tree's source is the reference.

## Important constraint
Windows-only (.NET Framework 4.8 + WinForms + COM + kernel32/ntdll interop). Cannot be
compiled on macOS.