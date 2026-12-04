## CV00M - Install the 3-tool system in cavallo-mobile (manual) - STATUS: VERIFIED (2026-12-04)

PART / STATUS: CV00M / VERIFIED (manual setup, no GPT and no Claude message)

SUMMARY
Same setup as CV00B in cavallo-app, done by hand in cavallo-mobile: the three
tools, the mobile part list and the progress directory. No product code touched.

FILES
- tools/collect.py, tools/apply_edits.py, tools/progress.py - copied unchanged
  from cavallo-app/tools. md5 identical: collect 9ac2c8cc22b0717234e82a4e09385394,
  apply_edits 896516ab658e05997d995671a8de5422, progress ac98ab025018e11635eec173139d9225.
- docs/PARTS.json - the 8 mobile parts in plan order: CV00M, CT2, CT3, IM4, IM5,
  IM6, IM7, CN2, with the deps from the plan.
- docs/progress/ - created by `python tools/progress.py --init` (8 parts).
- .gitignore - added handoff/.

INTERFACES (what later parts rely on)
- Branch per part: part/<ID>. Reports in docs/progress/<ID>.md.
- `python tools/progress.py --status | --next | --add-report FILE | --set PART STATUS`.
- `python tools/collect.py` builds the context bundle; `python tools/apply_edits.py`
  applies MT-PATCH v1 answers saved to handoff/<ID>_claude.txt.

DECISIONS
- Tools copied from cavallo-app rather than the mantegle repo: CV00B already put
  them there byte-for-byte, and the plan requires the three to stay identical
  across repos.

TESTS (run by the applier on Linux, python3)
- python tools/progress.py --status -> prints the 8 mobile parts, all TODO before
  this part was marked VERIFIED.
- python tools/collect.py --selftest -> SELFTEST OK
- python tools/apply_edits.py --selftest -> SELFTEST OK
- python tools/progress.py --selftest -> SELFTEST OK
NOT RUN: nothing platform-specific here; no Flutter or Django command is involved.

CARRY-OVER: none.
RISKS
- The tools carry their mantegle defaults for repo paths; collect.py reads the
  mobile tree through the same --root/--paths contract used in cavallo-app.
- Mobile parts still need `flutter analyze` / `flutter test`, which are Windows
  side (Ahmed) - not runnable in the applier environment.
