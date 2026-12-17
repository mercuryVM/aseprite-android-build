#requires -Version 7.2
[CmdletBinding()]
param([switch] $SourcesOnly)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (!$IsWindows) { throw 'Este projeto usa o SDK e o NDK para Windows x64.' }
$revision = 'e0bf1a7324845eb0729f443ae94e8274c99cd9c1'
$url = 'https://github.com/cubeww/aseprite-android.git'

function Invoke-GitStep {
    & git @args
    if ($LASTEXITCODE) { throw "Erro ao executar git $($args[0])" }
}

if (!(Test-Path -LiteralPath 'src')) {
    Invoke-GitStep init -q src
    Invoke-GitStep -C src remote add origin $url
    Invoke-GitStep -C src fetch --no-tags --depth 1 origin $revision
    Invoke-GitStep -C src checkout --detach FETCH_HEAD
}
if (!(Test-Path -LiteralPath 'src/.git') -or
    (Invoke-GitStep -C src rev-parse HEAD) -ne $revision -or
    (Invoke-GitStep -C src remote get-url origin) -ne $url) {
    throw 'A pasta src não contém a revisão esperada. Use uma pasta nova para preservar seus arquivos.'
}
Invoke-GitStep -C src submodule update --init --recursive --depth 1 --jobs 6

# Change only the language preference, leaving user edits intact.
$pref = Join-Path $PSScriptRoot 'src/data/pref.xml'
$xml = [IO.File]::ReadAllText($pref)
$pattern = '(?m)(<option\s+id="language"[^>]*?default="&quot;)(en|pt_BR)(&quot;")'
if ([regex]::Matches($xml,$pattern).Count -ne 1) {throw 'Preferência de idioma não encontrada.'}
$newXml = $xml -replace $pattern, '${1}pt_BR${3}'
if ($newXml -cne $xml) { [IO.File]::WriteAllText($pref,$newXml) }
$target = 'src/data/strings/pt_BR.ini'
if (!(Test-Path -LiteralPath $target)) {
    Copy-Item -LiteralPath 'locale/pt_BR.ini' -Destination $target
} elseif ((Get-FileHash $target).Hash -ne (Get-FileHash 'locale/pt_BR.ini').Hash) {
    throw 'A tradução em src tem edições locais. Confira o arquivo antes de continuar.'
}
if ($SourcesOnly) {return}

New-Item -ItemType Directory -Path 'downloads','compat/obj','test' -Force | Out-Null
$google='https://dl.google.com/android/repository'
$java='https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2'
$skia='https://github.com/cubeww/aseprite-android/releases/download/android-skia-arm64-v1'
$packages=@(
    @("$google/android-ndk-r27c-windows.zip", '27e49f11e0cee5800983d8af8f4acd5bf09987aa6f790d4439dda9f3643d2494','sdk/ndk/27.2.12479018'),
    @("$google/build-tools_r35_windows.zip", '5753c679a1b90bcf6fbc9945a2ce39dfb9e74f1df0831a1e1866ae5b594326f0','sdk/build-tools/35.0.0'),
    @("$google/platform-35_r02.zip", '0988cacad01b38a18a47bac14a0695f246bc76c1b06c0eeb8eb0dc825ab0c8e0','sdk/platforms/android-35'),
    @("$java/OpenJDK17U-jdk_x64_windows_hotspot_17.0.21.1_2.zip", 'eafba0944f777abdc74d5aad16049c9b5a1275b6ce99e2939ba9f7f3e6f08c87','jdk'),
    @("$skia/skia-android-arm64.zip", 'fd3d2763c803e13c2ea5992f693ecc3440a559fe71d39fd92939f298f3792a35','skia')
)
foreach ($package in $packages) {
    $stamp = Join-Path $package[2] '.verified-sha256'
    if ((Test-Path -LiteralPath $stamp) -and (Get-Content -LiteralPath $stamp -Raw).Trim() -eq $package[1]) {continue}
    & "$PSScriptRoot/fetch.ps1" @package
    Set-Content -LiteralPath $stamp -Value $package[1] -Encoding ascii
}
