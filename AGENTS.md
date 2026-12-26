# AI Agent Guide for DieVix

## Project Overview
DieVix is an industrial Windows desktop application (Delphi 12.2 Athens VCL + Firebird 5.0) for rotary die & keyline management in label converting. It computes all dimensions in integer micrometres to eliminate floating-point precision errors, supporting 16 cylinder fleet sizes and press compatibility matrix.

## Repository Structure
- `src/` - Core application code (Engine, Domain, Database, Repositories, Services, Forms)
- `tests/` - DUnitX test suite with `build_and_run_tests.bat` for CLI execution
- `migrations/` - Firebird 5.0 SQL versioning scripts (V001-V015+)
- `reports/` - VittixReport templates (vrt) for Job Cards, catalogs, fleet matrix
- `docs/` - Architecture specs, server/client deployment guides
- `bin/` - Compiled executables output folder

## Build & Test
- **Desktop App**: `build_app.bat` → produces `bin\DieVix.exe`
- **Admin Tool**: `build_admin.bat` (for schema migrations)
- **Test Suite**: Copy `DieVixTests.ini.example` to `DieVixTests.ini`, then run `tests/build_and_run_tests.bat` (requires disposable Firebird DB; tests abort if production data is detected)
- **Calc Tests Only**: `tests/build_and_run_calc_tests_win64.bat` (standalone, no Firebird)

## Coding Conventions
- PascalCase for identifiers; T- prefix for types, F- for private fields, A- for routine parameters
- Integer micrometre (`Int64`) throughout engine calculations; UI/DXF display in `mm` as `Double`
- **Pure Pascal Calculation Engine** (zero VCL/DB dependencies) - all math in `src/Engine/DieVix.CalculationEngine.pas`
- Magic numbers forbidden; use constants from settings (`STANDARD_PITCH_UM`, `MIN_AROUND_GAP_UM`, `HARD_BLOCK_GAP_UM`)
- Follow Delphi coding style, 4-space indentation

## Rules for Agents
- **NEVER** commit, push, or run destructive git commands (rm -rf, git rm, commit --allow-empty). Use `git add`/`git commit` only to modify tracked files in-place.
- **NEVER** modify binary/generated files (`bin/*`, `dievix.zip`), database files (`.fbk`, `.fdb`), vendor folders (`node_modules`), or auto-generated schema (`src/Database/DieVix_Schema_Firebird5.sql`).
- **NEVER** edit released migrations in `migrations/`; always add new versioned scripts following `V00x__<description>.sql` naming. Regenerate consolidated schema with `scripts/regenerate_schema.bat` if needed.
- Keep changes minimal and scoped strictly to requested task. Use feature branches; pull request focused on single issue/feature.
- Always summarize modified files (path + line count) after edits. Verify test suite passes for database/integration changes.

## Special Notes
- Database credentials saved in `DieVix.ini` use DPAPI protection; local ini files must remain untracked.
- Test isolation enforced: disposable DB names (`*disposable` or `*test`) and prefix escaping (`ZZTEST-` serials, `ZZTEST` codes).
- Migration lock required for schema writers; pre-migration backup + migration lock held during V016/V017+ role-based migrations.
