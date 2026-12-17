#requires -Version 7.2
. "$PSScriptRoot\android-env.ps1"
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (!(Test-Path $vswhere)) {throw 'Instale o Visual Studio 2022 com as ferramentas de C++.'}
$vs = & $vswhere -latest -products '*' -version '[17.0,18.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) {throw 'As ferramentas de C++ do Visual Studio 2022 não foram encontradas.'}
& "$vs\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
cmake -S src -B src/build-host-gen -G Ninja -DLAF_BACKEND=none @opt
if ($LASTEXITCODE) {throw 'Falha ao configurar o gerador de código.'}
cmake --build src/build-host-gen --target gen
if ($LASTEXITCODE) {throw 'Falha ao compilar o gerador de código.'}
