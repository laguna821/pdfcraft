# Achmage PDFCraft 0.2.0 integration

Status: implementation and validation in progress (2026-11-29).

Upstream is pinned to v0.22.0, ac140f809d554981a5276d748e6193fcf4d4bdfa.
The craft-framework UI port on upstream main is intentionally outside this update.
The existing independent fork version advances from 0.1.0 to 0.2.0.

Preserve:
- Pretendard OFL fonts, Hangul editing/add-text/generated appearances, Korea1 fallback.
- Composed/jamo search equivalence, Korean word gaps.
- io.github.laguna821.AchmagePdfCraft and the existing Achmage PDFCraft storage directory.
- Windows MSI UpgradeCode 40FF4295-D141-5647-8154-EB0614264FE6.
- Update repository laguna821/pdfcraft and achmage-pdfcraft asset names.
- No ArtCraft trademark logos.

New upstream Korean UI catalogs are embedded from craft-i18n 866aff71dd63d8369eb100b9c432b5af1400c22a.
Additional fonts are pinned to craft-fonts b076417b5880bd4154bd22f00695b1d28c6bea83.
CI and release packaging run within this repository.

Validation: workspace format, type check, clippy, tests, asset attribution, parity, web compilation,
native/CLI smoke and Korean save/reopen, author persistence; platform release builds and install checks.
Completed results are recorded below after the checks run; no unchecked item is claimed as passed.

Research baseline: research:rr-e46d18e03b845d4911c7ea8749185099:aea10df4d12233cd65299c72af3edc74e5bdeccc4f1eaad0146ba7f75027b4ce
Integration research: research:rr-ab6b79640611b031dd11215d2d1629ff:ebec74d1252a30d4cdc788494b618f7fd0c9ff1f94ce3d9fc4d7d6122747007a

## Local validation before source integration

- Passed: native application and CLI build, workspace format and strict clippy.
- Passed: theme font registry regression test for all configured font families.
- Passed: 10-step Korean add-text/comment/save/reopen/render script and 8-step existing-paragraph Korean edit/save/reopen script.
- Passed: native Wayland/Vulkan launch and isolated global author setting persisted after a normal quit/restart.
- Preserved: real settings file remained byte-for-byte identical to its pre-update backup.
- Full workspace tests, asset generation/check, parity and web target are still running; source publication does not claim their completion.
- Windows installer policy and registry identities were aligned with the fork; compiled MSI checks run during release packaging.

## Whole-workspace findings and follow-up

The first full local execution passed 9,980 test cases and found 14 failures across nine test targets. The follow-up retains every test and fixes or updates the following:

- Page marks keep the original Thai/WinAnsi refusal policy. Their renderer is separate from Korean comment appearances; a dedicated predicate prevents accepting text it would replace with question marks.
- Korean Add text succeeds and round-trips; unsupported U+20000 still refuses. Plain-text document conversion retains its separate Inter-only limits.
- Flatpak source/release manifests share current update, accessibility and printing inputs and the exact translation pin, using the fork identity and bundled Pretendard notice.
- Source/update labels and monospace font ordering match this fork while preserving the existing glyph coverage checks.
- OCR scope/actions and review navigation occupy separate rows so the Exit control stays visible with Pretendard metrics. Existing keyboard/accessibility tests remain in place.

A doctest from that collection also encountered source changes made while the runner was still finishing. It is an invalid mixed-revision observation and is rerun from a stable tree.

GitHub Actions was initially rejected despite the permissions API reporting enabled. The owner explicitly re-enabled Actions; a fresh dispatch then started successfully. The temporary local Ubuntu fallback was not used for a release build.

Asset provenance generation passed: 236 repository assets, 24 dependency-bundled assets and 22 build-time fetched assets. Full corrected checks and platform packaging are pending.

## OCR fixture language correction

The corrected full collection left two copies of the OCR controls test failing. Inspection of their full accessibility trees showed the Exit button present as Korean `종료`; no clipping was demonstrated. The same compiled tests both passed under an English locale. The toolbar grouping remains a small layout refactor, not a fix for this failure. Both harnesses now explicitly select English, matching their hard-coded English label assertions. All keyboard/action assertions are retained.

The platform build candidate is 357cb8ee33e263a4c4e6e36c5ce3bbfa550744b1. The fixture-language correction changes tests only; production application inputs remain the candidate tree.
