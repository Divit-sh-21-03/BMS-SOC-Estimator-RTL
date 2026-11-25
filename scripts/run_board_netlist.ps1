param([string]$VivadoBin = 'C:/Xilinx/Vivado/2023.2/bin')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$aliasDrive = $null
function Invoke-Step {
    param([string]$Tool, [string[]]$ArgumentList)
    & (Join-Path $VivadoBin "$Tool.bat") @ArgumentList
    if ($LASTEXITCODE -ne 0) { throw "$Tool exited $LASTEXITCODE" }
}
try {
    if ($root.Contains('$')) {
        & subst.exe U: $root
        if ($LASTEXITCODE -ne 0) { throw 'Could not create temporary Vivado alias U:' }
        $aliasDrive = 'U:'
        $root = 'U:/'
    }
    $work = Join-Path $root 'build/board_netlist'
    $checkpoint = Join-Path $root 'build/vivado/xc7s15ftgb196-1-board-20ns-Default/route.dcp'
    if (!(Test-Path -LiteralPath $checkpoint)) { throw "Build the board before netlist verification: $checkpoint" }
    New-Item -Path $work -Force -ItemType Directory | Out-Null
    Push-Location -LiteralPath $work
    try {
        $flow = Join-Path $root 'scripts/export_board_netlist.tcl'
        $tb = Join-Path $root 'tb/tb_edge_netlist.sv'
        $glbl = Join-Path $VivadoBin '../data/verilog/src/glbl.v'
        Invoke-Step vivado @('-mode', 'batch', '-nojournal', '-log', 'export.log',
                            '-source', $flow, '-tclargs', $checkpoint, 'edge_bms_demo_routed.v')
        Invoke-Step xvlog @('--sv', 'edge_bms_demo_routed.v', $tb, $glbl)
        Invoke-Step xelab @('-L', 'unisims_ver', '-L', 'unimacro_ver', '-L', 'secureip',
                            'tb_edge_netlist', 'glbl', '-s', 'tb_edge_netlist')
        $reports = Join-Path $root 'build/reports'
        New-Item -Path $reports -Force -ItemType Directory | Out-Null
        $report = Join-Path $reports 'tb_edge_netlist_xsim.txt'
        Invoke-Step xsim @('tb_edge_netlist', '-runall') | Tee-Object -FilePath $report
        if (!(Select-String -LiteralPath $report -Pattern '^PASS tb_edge_netlist\s*$' -Quiet)) {
            throw "Routed netlist simulation failed. See $report"
        }
    } finally {
        Pop-Location
    }
} finally {
    if ($aliasDrive) { & subst.exe $aliasDrive /d }
}
