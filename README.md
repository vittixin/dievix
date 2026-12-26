# DieVix - Rotary Die & Keyline Manager

> **Precision in Every Repeat.**  
> Industrial rotary tooling management, keyline optimization, and press compatibility system for label converting.

**DieVix** is a production Windows desktop application built with **Delphi 12.2 Athens (VCL)** and **Firebird 5.0** supporting both embedded workstation and enterprise server/client deployment models with role-based access control and comprehensive audit trails.

---

## 1. System Overview

**DieVix** eliminates floating-point rounding errors in label rotary die layout planning by computing all dimensions in exact integer micrometres ($\mu\text{m}$). It provides industrial-grade precision with enterprise-ready multi-user database architecture.

### Core Capabilities

**Precision Calculation:**
- **Integer Micrometre Precision:** $1/8"$ circular pitch is exactly $3,175\text{ }\mu\text{m}$, eliminating $2.99999999\text{ mm}$ false rejections. All mathematical rounding uses commercial round half away from zero.
- **Shop-Floor Tolerance Strategy:** Standard $\ge 3.000\text{ mm}$ approval; warning with required override reason for legacy $2.400 - 2.999\text{ mm}$ tooling; hard mechanical block for $< 2.400\text{ mm}$ (when configured). Single source of truth driven directly by the calculation engine and database settings.

**Tooling Management:**
- **Cylinder Fleet Management:** Direct support for the 16 fleet sizes: **66, 68, 72, 76, 82, 86, 90, 94, 96, 98, 102, 106, 112, 120, 126, 132 Teeth**.
- **Machine Fleet Matrix:** Interactive 2D cross-tab matrix connecting printing presses to supported cylinder tooling.
- **Keyline & Stepping Calculator:** Automatic multi-up stepped layouts, press web fit verification, and 2D vector CAD export (DXF and SVG).
- **Master Data Registries:** Standardized Media Substrates (Face & Liner layer separation), Customer accounts, Machine press specifications, and Die Status codes.

**Enterprise Features:**
- **Multi-User Server/Client:** Firebird 5.0 with **Server mode** (LAN multi-user, Embedded mode (single workstation)** deployment via authentication and role-based access control.
- **Role-Based Authorization:** Operator, Manager, and Administrator roles with read-only and write restrictions enforced at database layer.
- **Comprehensive Audit Logging:** Change auditing capturing authenticated user identity, non-destructive tooling archiving, and foreign-key integrity preserving audit logs upon tooling deletion.
- **Backup & Restore:** Atomic backup with pre-migration snapshots, corruption verification, ZIP archiving, and manifest checksums for safe disaster recovery.

---

## 2. Repository Layout

```
DieVix/
├── deployment/                          # Server/client deployment templates
│   ├── DieVix.client.ini.example        # Client connection template
│   ├── DieVixAdmin.ini.example          # Admin tool template
│   └── firebird/                        # Firebird server configuration templates
│       ├── databases.conf.example
│       └── firebird.conf.example
├── docs/
│   ├── DIE_IMPORT_CSV.md                # CSV import data format specification
│   └── SERVER_CLIENT_DEPLOYMENT.md      # Server initialization, roles, upgrades, backups
├── migrations/
│   ├── V001__initial_schema.sql         # Core Firebird 5.0 schema & DDL
│   ├── V002__seed_fleet_and_masters.sql # Seed data for 16 cylinders, settings, presses
│   ├── V003__die_inventory_extension.sql# Phase 3 Die inventory, physical storage, audit trail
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
│   ├── V015__catalog_gap_snapshot.sql
│   ├── V016__server_client_roles.sql    # Server/client user roles (Operator, Manager, Admin)
│   ├── V017__authenticated_client_audit.sql # Firebird user attribution & audit logging
│   ├── V018__manager_operator_access.sql# Role-specific access restrictions
│   └── V019__restore_builtin_die_statuses.sql
├── reports/
│   ├── die_tooling_card.vrt             # Job Bag Card template with Barcode/QR, geometry, substrate
│   ├── die_register_catalog.vrt         # Tooling inventory register catalog report template
│   └── cylinder_fleet_matrix.vrt        # Press cylinder matrix & tooling availability template
├── scripts/
│   ├── delphi_env.bat                   # Delphi environment configuration
│   ├── regenerate_schema.bat            # Rebuilds consolidated schema from migrations
│   ├── regenerate_schema.ps1            # PowerShell engine for schema concatenation
│   ├── initialize_server.ps1            # Firebird server & database initialization
│   ├── provision_user.ps1               # Create Firebird user accounts & assign roles
│   ├── package_client.ps1               # Package DieVix client for distribution
│   ├── update_client.ps1                # Remote client update & rollback
│   └── schedule_server_backup.ps1       # Schedule automated database backups
├── src/
│   ├── Engine/
│   │   └── DieVix.CalculationEngine.pas # Pure Pascal integer micrometre engine (Zero UI/DB dependency)
│   ├── Domain/
│   │   └── DieVix.Domain.pas            # Domain entities, records, and repository interfaces
│   ├── Database/
│   │   ├── DieVix_Schema_Firebird5.sql  # Consolidated DDL script (Auto-generated from migrations/)
│   │   └── DieVix.ConnectionManager.pas # FireDAC connection manager, auth, transactional migration runner
│   ├── Repositories/
│   │   └── DieVix.Repositories.pas      # FireDAC repository implementations with parameterized SQL
│   ├── Services/
│   │   ├── DieVix.MasterDataService.pas # Master Data application service & business integrity guards
│   │   ├── DieVix.DieService.pas        # Die tooling service, live calculations, duplicate detection
│   │   ├── DieVix.KeylineService.pas    # Keyline generator service, DXF/SVG export, stepping & margins
│   │   ├── DieVix.ReportService.pas     # VittixReport reporting service, vector PDF & Excel XLSX exports
│   │   ├── DieVix.BackupService.pas     # Database & Report Backup Service (gbak, hot copy, ZIP, manifests)
│   │   ├── DieVix.PurgeService.pas      # Archive & purge service for old tooling (admin only)
│   │   └── DieVix.UserAccessService.pas # User & role management service (admin only)
│   └── Forms/                           # VCL Forms & DFM resources
│       ├── frmMain.pas / .dfm           # Modern desktop shell & KPI dashboard
│       ├── frmLogin.pas / .dfm          # Server/client mode authentication screen
│       ├── frmConnectionSetup.pas/.dfm  # Connection wizard (Server/Embedded selection)
│       ├── frmAuditLog.pas / .dfm       # Read-only audit log viewer (rotary & flatbed history)
│       ├── frmUserAccess.pas/.dfm       # User & role management (admin panel)
│       ├── frmPurgeData.pas/.dfm        # Archive/purge tooling console (admin)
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
│       ├── frmBackup.pas / .dfm         # Database & Report backup and restore console
│       └── DieVix.VittixGridAdapter.pas # VittixDBGridController integration adapter
├── tests/
│   ├── DieVixTests.dpr                  # DUnitX test suite runner
│   ├── DieVixTests.dproj                # Delphi 12 project file
│   ├── DieVixCalculationTests.pas       # Engine tests (boundary, rounding, integer fit, recommendation)
│   ├── DieVixCalculatorTests.pas        # Keyline calculation, stepping, and geometry integration tests
│   ├── DieVixDatabaseTests.pas          # Database integration & migration runner tests
│   ├── DieVixDieTests.pas               # Die tooling lifecycle, audit trail, concurrency, user capture
│   ├── DieVixReportTests.pas            # VittixReport Job Bag Card, catalog, fleet matrix & export tests
│   ├── DieVixBackupTests.pas            # Database & Report backup, restore, ZIP archive & manifest tests
│   ├── DieVixConfigurationTests.pas     # Server/client mode selection & connection config tests
│   ├── DieVixServerClientTests.pas      # Role-based authorization & audit logging tests
│   ├── build_and_run_tests.bat          # Command-line test compilation & execution (Win32)
│   ├── build_and_run_tests_win64.bat    # Command-line test compilation & execution (Win64)
│   ├── build_and_run_calc_tests_win64.bat # Standalone calculation tests (no Firebird)
│   └── build_tests_win64.bat            # Compile only, no execution
├── AGENTS.md                            # AI Agent development guide & conventions
├── DieVix.dpr                           # Desktop Application project file
├── DieVix.dproj                         # Delphi 12 project file
├── DieVixAdmin.dpr                      # Administrator Tool project file
├── DieVix.ini.example                   # Desktop app connection settings template
├── build_app.bat                        # Desktop application build script
├── build_admin.bat                      # Administrator tool build script
├── CONTRIBUTING.md                      # Architecture rules & developer contribution guide
└── LICENSE                              # MIT License
```

---

## 3. Quick Start

### Standalone (Embedded) Setup
1. Build the application:
   ```cmd
   build_app.bat
   ```
2. Run the application:
   ```cmd
   bin\DieVix.exe
   ```
3. On first startup, select **Embedded** mode and choose a local database path
4. Schema and seed data are initialized automatically

### Server/Client Setup
See [Server and client deployment](docs/SERVER_CLIENT_DEPLOYMENT.md) for detailed instructions on:
- Firebird 5.0 server installation & configuration
- Database initialization & schema migration
- User provisioning with role-based access control
- Client workstation deployment
- Automated backup scheduling
- Production upgrade procedures

---

## 4. Database Initialization & Configuration

### Firebird 5 Setup
DieVix uses Firebird 5.0 (`DIEVIX.FDB`) with `UTF8` character set and `NUMERIC(9,3)` / `NUMERIC(18,3)` dimension storage.

#### Server/Client Architecture & Administrator Migrations

The application supports two deployment modes:

**Embedded Mode** (Single Workstation):
- Database on local disk with file-based access
- Automatic schema initialization and migration on startup
- Full feature set for single operator
- No network configuration required

**Server Mode** (Multi-User LAN):
- Firebird database server with authenticated connections
- Role-based access control (Operator, Manager, Administrator)
- Comprehensive audit logging of all changes with user attribution
- Pre-migration backups and database-wide migration locks
- Enterprise backup/restore with corruption verification

#### Building & Migration

Build both applications:
```cmd
build_app.bat      # Desktop application → bin\DieVix.exe
build_admin.bat    # Administrator tool → bin\DieVixAdmin.exe
```

For server deployment, use the administrator tool to apply schema migrations:
```cmd
DieVixAdmin.exe --config C:\DieVix\DieVixAdmin.ini --migrate
```

The administrator tool:
- Creates a pre-migration backup automatically
- Holds a database-wide migration lock during the upgrade
- Verifies migration checksums and applies V001 through the latest versioned script
- Logs all migration activity with timestamps and lock state

**Key Migrations:**
- **V016-V019** (New): Server/client roles, authenticated audit trails, manager/operator access restrictions, built-in die status restoration
- **V001-V015** (Existing): Preserved unchanged for compatibility; never edited after release

For standalone embedded use, select **Embedded** in the connection setup dialog and provide a local database path. Desktop clients point to a configured server and authenticate with Firebird credentials.

---

### Connection Configuration (`DieVix.ini`)

Configure the connection interactively or manually:

**Interactive Setup** (Recommended):
```cmd
DieVix.exe --setup
```
Launches the connection wizard for Server or Embedded selection, server discovery, credential entry, and connection testing. Settings are saved with optional DPAPI password protection.

**Manual Configuration** (Expert):
Create or edit `DieVix.ini` from the template:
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

Alternatively, use `deployment/DieVix.client.ini.example` as a template and copy to `DieVix.ini`.

**Command-line Configuration**:
```cmd
DieVix.exe --setup --config "C:\MySettings\DieVix.ini"
```

> [!WARNING]
> **Credentials:** Saved passwords use Windows DPAPI protection (`DPAPI:` prefix values), tied to the Windows user account and machine. Legacy plaintext values remain readable for compatibility; always save configuration after changes to protect credentials. Keep `DieVix.ini` private and out of version control.

> [!NOTE]
> **Role-Based Access:** Operators may read all data and write tooling changes (with audit trails). Managers can restrict operator access and approve purges. Administrators manage users, roles, and perform server maintenance. Access is enforced at the Firebird user role level.

---

## 5. Building and Running

### Build Desktop Application
```cmd
build_app.bat
```
Produces `bin\DieVix.exe`.

Startup requires a populated `migrations` folder so schema compatibility and applied migration checksums can be verified. Missing, empty, or malformed migration directories stop startup with an error.

### Build Administrator Tool
```cmd
build_admin.bat
```
Produces `bin\DieVixAdmin.exe`. Used by server operators to initialize Firebird, apply schema migrations, and manage user accounts and roles. Requires `DieVixAdmin.ini` with server connection details.

### Build Environment Configuration

Build scripts share `scripts\delphi_env.bat`. Environment variable overrides:

| Variable | Purpose | Default |
|----------|---------|---------|
| `DELPHI_ROOT` | Delphi 12 installation directory | Auto-detected |
| `VITTIX_REPORT_ROOT` | VittixReport Pascal sources | Sibling checkout |
| `VITTIX_DBGRID_ROOT` | VittixDBGridController sources | Sibling checkout |
| `DCC` | Delphi compiler executable | `dcc32.exe` |
| `DELPHI_LIB` | Delphi standard library path | Auto-detected |
| `DUNITX_SRC` | DUnitX framework path | Auto-detected |
| `VITTIX_REPORT` | VittixReport binary path | Auto-detected |

### Build & Run Automated Test Suite

Configure the test database:
```cmd
copy DieVixTests.ini.example DieVixTests.ini
```
Edit `DieVixTests.ini` to point to a disposable test database (name should include `disposable` or `test`).

Run the full test suite (Win32):
```cmd
cd tests
build_and_run_tests.bat
```

Run for Win64:
```cmd
tests\build_and_run_tests_win64.bat
```

> [!IMPORTANT]
> **Test Safety Guard:** The test startup verifies that the database path in `DieVixTests.ini` contains `disposable` or `test` (case-insensitive) and is distinct from the production database in `DieVix.ini`. Execution halts with exit code 1 if conditions are not met, protecting real data from accidental test overwrites.

**Test Coverage:**
- **Calculation Engine**: Integer micrometre precision, commercial rounding, boundary conditions, tolerance recommendations
- **Database Integration**: Repository pattern, transactional integrity, optimistic locking, audit trail capture
- **Die Tooling Lifecycle**: Create, edit, duplicate detection, archival, deletion with foreign-key preservation
- **Keyline Calculation**: Multi-up stepping, press web fit validation, geometry constraints, DXF/SVG export
- **Reporting**: VittixReport templates (Job Bag Cards, catalogs, fleet matrix), PDF & XLSX exports
- **Backup/Restore**: Atomic backup, corruption verification, ZIP archiving, manifest checksums
- **Server/Client**: Configuration & mode selection, role-based authorization, audit logging
- **New in V016+**: User provisioning, role enforcement, operator isolation

**Specialized Test Runs:**

Standalone calculation tests (no Firebird dependency):
```cmd
tests\build_and_run_calc_tests_win64.bat
```
Calculation APIs default to 2.4 mm hard block; pass `0` to disable. The keyline service and die save validation use the same engine for consistent gap classification.

Compile only (no execution):
```cmd
tests\build_tests_win64.bat
```

### Regenerate Consolidated Schema
After adding or updating migrations in `migrations/`:
```cmd
scripts\regenerate_schema.bat
```
Rebuilds `src/Database/DieVix_Schema_Firebird5.sql` by concatenating versioned migration scripts in order and computing checksums.

> [!NOTE]
> `DieVix_Schema_Firebird5.sql` is auto-generated. Do not edit it directly. Always modify versioned migration files and regenerate.

---

## 6. Project Documentation

| Document | Purpose |
|----------|---------|
| [AGENTS.md](AGENTS.md) | AI Agent development conventions & code guidelines |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Architecture rules, calculation engine design, coding standards, migration recovery |
| [docs/SERVER_CLIENT_DEPLOYMENT.md](docs/SERVER_CLIENT_DEPLOYMENT.md) | Complete server/client setup, roles, provisioning, upgrades, backups |
| [docs/DIE_IMPORT_CSV.md](docs/DIE_IMPORT_CSV.md) | CSV import data format and tooling bulk load procedure |

---

## 7. Architecture & Design Notes

### Precision & Rounding
- All calculations use **integer micrometres** (`Int64`) to eliminate floating-point rounding errors
- Commercial round half-away-from-zero is applied consistently
- Display and export convert to millimetres as `Double` for user interfaces and CAD output
- See [CONTRIBUTING.md](CONTRIBUTING.md) for calculation engine design and boundary conditions

### Database Schema & Versioning
- Firebird 5.0 with UTF8 character set
- Versioned migrations in `migrations/` with checksums for safety
- Never edit released migrations; always create new `V###__description.sql` files
- Consolidated schema auto-generated from migrations via `scripts\regenerate_schema.bat`
- Pre-migration backups created by `DieVixAdmin.exe` during schema updates

### Server/Client Roles & Access Control

**Operator Role:**
- Read all master data, die tooling, and audit logs
- Create, edit, and archive die toolings (all changes audited with Windows user attribution)
- Generate reports, perform keyline calculations, export CAD
- Cannot delete tooling (permanent archival only)
- Cannot manage users or modify system settings

**Manager Role:**
- Operator privileges plus:
- Approve tooling purges (permanent deletion after archival review)
- View & manage operator access restrictions
- Cannot create Firebird users or assign roles

**Administrator Role:**
- Full system access
- Create/modify Firebird user accounts
- Assign & revoke roles
- Run schema migrations
- Configure backup policies
- Manage server settings

### Testing & Quality
- Comprehensive DUnitX test suite (`tests/`) with calculation, database, reporting, and backup coverage
- Disposable test database enforced by test runner safety guard (prevents production data damage)
- 32-bit and 64-bit test builds with architecture-matched Firebird client DLL
- Standalone calculation tests run without database dependency

### Die Tooling Lifecycle
- **Create**: New die record with duplicate detection (serial + station count)
- **Edit**: In-place updates with optimistic locking and audit trail capture
- **Archive**: Non-destructive soft delete, preserves foreign keys and audit history
- **Purge**: Permanent hard delete (manager approval required, admin-only)
- **Report**: Job Bag Cards, master register catalogs, fleet matrix with geometry & substrate

---

## 8. Contributing & License

- **Code Guidelines**: See [CONTRIBUTING.md](CONTRIBUTING.md) for architecture rules, calculation engine constraints, coding conventions, and testing requirements.
- **Developer Notes**: See [AGENTS.md](AGENTS.md) for AI Agent development patterns and project conventions.
- **License**: Distributed under the [MIT License](LICENSE).

### Schema Migration & Upgrade Notes
- **New Installations**: Default hard-block gap is 2400 micrometres; can be customized in settings.
- **Upgrades**: Preserve existing gap policy configuration, including zero (disabled), and do not rewrite existing dies.
- **V012+**: Catalog and report data use live gap policy settings for consistent classification.
- **V014+**: Enforces cylinder pitch consistency on new writes (existing data unchanged).
- **V016+**: Adds server/client mode, role-based authorization, and authenticated audit trails.
- **Migration Recovery**: See [CONTRIBUTING.md](CONTRIBUTING.md) for rollback and recovery procedures.
