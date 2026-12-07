param(
    [Parameter(Mandatory=$true)][string]$OriginalZip,
    [string]$Destination = (Join-Path $PSScriptRoot 'dist')
)
$ErrorActionPreference = 'Stop'
$OriginalZip = (Resolve-Path -LiteralPath $OriginalZip).Path
$Destination = [IO.Path]::GetFullPath($Destination)
if (Test-Path -LiteralPath $Destination) { throw "Pasta de destino ja existe: $Destination. Escolha uma pasta nova." }
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (!(Test-Path -LiteralPath $compiler)) { throw 'Compilador .NET Framework 4.x nao encontrado.' }
$work = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
try {
    Expand-Archive -LiteralPath $OriginalZip -DestinationPath $work
    $runZip = Join-Path $work 'scrantic-run.zip'
    if (!(Test-Path -LiteralPath $runZip)) { throw 'O pacote precisa conter scrantic-run.zip.' }
    $original = Join-Path $Destination 'original'
    Expand-Archive -LiteralPath $runZip -DestinationPath $original
    foreach ($name in @('SCRANTIC.EXE','RESOURCE.001','RESOURCE.MAP','SCRANTIC.INI')) {
        if (!(Test-Path -LiteralPath (Join-Path $original $name))) { throw "Arquivo necessario ausente: $name" }
    }
    $archive = Join-Path $work 'otvdm-v0.9.0.zip'
    Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/otya128/winevdm/releases/download/v0.9.0/otvdm-v0.9.0.zip' -OutFile $archive
    Expand-Archive -LiteralPath $archive -DestinationPath (Join-Path $Destination 'runtime')
    $runtime = Join-Path $Destination 'runtime\otvdm-v0.9.0'
    $windows = Join-Path $runtime 'WINDOWS'
    New-Item -ItemType Directory -Force -Path $windows | Out-Null
    $ini = Join-Path $original 'SCRANTIC.INI'
    (Get-Content -LiteralPath $ini -Raw) -replace '(?m)^SourceDir=.*$', ('SourceDir=' + $original + '\') | Set-Content -LiteralPath $ini -Encoding ASCII
    Copy-Item -LiteralPath $ini -Destination (Join-Path $windows 'SCRANTIC.INI') -Force
    $scr = Join-Path $Destination 'JohnnyCastaway.scr'
    & $compiler /nologo /target:winexe /platform:anycpu /optimize+ /reference:System.Windows.Forms.dll /reference:System.Drawing.dll "/out:$scr" (Join-Path $PSScriptRoot 'JohnnyCastaway.cs')
    if ($LASTEXITCODE -ne 0) { throw 'Falha ao compilar o adaptador.' }
    Copy-Item -LiteralPath $scr -Destination (Join-Path $Destination 'JohnnyCastaway.exe')
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Ativar no Windows.cmd') -Destination $Destination
    Write-Host "Pronto: $Destination\JohnnyCastaway.exe"
} finally {
    # Remove only the newly created private temporary directory.
    $resolvedWork = (Resolve-Path -LiteralPath $work).Path
    $tempParent = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
    if ((Split-Path -Parent $resolvedWork).TrimEnd('\') -eq $tempParent) { Remove-Item -LiteralPath $resolvedWork -Recurse -Force }
}
