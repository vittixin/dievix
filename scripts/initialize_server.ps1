param(
    [Parameter(Mandatory = $true)][string]$AdminExe,
    [Parameter(Mandatory = $true)][string]$ClientLibrary,
    [string]$Config = 'C:\DieVix\DieVixAdmin.ini',
    [string]$DatabasePath = 'C:\DieVix\Data\DIEVIX.FDB',
    [string]$BackupDirectory = 'C:\DieVix\Backups',
    [string]$DatabaseAlias = 'DIEVIX',
    [int]$Port = 3050
)
$ErrorActionPreference = 'Stop'
foreach ($file in @($AdminExe, $ClientLibrary)) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Required file not found: $file" }
}
if (Test-Path -LiteralPath $Config) { throw "Configuration already exists. Use DieVixAdmin with --config $Config for subsequent operations." }
foreach ($value in @($DatabasePath, $BackupDirectory, $ClientLibrary, $DatabaseAlias)) {
    if ($value.Contains("`r") -or $value.Contains("`n")) { throw 'Configuration values cannot contain newlines.' }
}
if (-not [IO.Path]::IsPathRooted($DatabasePath) -or $DatabasePath.StartsWith('\\')) {
    throw 'DatabasePath must be an absolute path on the server local disk.'
}
if ($Port -lt 1 -or $Port -gt 65535) { throw 'Invalid Firebird port.' }
$credential = Get-Credential -UserName SYSDBA -Message 'Firebird administrator credentials for this server'
if ($null -eq $credential) { throw 'Administrator credentials are required.' }
Add-Type -AssemblyName System.Security
$bytes = [Text.Encoding]::UTF8.GetBytes($credential.GetNetworkCredential().Password)
try {
    $protected = [Convert]::ToBase64String([Security.Cryptography.ProtectedData]::Protect(
        $bytes, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser))
}
finally { [Array]::Clear($bytes, 0, $bytes.Length) }
foreach ($directory in @([IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($Config)), [IO.Path]::GetDirectoryName($DatabasePath), $BackupDirectory)) {
    [IO.Directory]::CreateDirectory($directory) | Out-Null
}
# Initialization uses a physical server-local path; enable the alias after registering it.
$body = @"
[Database]
Mode=Server
Server=localhost
Port=$Port
Database=$DatabasePath
UserName=$($credential.UserName)
Password=DPAPI:$protected
RoleName=
VendorLib=$ClientLibrary
CharacterSet=UTF8
Timeout=30
[Administration]
ServerBackupDirectory=$BackupDirectory
LocalDatabasePath=$DatabasePath
"@
[IO.File]::WriteAllText([IO.Path]::GetFullPath($Config), $body, (New-Object Text.UTF8Encoding($false)))
# Protect this administrator file against access by other workstation users.
$acl = New-Object Security.AccessControl.FileSecurity
$acl.SetAccessRuleProtection($true, $false)
foreach ($sid in @([Security.Principal.WindowsIdentity]::GetCurrent().User, (New-Object Security.Principal.SecurityIdentifier('S-1-5-18')))) {
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($sid, 'FullControl', 'Allow')))
}
Set-Acl -LiteralPath $Config -AclObject $acl
& $AdminExe --config $Config --create
if ($LASTEXITCODE -ne 0) { throw 'Database creation/connection failed. Configuration was preserved for diagnosis.' }
& $AdminExe --config $Config --migrate
if ($LASTEXITCODE -ne 0) { throw 'Schema initialization failed. Check the pre-migration backup and administrator output.' }
Write-Host "Initialized database. Register alias $DatabaseAlias = $DatabasePath in databases.conf, then provision client users."
Write-Host 'The Firebird service account needs access to the database and backup directories. Keep wire encryption required and scope firewall access to your LAN.'
