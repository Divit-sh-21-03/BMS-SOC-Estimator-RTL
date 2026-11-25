param(
    [Parameter(Mandatory)][ValidateSet('parallel', 'serial', 'board')][string]$Architecture,
    [double]$ClockNs = 10,
    [string]$Part = 'xc7s15ftgb196-1',
    [ValidateSet('synth', 'route', 'bit')][string]$Stage = 'route',
    [ValidateSet('Default', 'Explore')][string]$Directive = 'Default',
    [ValidateSet('internal', 'io_model')][string]$Scope = 'internal',
    [string]$Vivado = 'C:/Xilinx/Vivado/2023.2/bin/vivado.bat'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$aliasDrive = $null
try {
    if ($root.Contains('$')) {
        # Vivado 2023.2 re-evaluates dollar signs in generated synthesis Tcl.
        $aliasDrive = @{parallel = 'R:'; serial = 'S:'; board = 'T:'}[$Architecture]
        & subst.exe $aliasDrive $root
        if ($LASTEXITCODE -ne 0) { throw "Could not create temporary Vivado alias $aliasDrive" }
        $root = "$aliasDrive/"
    }
    $period = $ClockNs.ToString([Globalization.CultureInfo]::InvariantCulture)
    $tag = "$Part-$Architecture-${period}ns-$Directive"
    if ($Architecture -ne 'board' -and $Scope -eq 'internal') { $tag += '-internal' }
    $run = Join-Path $root "build/vivado/$tag"
    New-Item -Path $run -ItemType Directory -Force | Out-Null
    Push-Location -LiteralPath $run
    try {
        $flow = Join-Path $root 'scripts/run_vivado.tcl'
        & $Vivado -mode batch -nojournal -log vivado.log -source $flow -tclargs $Part $period $Architecture $run $Stage $Directive $Scope
        if ($LASTEXITCODE -ne 0) { throw "Vivado exited $LASTEXITCODE. See $run/vivado.log" }
    } finally {
        Pop-Location
    }
} finally {
    if ($aliasDrive -and $root -eq "$aliasDrive/") { & subst.exe $aliasDrive /d }
}
