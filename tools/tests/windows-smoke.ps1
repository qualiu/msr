param(
    [ValidateSet('x64', 'x86', 'arm64')]
    [string] $Architecture = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant(),
    [switch] $NinOnly
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$toolDir = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content -LiteralPath (Join-Path $toolDir 'SHA256SUMS')

function Resolve-BundledTool([string] $Tool) {
    $name = "$Tool-$Architecture.exe"
    $path = Join-Path $toolDir $name
    $entries = @($manifest -cmatch ('^[0-9a-f]{64}  ' + [regex]::Escape($name) + '$'))
    if ($entries.Count -ne 1 -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ine $entries[0].Split(' ')[0]) {
        throw "Missing or mismatched SHA-256 for $name"
    }
    $path
}

$nin = Resolve-BundledTool nin
if (-not $NinOnly) { $msr = Resolve-BundledTool msr }

$fixture = Join-Path ([IO.Path]::GetTempPath()) "msr-smoke-$([guid]::NewGuid().ToString('N'))"
$null = [IO.Directory]::CreateDirectory($fixture)
$inputPath = Join-Path $fixture 'with space.txt'
$stderrPath = Join-Path $fixture 'stderr.txt'
$childDir = Join-Path $fixture 'child'
$parentPath = [IO.Path]::Combine($childDir, '..', 'with space.txt')
$options = '--ignore-env=all', '--exit', 'gt0-to-0,le0-to-1'

function Invoke-CheckedTool {
    param([string] $Label, [string] $Tool, [string[]] $ToolArgs, [int] $Status, [string[]] $InputRows)

    if ($null -ne $InputRows) {
        $rows = $InputRows | & $Tool @options @ToolArgs 2> $stderrPath
    } else {
        $rows = & $Tool @options @ToolArgs 2> $stderrPath
    }
    $actualStatus = $LASTEXITCODE
    $diagnostics = Get-Content -Raw -LiteralPath $stderrPath
    if ($actualStatus -ne $Status -or $diagnostics) {
        throw "${Label}: expected status $Status and empty stderr; got status $actualStatus.`n$diagnostics"
    }
    $rows
}

function Assert-Rows {
    param(
        [string] $Label,
        [string] $Tool,
        [string[]] $ToolArgs,
        [string] $Expected = '',
        [int] $Status = 0,
        [string[]] $InputRows
    )

    $rows = Invoke-CheckedTool $Label $Tool (@('-PAC') + $ToolArgs) $Status $InputRows
    $actual = $rows -join "`n"
    if ($actual -cne $Expected) {
        throw "${Label}: expected output [$Expected]; got [$actual]."
    }
}

function Read-Jsonl {
    param([string] $Tool, [string] $Schema, [string[]] $ToolArgs, [string[]] $InputRows)

    $events = @(Invoke-CheckedTool $Schema $Tool (@('--output-format', 'jsonl') + $ToolArgs) 0 $InputRows | ConvertFrom-Json)
    if ($events.Count -lt 3 -or $events[0].type -cne 'meta' -or $events[0].schema -cne $Schema -or
        $events[-1].type -cne 'summary' -or $events[-1].scanComplete -ne $true -or $events[-1].hadErrors -ne $false) {
        throw "${Schema}: expected metadata and a complete, error-free final summary."
    }
    $events
}

try {
    [IO.File]::WriteAllText($inputPath, "alpha`nbeta`n")
    if (-not $NinOnly) {
        $null = [IO.Directory]::CreateDirectory($childDir)
        Assert-Rows 'msr file search' $msr @('-p', $inputPath, '-t', '^alpha$') alpha
        Assert-Rows 'msr parent path' $msr @('-p', $parentPath, '-t', '^alpha$') alpha
        Assert-Rows 'msr no match' $msr @('-p', $inputPath, '-t', '^missing$') -Status 1
        Assert-Rows 'msr pipe search' $msr @('-t', '^alpha$') alpha -InputRows @('alpha', 'beta')
        Assert-Rows 'msr replacement preview' $msr @('-p', $inputPath, '-t', '^alpha$', '-o', 'gamma') gamma
        if ([IO.File]::ReadAllText($inputPath) -cne "alpha`nbeta`n") { throw 'msr preview changed the file' }
        Assert-Rows 'msr replacement write' $msr @('-p', $inputPath, '-t', '^alpha$', '-o', 'gamma', '-R')
        if ([IO.File]::ReadAllText($inputPath) -cne "gamma`nbeta`n") { throw 'msr wrote unexpected file contents' }
        $events = Read-Jsonl $msr 'msr.search.v1' @('-t', '^alpha$') @('alpha', 'beta')
        if ($events[-1].matchedRows -ne 1 -or ($events.Where({ $_.type -ceq 'match' }).text -join ',') -cne 'alpha') {
            throw 'msr JSONL did not report the expected match and count'
        }
    }
    [IO.File]::WriteAllText($inputPath, "gamma`nbeta`n")
    Assert-Rows 'nin deduplication' $nin @('--first', 'stdin', '--latter', 'nul', '-u') "alpha`nbeta" -InputRows @('alpha', 'alpha', 'beta')
    $difference = '--first', 'stdin', '--latter', $inputPath, '-u', '-Z'
    Assert-Rows 'nin directional difference' $nin $difference alpha -InputRows @('alpha', 'alpha', 'beta')
    Assert-Rows 'nin empty difference' $nin $difference -Status 1 -InputRows @('gamma', 'beta')
    $capture = '--first', 'stdin', '--latter', 'nul', '--regex-first', '^id=([a-z]+):', '-u'
    $events = Read-Jsonl $nin 'nin.set.v1' $capture @('id=alpha:first', 'id=beta:first', 'id=alpha:duplicate')
    if ($events[-1].resultRows -ne 2 -or ($events.Where({ $_.type -ceq 'row' }).key.text -join ',') -cne 'alpha,beta') {
        throw 'nin JSONL did not report the expected unique keys and count'
    }
} finally {
    [IO.File]::Delete($stderrPath)
    [IO.File]::Delete($inputPath)
    if ([IO.Directory]::Exists($childDir)) { [IO.Directory]::Delete($childDir) }
    [IO.Directory]::Delete($fixture)
}

if ($NinOnly) { "Bundled nin smoke tests passed ($Architecture)." }
else { "Bundled msr and nin smoke tests passed ($Architecture)." }
