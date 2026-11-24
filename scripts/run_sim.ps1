param(
    [ValidateSet('Icarus', 'XSim', 'Both')][string]$Engine = 'Both',
    [string]$VivadoBin = 'C:/Xilinx/Vivado/2023.2/bin'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$tops = @('tb_mlp', 'tb_estimator', 'tb_edge_demo')
$rtl = @('mlp_core.v', 'coulomb_counter.v', 'bms_estimator.v', 'edge_bms_demo.v')
$rtlPaths = @($rtl | ForEach-Object { Join-Path (Join-Path $root 'rtl') $_ })
$reports = Join-Path $root 'build/reports'
function Invoke-Logged {
    param([string]$Program, [string[]]$Arguments, [string]$Report)
    & $Program @Arguments 2>&1 | Tee-Object -FilePath $Report
    if ($LASTEXITCODE -ne 0) { throw "$Program exited $LASTEXITCODE. See $Report" }
}
function Assert-Pass {
    param([string]$Top, [string]$Report)
    if (!(Select-String -LiteralPath $Report -Pattern "^PASS $Top\s*$" -Quiet) -or
        (Select-String -LiteralPath $Report -Pattern '(?i)fatal:|\$fatal called|^ERROR:' -Quiet)) {
        throw "Simulation did not pass $Top. See $Report"
    }
}
New-Item -ItemType Directory -Path $reports,(Join-Path $root 'build') -Force | Out-Null
foreach ($kind in @('Icarus', 'XSim')) {
    if ($Engine -ne $kind -and $Engine -ne 'Both') { continue }
    $tag = $kind.ToLowerInvariant()
    $run = Join-Path $root "build/$tag"
    New-Item -ItemType Directory -Force -Path $run,(Join-Path $run 'data') | Out-Null
    Copy-Item -Path "$root/data/*.mem" -Destination (Join-Path $run 'data') -Force
    Push-Location -LiteralPath $run
    try {
        foreach ($top in $tops) {
            $tb = Join-Path $root "tb/$top.sv"
            $report = Join-Path $reports "${top}_${tag}.txt"
            if ($kind -eq 'Icarus') {
                $compile = @('-g2012', '-Wall', '-Wno-timescale', '-I', "$root/rtl",
                             '-s', $top, '-o', "$top.vvp") + $rtlPaths + $tb
                Invoke-Logged iverilog $compile "${top}_compile.txt"
                Invoke-Logged vvp @("$top.vvp") $report
            } else {
                $compile = @('--sv', '-i', "$root/rtl") + $rtlPaths + $tb
                Invoke-Logged (Join-Path $VivadoBin 'xvlog.bat') $compile "${top}_compile.txt"
                Invoke-Logged (Join-Path $VivadoBin 'xelab.bat') @($top, '-s', $top, '--debug', 'typical') "${top}_elaborate.txt"
                Invoke-Logged (Join-Path $VivadoBin 'xsim.bat') @($top, '-runall') $report
            }
            Assert-Pass $top $report
        }
    } finally {
        Pop-Location
    }
}
