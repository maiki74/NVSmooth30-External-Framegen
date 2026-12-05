# Run in Windows PowerShell 5.1 (64-bit). See docs/RE4.md.
[CmdletBinding()]
param(
    [ValidateSet('Install', 'Launch', 'Restore', 'Status')]
    [string]$Action = 'Install',
    [string]$Game
)

$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSEdition -ne 'Desktop' -or -not [Environment]::Is64BitProcess) {
    throw 'Run this script using 64-bit Windows PowerShell (powershell.exe).'
}

$data = Join-Path $env:LOCALAPPDATA 'Framegen DLL Tester'
$setup = Join-Path $data 're4-62135'
$backend = Join-Path $setup 'nvsmooth30-0.1.1.dll'
$tester = Join-Path $setup 'FramegenDllTester.exe'
$backupHash = '5FA3978D6C1E92A8622A542617458AD1DE1E40324DB7820D037E0FB34EA0E653'
$testerHash = '4B3FB1918D1BD0677399675579E65F3BFA1722D4FC751803ABBB7C89DA009C9B'

function Assert-Hash([string]$Path, [string]$Expected) {
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected) {
        throw "SHA-256 mismatch: $Path"
    }
}

function Get-VerifiedFile([string]$Url, [string]$Path, [string]$Hash) {
    if (Test-Path -LiteralPath $Path) { Assert-Hash $Path $Hash; return }
    $temporary = "$Path.$([guid]::NewGuid()).download"
    try {
        Invoke-WebRequest -Uri $Url -OutFile $temporary -UseBasicParsing
        Assert-Hash $temporary $Hash
        Move-Item -LiteralPath $temporary -Destination $Path
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
    }
}

if ($Action -eq 'Install') {
    if (-not $Game) { $Game = Read-Host 'Paste the full path to the Steam re4.exe' }
    $Game = (Resolve-Path -LiteralPath $Game.Trim().Trim('"')).ProviderPath
    $gameDir = Split-Path -Parent $Game
    $common = Split-Path -Parent $gameDir
    $manifest = Join-Path (Split-Path -Parent $common) 'appmanifest_2050650.acf'
    $installDir = Split-Path -Leaf $gameDir
    if ((Split-Path -Leaf $Game) -ne 're4.exe' -or (Split-Path -Leaf $common) -ne 'common' -or
        -not (Test-Path -LiteralPath $manifest) -or
        -not (Select-String -LiteralPath $manifest -Quiet -Pattern ('"installdir"\s+"' + [regex]::Escape($installDir) + '"'))) {
        throw 'Select re4.exe from the Steam Resident Evil 4 remake installation (App ID 2050650).'
    }
    $gpu = & nvidia-smi.exe --query-gpu=name,driver_version --format=csv,noheader
    if ($LASTEXITCODE -ne 0 -or @($gpu).Count -ne 1 -or $gpu -notmatch '^NVIDIA GeForce RTX 3050,\s*621\.35\s*$') {
        throw 'This recipe was validated on one RTX 3050 desktop with driver 621.35. See docs/RE4.md for other setups.'
    }
    if ((Get-Process FramegenDllTester -ErrorAction SilentlyContinue) -or
        (Get-Process re4 -ErrorAction SilentlyContinue | Where-Object { -not $_.Path -or $_.Path -eq $Game })) {
        throw 'Close RE4 and Framegen DLL Tester before running Install.'
    }
    if (Test-Path -LiteralPath (Join-Path $gameDir 'version.dll')) {
        throw 'The game already has a version.dll. If this recipe is installed, run Launch. Otherwise restore the mod that installed it.'
    }
    New-Item -ItemType Directory -Path $setup -Force | Out-Null
    $repoTester = Join-Path $PSScriptRoot '..\downloads\FramegenDllTester.exe'
    if ((Test-Path -LiteralPath $repoTester) -and -not (Test-Path -LiteralPath $tester)) {
        Assert-Hash $repoTester $testerHash
        Copy-Item -LiteralPath $repoTester -Destination $tester
    }
    Get-VerifiedFile 'https://github.com/maiki74/NVSmooth30-External-Framegen/releases/download/v0.3.9/FramegenDllTester.exe' $tester $testerHash
    if (-not (Test-Path -LiteralPath $backend)) {
        $archive = Join-Path $setup 'OptiScaler-NR-v0.9.90.zip'
        Get-VerifiedFile 'https://github.com/ShyVortex/OptiScaler-NR-PreSR-MFG/releases/download/v0.9.90/OptiScaler-NR-v0.9.90.zip' $archive 'F3DBFE36F0DE4FF646499642C2EDA53C80B56B5E7DEF34F5BF7B9F88EFB86EE0'
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [IO.Compression.ZipFile]::OpenRead($archive)
        try {
            $entry = $zip.GetEntry('OptiScaler/nvsmooth30.dll')
            if (-not $entry) { throw 'The verified archive did not contain the expected backend.' }
            $temporary = "$backend.$([guid]::NewGuid()).extract"
            try {
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $temporary)
                Assert-Hash $temporary $backupHash
                Move-Item -LiteralPath $temporary -Destination $backend
            } finally {
                if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
            }
        } finally { $zip.Dispose() }
    }
}

if (-not (Test-Path -LiteralPath $tester)) {
    if ($Action -eq 'Status') { Write-Output 'RE4 setup is not installed.'; return }
    throw 'Run Install first.'
}
Assert-Hash $tester $testerHash

$mutex = New-Object Threading.Mutex($false, 'Local\FramegenDllTester-maiki74-0')
$locked = $false
try {
    try { $locked = $mutex.WaitOne(0) }
    catch [Threading.AbandonedMutexException] { $locked = $true }
    if (-not $locked) { throw 'Close Framegen DLL Tester before using this setup.' }

    $assembly = [Reflection.Assembly]::LoadFrom($tester)
    $store = $assembly.GetType('FramegenLab.TrialStore').GetConstructors()[0].Invoke([object[]]@([string]$data))
    $catalog = $assembly.GetType('FramegenLab.BundledCatalog').GetConstructors()[0].Invoke([object[]]@([string]$data))
    $controller = $assembly.GetType('FramegenLab.WizardController').GetConstructors()[0]
    $flow = $controller.Invoke([object[]]@($store, $catalog, ''))
    $pending = @($store.ReadAll() | Where-Object State -ne 'Restored')
    $ours = @($pending | Where-Object { $_.Candidate -eq $backend -and $_.TargetName -eq 'version.dll' })

    if ($Action -eq 'Status') {
        if ($ours.Count -eq 1 -and $flow.SteamEnabled) { Write-Output "Installed: $($ours[0].Game)" }
        elseif ($ours.Count) { Write-Output 'This setup needs restoration. Close the game and run Restore.' }
        else { Write-Output 'RE4 setup is not installed.' }
        return
    }
    if ($Action -eq 'Restore') {
        if ($ours.Count -ne 1 -or $pending.Count -ne 1) { throw 'No unique trial belonging to this setup was found.' }
        $null = $flow.Stop().GetAwaiter().GetResult()
        Write-Output 'Game files restored. Undo the Smooth Motion setting in NVIDIA Profile Inspector if you changed it.'
        return
    }
    if ($Action -eq 'Launch') {
        if ($ours.Count -ne 1 -or -not $flow.SteamEnabled) { throw 'The verified RE4 setup is not installed. Run Status or Restore.' }
        if (-not (Get-Process steam -ErrorAction SilentlyContinue)) { throw 'Open Steam and sign in first.' }
        if (Get-Process re4 -ErrorAction SilentlyContinue) { throw 'RE4 is already running.' }
        $gameExe = $ours[0].Game
        if ((Get-FileHash -LiteralPath $gameExe).Hash -ne $ours[0].GameHash) { throw 'Steam updated the game. Run Restore and reinstall.' }
        $start = New-Object Diagnostics.ProcessStartInfo($gameExe)
        $start.WorkingDirectory = Split-Path -Parent $gameExe
        $start.UseShellExecute = $false
        foreach ($key in @($assembly.GetType('FramegenLab.LaunchProfiles').GetField('Keys').GetValue($null))) {
            $start.EnvironmentVariables.Remove($key)
        }
        foreach ($entry in @{
            SteamAppId = '2050650'; SteamGameId = '2050650'; SM86_ENABLE_OSD = '0'
            SM86_ENABLE_D3D11_BRIDGE = '0'; SM86_FORCE_VSYNC = '0'; SM86_LOW_LATENCY = '0'; SM86_DIAGNOSTICS = '1'
        }.GetEnumerator()) { $start.EnvironmentVariables[$entry.Key] = $entry.Value }
        $process = [Diagnostics.Process]::Start($start)
        if ($process) { $process.Dispose() }
        return
    }

    if ($pending.Count) { throw 'Restore the current trial in Framegen DLL Tester before installing this recipe.' }
    if (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $Game) 'version.dll')) {
        throw 'The game already has a version.dll. Restore the mod that installed it before continuing.'
    }
    Assert-Hash $backend $backupHash
    $flow.SelectGame($Game)
    $null = $flow.SelectGraphicsApi('dx12').GetAwaiter().GetResult()
    $trial = $store.Prepare($Game, $backend, 'version.dll', [string[]]@(), $false, '', $false, [int]::MaxValue,
        $catalog.InactiveKnownProxies($Game, 'version.dll'))
    $trial.PersistentSteam = $true
    $trial.LaunchExecutable = $Game
    $trial.LaunchHash = $trial.GameHash
    $store.Save($trial)
    try {
        $store.Stage($trial)
        $state = $flow.State
        $state.Phase = 'SteamEnabled'
        $state.SteamTrialId = $trial.Id
        $state.TrialId = $null
        $disk = $assembly.GetType('FramegenLab.Disk')
        $null = $disk.GetMethod('Write').MakeGenericMethod($state.GetType()).Invoke(
            $null, [object[]]@([string](Join-Path $data 'wizard.json'), $state))
        if (-not $controller.Invoke([object[]]@($store, $catalog, '')).SteamEnabled) {
            throw 'Framegen DLL Tester did not recognize the staged setup.'
        }
    } catch {
        $store.Restore($trial)
        throw
    }
    Write-Output 'Installed. Enable Smooth Motion in the RE4 NVIDIA profile, then run this script with -Action Launch.'
} finally {
    if ($locked) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
