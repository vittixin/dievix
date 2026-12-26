param(
    [Parameter(Mandatory = $true)][string]$AdminExe,
    [Parameter(Mandatory = $true)][string]$Config,
    [string]$TaskName = 'DieVix Database Backup',
    [string]$DailyAt = '02:00'
)
$ErrorActionPreference = 'Stop'
$AdminExe = (Resolve-Path -LiteralPath $AdminExe).Path
$Config = (Resolve-Path -LiteralPath $Config).Path
if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) { throw 'Task already exists. Choose another name or update it explicitly in Task Scheduler.' }
if ($Config.Contains('"') -or $AdminExe.Contains('"')) { throw 'Invalid path.' }
$credential = Get-Credential -Message 'Windows account that owns the DPAPI-protected administrator configuration'
if ($null -eq $credential) { throw 'Task credentials are required.' }
$action = New-ScheduledTaskAction -Execute $AdminExe -Argument "--config `"$Config`" --backup" -WorkingDirectory ([IO.Path]::GetDirectoryName($AdminExe))
$trigger = New-ScheduledTaskTrigger -Daily -At ([DateTime]::ParseExact($DailyAt, 'HH:mm', [Globalization.CultureInfo]::InvariantCulture))
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $settings `
    -User $credential.UserName -Password $credential.GetNetworkCredential().Password | Out-Null
Write-Host "Registered $TaskName at $DailyAt in the server's local time. Verify task history and periodically run DieVixAdmin --verify-backup."
