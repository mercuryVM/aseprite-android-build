$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$env:CMAKE_POLICY_VERSION_MINIMUM="3.5"
$env:CMAKE_BUILD_PARALLEL_LEVEL="12"
$env:JAVA_HOME="$PSScriptRoot\jdk"
$env:PATH="$env:JAVA_HOME\bin;$env:PATH"
$env:ANDROID_SDK_ROOT="$PSScriptRoot\sdk"
$hostGen="$PSScriptRoot\src\build-host-gen\bin\gen.exe"
$opt=@('-DENABLE_ASEPRITE_EXE=OFF','-DENABLE_NEWS=OFF','-DENABLE_UPDATER=OFF','-DENABLE_SCRIPTING=OFF','-DENABLE_WEBSOCKET=OFF','-DENABLE_WEBP=OFF','-DENABLE_DESKTOP_INTEGRATION=OFF','-DENABLE_TESTS=OFF','-DLAF_WITH_EXAMPLES=OFF','-DENABLE_CCACHE=OFF','-DCMAKE_BUILD_TYPE=Release')

$ndk="$PSScriptRoot\sdk\ndk\27.2.12479018"
$llvm="$ndk\toolchains\llvm\prebuilt\windows-x86_64\bin"
$tools="$PSScriptRoot\sdk\build-tools\35.0.0"
$jar="$PSScriptRoot\sdk\platforms\android-35\android.jar"
$native="$PSScriptRoot\arm64"
