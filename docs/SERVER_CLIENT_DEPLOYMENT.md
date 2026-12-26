# Firebird server and client deployment

DieVix clients connect directly to Firebird 5 using TCP/IP. Install Firebird Server
on one server PC and keep the FDB on that machine's local disk. Each workstation
runs its own copy of DieVix and the Firebird client runtime. Do not share the FDB
through SMB, mapped drives, OneDrive, or a network folder.

## Build and package

Run `build_app.bat` and `build_admin.bat`. For a 64-bit administrator executable,
run `build_admin.bat Win64`. The default desktop executable is 32-bit; its
`fbclient.dll` and supporting runtime files must be 32-bit even when the server
itself is 64-bit. Deploy the complete matching Firebird client runtime, not just
an arbitrary DLL. Build paths can be overridden through `scripts/delphi_env.bat`.

Client packages need `DieVix.exe`, the `migrations` and `reports` directories,
and the appropriate Firebird client runtime. Keep `DieVixAdmin.exe` and its
administrator configuration on the administration machine.

After building, create an integrity-checked workstation package with the
matching Firebird client library:

```powershell
.\scripts\package_client.ps1 `
  -ClientRuntimeDirectory C:\DieVixBuild\Firebird\Client `
  -PackagePath C:\DieVixBuild\DieVixClient-1.2.0.zip `
  -Version 1.2.0 -Architecture x86
```

On each workstation, close DieVix and apply the package with
`scripts\update_client.ps1 -PackagePath <zip> -InstallDirectory <folder>`. The
updater checks every packaged SHA-256 hash before copying, preserves local
configuration and backup files, and keeps the replaced package files in a
sibling `.rollback_<timestamp>` folder. Deploy the same release ZIP to all
clients so executable and migration versions stay together.

## Initialize the server

1. Install Firebird 5 as a Windows service. Review
   `deployment/firebird/firebird.conf.example`. Require wire encryption and allow
   inbound TCP 3050 only from the intended LAN subnet. Do not expose Firebird
   directly to the internet.
2. Give the Firebird service account access to the database and backup directories.
   Run this from PowerShell on the server, adjusting paths for your installation:

   ```powershell
   .\scripts\initialize_server.ps1 `
     -AdminExe C:\DieVix\DieVixAdmin.exe `
     -ClientLibrary C:\DieVix\Firebird\fbclient.dll
   ```

   The script prompts for Firebird administrator credentials, protects the password
   with current-user DPAPI, restricts the INI ACL, creates/opens the database,
   backs it up, and applies migrations. It does not install Firebird, change its
   configuration, or modify firewall rules. An existing administrator INI is never
   overwritten. Correct failures using that preserved configuration.
3. Add the alias from `deployment/firebird/databases.conf.example` to the server's
   `databases.conf`, preserving other aliases. Restart Firebird during a maintenance
   window if required by configuration changes. Verify the alias before changing
   the administrator INI's `Database` from the physical path to `DIEVIX`.
4. Create a separate account per operator:

   ```powershell
   .\scripts\provision_user.ps1 -Database localhost:DIEVIX -UserName alice
   .\scripts\provision_user.ps1 -Database localhost:DIEVIX -UserName manager -Role DIEVIX_MANAGER
   .\scripts\provision_user.ps1 -Database localhost:DIEVIX -UserName viewer -Role DIEVIX_READONLY
   ```

   Administrator and new-user passwords are prompted; they are not passed on the
   command line or saved by this script. Account creation and role grants are
   separate Firebird operations: reconcile a partially created account before
   retrying a failed provisioning run.

## Configure workstations

Copy `deployment/DieVix.client.ini.example` as the workstation configuration. Run:

```cmd
DieVix.exe --config C:\DieVix\DieVix.ini --setup
```

Enter the server hostname, port, database alias, and matching client DLL path.
Test Connection verifies Firebird authentication; Save tests again. Then sign in
with the individual Firebird account. DieVix detects that account's assigned
application role from Firebird and activates it automatically. A failed save
leaves the active configuration unchanged.

DieVix provides three application roles: `DIEVIX_MANAGER` can maintain tooling,
master data, and business settings; `DIEVIX_OPERATOR` can maintain tooling and
read master data; `DIEVIX_READONLY` can view data and reports. Firebird grants
enforce these capabilities, so changing the INI cannot grant a role the account
does not have. Assign exactly one DieVix application role to each user; client
login does not offer role selection. Database administration and account
management remain reserved for Firebird security administrators.
Administrator means SYSDBA, the database owner, or an active RDB$ADMIN role.
The main window shows User Access Management only for a Firebird security
administrator. It supports creating SRP accounts, assigning one application role,
resetting passwords, enabling/disabling accounts, and deleting accounts. Changes
to role or status affect new connections; users sign in again to activate their
assigned role.

Audit triggers replace operator-supplied actor fields with the authenticated
Firebird account. Provision one account per person to make this attribution useful.
Embedded installations retain their local connection mode and do not provide the
same remote-user security boundary.

Remote database aliases and paths are never resolved against workstation files.
Embedded relative paths resolve beside the INI; legacy relative paths on localhost
are also supported. A server alias remains an alias even if a local file shares
its name. UNC database paths are rejected by setup.

## Upgrades and maintenance

Stop all DieVix clients before upgrading. Back up and deploy matching client
binaries and migration files together. On the administration machine run:

```cmd
DieVixAdmin.exe --config C:\DieVix\DieVixAdmin.ini --migrate
```

The tool takes a pre-migration logical backup, applies scripts, backfills missing
checksums and verifies history. A separate Firebird attachment holds an exclusive
row lock across migration commits, preventing two administrators from migrating
simultaneously. The lock is released when the attachment closes. During first
bootstrap a second administrator may fail creating the lock table; retry only
after initialization finishes.

Normal client startup only reads schema history and checksums. Missing scripts,
an unmatched schema version, missing checksums, and a persisted `MIGRATION_PENDING`
marker stop startup. If a released non-transactional migration fails, restore the
pre-migration backup or reconcile the schema before clearing its recovery marker.
The administration tool does not disconnect existing users automatically.

## Backup and restore

`Administration.ServerBackupDirectory` is a path on the Firebird server. A logical
backup requested over TCP/IP is written by the server service account, not the
workstation. Remote success means the Services API completed without error; remote
file size is reported as unknown (`-1`). Verify by restoring on the server.

```cmd
DieVixAdmin.exe --config C:\DieVix\DieVixAdmin.ini --backup
DieVixAdmin.exe --config C:\DieVix\DieVixAdmin.ini --verify-backup C:\DieVix\Backups\example.fbk
```

Verification restores into a new uniquely named test database beside the archive,
opens it, reads schema and die counts, then deletes the test database after success.
On failure inspect and remove the retained test database after closing its connections.
Never use production as a verification destination.

Physical backups, database restores, and combined database/report ZIP bundles run
only on the server administration PC. Physical backup discovers the actual local
database path from Firebird monitoring metadata. Restore rejects the attached
database, including when connected through an alias, and creates a logical
pre-restore backup before replacing an existing destination. Report-only exports
and archives remain local workstation operations.

To register a daily server backup explicitly:

```powershell
.\scripts\schedule_server_backup.ps1 `
  -AdminExe C:\DieVix\DieVixAdmin.exe `
  -Config C:\DieVix\DieVixAdmin.ini -DailyAt 02:00
```

Use the Windows account that created the DPAPI-protected administrator INI. The
time is the server's local time. Existing tasks are not overwritten. Monitor Task
Scheduler history and disk space, copy backups off the server, define retention,
and periodically verify restoration. Scripts do not register schedules until run.

## Acceptance checks

Run `tests\build_and_run_tests.bat` against the disposable test database. The
server/client fixture creates and drops its own temporary Firebird user and
database. It checks real operator/read-only grants, authenticated audit actors,
read-only schema verification, exclusive migration locks, conflicting edits and
status updates across attachments, simultaneous duplicate inserts, terminated
connections, and remote Services API backup handling through a loopback endpoint.

Before rollout, repeat connection and edit-conflict checks from two physical LAN
workstations; verify firewall scope, DNS, encrypted negotiation, backup permissions,
the scheduled-task account and recovery from a real network outage. Loopback tests
do not validate those deployment-specific conditions. Full Win64 database tests
require a 64-bit Firebird client configured in `DieVixTests.ini`.
