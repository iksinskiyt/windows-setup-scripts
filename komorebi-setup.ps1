if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "Restarting as Administrator"
    Start-Process powershell "-ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

Write-Host "Checking dependencies"

function Test-Command($cmd) {
    $exists = Get-Command $cmd -ErrorAction SilentlyContinue
    return $null -ne $exists
}

if (!(Test-Command choco)) {
    Write-Host "Chocolatey not found. Installing"
    Set-ExecutionPolicy Bypass -Scope Process -Force
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
} else {
    Write-Host "Chocolatey already installed."
}

if (!(Test-Command nircmd)) {
    Write-Host "Installing nircmd"
    choco install nircmd -y
} else {
    Write-Host "Nircmd already installed."
}

if (!(Test-Command komorebic)) {
    Write-Host "Installing komorebi"
    winget install --id LGUG2Z.komorebi -e --accept-package-agreements --accept-source-agreements
} else {
    Write-Host "Komorebi already installed."
}

Write-Host "Creating scheduled tasks"

schtasks /create /tn "Komorebi_Enable" `
    /tr "powershell -NoProfile -WindowStyle Hidden -Command `"nircmd setdisplay 2560 1440 32 65; komorebic start --bar`"" `
    /sc on-demand /rl highest /f

schtasks /create /tn "Komorebi_Disable" `
    /tr "powershell -NoProfile -WindowStyle Hidden -Command `"komorebic stop --bar; nircmd setdisplay 1920 1080 32 65`"" `
    /sc on-demand /rl highest /f

Write-Host "Scheduled tasks created."

Write-Host "Creating shortcuts in Start Menu"

$WshShell = New-Object -ComObject WScript.Shell
$StartMenu = [Environment]::GetFolderPath('Programs')

$shortcut1 = $WshShell.CreateShortcut("$StartMenu\Komorebi_Enable.lnk")
$shortcut1.TargetPath = "schtasks.exe"
$shortcut1.Arguments = "/run /tn Komorebi_Enable"
$shortcut1.WorkingDirectory = "C:\Windows\System32"
$shortcut1.Hotkey = "Ctrl+Alt+2"
$shortcut1.Description = "Set 1440p and start Komorebi bar"
$shortcut1.Save()

$shortcut2 = $WshShell.CreateShortcut("$StartMenu\Komorebi_Disable.lnk")
$shortcut2.TargetPath = "schtasks.exe"
$shortcut2.Arguments = "/run /tn Komorebi_Disable"
$shortcut2.WorkingDirectory = "C:\Windows\System32"
$shortcut2.Hotkey = "Ctrl+Alt+1"
$shortcut2.Description = "Set 1080p and stop Komorebi bar"
$shortcut2.Save()

Write-Host "Shortcuts created."
Write-Host "✅ Ctrl+Alt+1 → 1080p, stop komorebi"
Write-Host "✅ Ctrl+Alt+2 → 1440p, start komorebi"
Write-Host "You can find the shortcuts in the Start Menu under 'Programs', and change key combinations."