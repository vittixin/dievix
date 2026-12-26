# DieVix - Rotary Die & Keyline Manager

> **Precision in Every Repeat.**  
> Industrial rotary tooling management, keyline optimization, and press compatibility system for label converting.

---

## 1. System Overview

**DieVix** is a high-performance Windows desktop application built with **Delphi 12.2 Athens (VCL)** and **Firebird 5.0**. It eliminates floating-point rounding errors in label rotary die layout planning by computing all dimensions in exact integer micrometres ($\mu\text{m}$).

### Core Capabilities
- **Integer Micrometre Precision:** $1/8"$ circular pitch is exactly $3,175\text{ }\mu\text{m}$, eliminating $2.99999999\text{ mm}$ false rejections. All mathematical rounding uses commercial round half away from zero.
- **Shop-Floor Tolerance Strategy:** Standard $\ge 3.000\text{ mm}$ approval; warning with required override reason for legacy $2.400 - 2.999\text{ mm}$ tooling; hard mechanical block for $< 2.400\text{ mm}$ (when configured). Single source of truth driven directly by the calculation engine and database settings.
- **Cylinder Fleet Management:** Direct support for the 16 fleet sizes: **66, 68, 72, 76, 82, 86, 90, 94, 96, 98, 102, 106, 112, 120, 126, 132 Teeth**.
- **Machine Fleet Matrix:** Interactive 2D cross-tab matrix connecting printing presses to supported cylinder tooling.
- **Keyline & Stepping Calculator:** Automatic multi-up stepped layouts, press web fit verification, and 2D vector CAD export (DXF and SVG).
- **Master Data Registries:** Standardized Media Substrates (Face & Liner layer separation), Customer accounts, Machine press specifications, and Die Status codes.
- **Audit History & Safeguards:** Comprehensive change auditing capturing the active Windows user, non-destructive tooling archiving, and foreign-key integrity preserving audit logs upon tooling deletion.
- **Database Architecture:** Firebird 5.0 with FireDAC supporting both **Server mode** (LAN multi-user) and **Embedded mode** (single workstation).

---

## 2. Repository Layout

```
DieVix/
├── docs/
│   └── DIEVIX_DESIGN_SPECIFICATION.md   # Complete architecture & design blueprint
├── migrations/
│   ├── V001__initial_schema.sql         # Core Firebird 5.0 schema & DDL
│   ├── V002__seed_fleet_and_masters.sql # Seed data for 16 cylinders, settings, presses
│   ├── V003__die_inventory_extension.sql# Phase 3 Die inventory, physical storage, and audit trail
│   ├── V004__die_archive_and_safety.sql # Phase 5 Safe tooling archiving & deletion safeguards
│   ├── V005__fix_pitch_and_gap_policy.sql # Pitch consistency, division scale, dynamic gap view
│   ├── V006__audit_log_integrity.sql    # Non-cascading FK & audit history preservation
│   ├── V007__reconcile_gap_policy_and_audit_fk.sql
│   ├── V008__audit_serial_and_pool_gap_policy.sql
│   ├── V009__flatbed_die_inventory.sql
│   ├── V010__schema_version_checksum.sql
│   ├── V011__die_gap_status_and_precision.sql
│   ├── V012__live_gap_policy.sql
│   ├── V013__hard_block_default.sql
│   ├── V014__enforce_cylinder_pitch.sql
│   └── V015__catalog_gap_snapshot.sql
├── reports/
│   ├── die_tooling_card.vrt             # Job Bag Card template with Barcode/QR, geometry, substrate
│   ├── die_register_catalog.vrt         # Tooling inventory register catalog report template
│   └── cylinder_fleet_matrix.vrt        # Press cylinder matrix & tooling availability template
├── scripts/
│   ├── regenerate_schema.bat            # Rebuilds consolidated schema from migrations
│   └── regenerate_schema.ps1            # PowerShell engine for schema concatenation
├── src/
│   ├── Engine/
│   │   └── DieVix.CalculationEngine.pas # Pure Pascal integer micrometre engine (Zero UI/DB dependency)
│   ├── Domain/
│   │   └── DieVix.Domain.pas            # Domain entities, records, and repository interfaces
│   ├── Database/
│   │   ├── DieVix_Schema_Firebird5.sql  # Consolidated DDL script (Auto-generated from migrations/)
│   │   └── DieVix.ConnectionManager.pas # FireDAC connection manager & transactional migration runner
│   ├── Repositories/
│   │   └── DieVix.Repositories.pas      # FireDAC repository implementations with parameterized SQL
│   ├── Services/
│   │   ├── DieVix.MasterDataService.pas # Master Data application service & business integrity guards
│   │   ├── DieVix.DieService.pas        # Die tooling service, live calculations, duplicate detection
│   │   ├── DieVix.KeylineService.pas    # Keyline generator service, DXF/SVG export, stepping & margins
│   │   ├── DieVix.ReportService.pas     # VittixReport reporting service, vector PDF & Excel XLSX exports
│   │   └── DieVix.BackupService.pas     # Database & Report Backup Service (gbak, hot copy, ZIP, manifests)
│   └── Forms/                           # VCL Forms & DFM resources
│       ├── frmMain.pas / .dfm           # Modern desktop shell & KPI dashboard
│       ├── frmAuditLog.pas              # Read-only audit log viewer (rotary & flatbed history)
│       ├── frmDieRegister.pas / .dfm    # Searchable & filterable Die Master Register with print actions
│       ├── frmDieEditor.pas / .dfm      # Die tooling editor with live calculations & Job Card printing
│       ├── frmKeylineCalculator.pas/.dfm# Interactive keyline calculator & CAD/vector export interface
│       ├── frmCylinderMaster.pas / .dfm # Cylinder fleet register
│       ├── frmMachineMaster.pas / .dfm  # Press specifications
│       ├── frmMachineCylinderMatrix.pas # 2D machine-cylinder compatibility grid
│       ├── frmCustomerMaster.pas / .dfm # Customer directory
│       ├── frmMediaMaster.pas / .dfm    # Media substrate register
│       ├── frmDieStatusMaster.pas / .dfm# Tooling statuses
│       ├── frmSettings.pas / .dfm       # Application preferences & gap policy
│       └── frmBackup.pas / .dfm         # Database & Report backup and restore console
├── tests/
│   ├── DieVixTests.dpr                  # DUnitX test suite runner
│   ├── DieVixTests.dproj                # Delphi 12 project file
│   ├── DieVixCalculationTests.pas       # Engine tests (boundary, rounding, integer fit, recommendation)
│   ├── DieVixCalculatorTests.pas        # Keyline calculation, stepping, and geometry integration tests
│   ├── DieVixDatabaseTests.pas          # Database integration & migration runner tests
│   ├── DieVixDieTests.pas               # Die tooling lifecycle, audit trail, concurrency, user capture
│   ├── DieVixReportTests.pas            # VittixReport Job Bag Card, catalog, fleet matrix & export tests
│   ├── DieVixBackupTests.pas            # Database & Report backup, restore, ZIP archive & manifest tests
│   └── build_and_run_tests.bat          # Command-line test compilation & execution
├── DieVix.dpr                           # Desktop Application project file
├── DieVix.dproj                         # Delphi 12 project file
├── DieVix.ini.example                   # Database connection settings template
├── build_app.bat                        # Desktop application build script
├── CONTRIBUTING.md                      # Architecture rules & developer contribution guide
└── LICENSE                              # MIT License
```

---

## 3. Database Initialization & Configuration

### Firebird 5 Setup
DieVix uses Firebird 5.0 (`DIEVIX.FDB`) with `UTF8` character set and `NUMERIC(9,3)` / `NUMERIC(18,3)` dimension storage.

#### Server/client setup and administrator migrations

See [Server and client deployment](docs/SERVER_CLIENT_DEPLOYMENT.md) for server
initialization, per-user roles, workstation setup, upgrades and scheduled backups.

Build the desktop application with `build_app.bat` and the administrator tool
with `build_admin.bat`. Normal workstation startup verifies schema history without
writing it. Apply upgrades using a separate administrator configuration:

```cmd
DieVixAdmin.exe --config C:\DieVix\DieVixAdmin.ini --migrate
```

The administrator tool creates a pre-migration backup and holds a database-wide
migration lock. New migrations V016 and V017 add operator/read-only roles and
attribution of operator writes to authenticated Firebird users. Existing released
migration files remain unchanged. For standalone embedded use, select Embedded in
the connection setup screen and use a local database path.

---

### Connection Configuration (`DieVix.ini`)
Run `DieVix.exe --setup` to test and save a connection, or start from `deployment/DieVix.client.ini.example`. Use `--config <path>` to select an explicit INI:
```ini
[Database]
Mode=Server
Server=DIEVIX-SERVER
Port=3050
Database=DIEVIX
UserName=dievix_operator
Password=
VendorLib=C:\Program Files\Firebird\Firebird_5_0\fbclient.dll
CharacterSet=UTF8
Timeout=15
```

> [!WARNING]
> **Credentials:** Saved passwords use Windows DPAPI protection (`DPAPI:` values), tied to the Windows account and machine. Legacy plaintext values remain readable for compatibility; save configuration to protect them. Keep `DieVix.ini` private and out of version control.

---

## 4. Building and Running

### Build Desktop Application
```cmd
build_app.bat
```
Produces `bin\DieVix.exe`.

Build scripts share `scripts\delphi_env.bat`. Set `DELPHI_ROOT` to override the
Delphi installation directory and `VITTIX_REPORT_ROOT` to override the directory
containing the VittixReport Pascal sources. Advanced overrides are `DCC`,
`DELPHI_LIB`, `DUNITX_SRC`, `VITTIX_REPORT`, and `VITTIX_DBGRID_ROOT` (the sibling
VittixDBGridController checkout). The defaults retain the Delphi 12 installation
and sibling VittixReport and VittixDBGridController checkouts.

Startup requires a populated `migrations` folder so schema compatibility and
applied migration checksums can be verified. Missing, empty, or malformed migration
directories stop startup with an error.

### Build & Run Automated Test Suite
Before running the tests, copy `DieVixTests.ini.example` to `DieVixTests.ini` (which is gitignored) and configure a dedicated disposable test database.
```cmd
copy DieVixTests.ini.example DieVixTests.ini
cd tests
build_and_run_tests.bat
```
> [!IMPORTANT]
> **Test Safety Guard:** The test runner startup guard verifies that the database path in `DieVixTests.ini` contains `disposable` or `test` (case-insensitive) and is distinct from the production database specified in `DieVix.ini`. If either condition is not met, execution halts immediately with a non-zero exit code to guarantee real data is never touched.

Compiles and executes the DUnitX suite covering calculation math, integer micrometre precision, commercial rounding, database repositories, migration runner atomicity, die tooling lifecycle, duplicate detection, optimistic locking, gap validation, VittixReport reporting architecture (Job Bag Cards, master register catalogs, and machine fleet matrix with native vector PDF & Excel XLSX exports), and full database & report backup/restore services (Firebird .fbk gbak streams, online physical snapshots, ZIP report replication, corruption guards, and bundle manifests).

`tests\build_tests_win64.bat` compiles the full suite for Win64 without running it;
`tests\build_and_run_tests_win64.bat` builds and runs it. Database tests require a
Firebird client DLL matching the test executable architecture: 32-bit for Win32,
64-bit for Win64. Configure `VendorLib` in `DieVixTests.ini` accordingly.

`tests\build_and_run_calc_tests_win64.bat` runs the standalone calculation tests
without Firebird. Calculation APIs default to a 2.4 mm hard block; pass an explicit
zero to disable it. The keyline service and die save validation use the same
calculation engine for gap classification.

### Regenerate Consolidated Schema
To regenerate `src/Database/DieVix_Schema_Firebird5.sql` after adding or updating migrations in `migrations/`:
```cmd
scripts\regenerate_schema.bat
```
*(Note: `DieVix_Schema_Firebird5.sql` is auto-generated. Do not edit it directly.)*

---

## 5. Contributing & License

- See [CONTRIBUTING.md](CONTRIBUTING.md) for architecture rules, calculation engine constraints, and coding standards.
- Distributed under the [MIT License](LICENSE).

New installations use a 2400 micrometre hard-block default. Upgrades preserve configured
thresholds, including zero (disabled), and do not rewrite existing dies. V012
classifies catalog and report data using live settings. V014 enforces cylinder
pitch consistency on future writes. See [migration recovery](CONTRIBUTING.md).
