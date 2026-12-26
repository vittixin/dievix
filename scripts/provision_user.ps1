param(
    [Parameter(Mandatory = $true)][string]$Database,
    [Parameter(Mandatory = $true)][ValidatePattern('^[A-Za-z][A-Za-z0-9_]{0,30}$')][string]$UserName,
    [ValidateSet('DIEVIX_MANAGER', 'DIEVIX_OPERATOR', 'DIEVIX_READONLY')][string]$Role = 'DIEVIX_OPERATOR',
    [string]$Isql = 'C:\Program Files (x86)\Firebird\Firebird_5_0\isql.exe'
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Isql -PathType Leaf)) { throw "isql not found: $Isql" }
$adminCredential = Get-Credential -UserName SYSDBA -Message 'Firebird administrator credentials'
if ($null -eq $adminCredential) { throw 'Administrator credentials are required.' }
$newPassword = Read-Host "Password for new user $UserName" -AsSecureString
$passwordCredential = New-Object System.Management.Automation.PSCredential($UserName, $newPassword)
$previousUser = $env:ISC_USER
$previousPassword = $env:ISC_PASSWORD
try {
    $env:ISC_USER = $adminCredential.UserName
    $env:ISC_PASSWORD = $adminCredential.GetNetworkCredential().Password
    $quotedPassword = $passwordCredential.GetNetworkCredential().Password.Replace("'", "''")
    if (($quotedPassword.Length -lt 12) -or ($quotedPassword.Length -gt 64)) { throw 'The application password must be between 12 and 64 characters.' }
    # Password travels through stdin, never command-line arguments or output.
    $sql = "CREATE USER $UserName PASSWORD '$quotedPassword' USING PLUGIN Srp;`r`nCOMMIT;`r`nGRANT $Role TO USER $UserName;`r`nCOMMIT;`r`nQUIT;"
    $output = $sql | & $Isql -bail -charset UTF8 $Database 2>&1
    if ($LASTEXITCODE -ne 0) { throw 'User provisioning failed. If the user was created, an administrator must reconcile its role grant before retrying.' }
    Write-Host "Created $UserName with role $Role. DieVix detects the assigned role at sign-in."
}
finally {
    $env:ISC_USER = $previousUser
    $env:ISC_PASSWORD = $previousPassword
    $sql = $null
    $quotedPassword = $null
    $output = $null
}
