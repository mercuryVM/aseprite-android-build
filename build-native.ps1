. "$PSScriptRoot\android-env.ps1"
$root=$PSScriptRoot.Replace('\','/')
$opts=@("-DCMAKE_TOOLCHAIN_FILE=$root/sdk/ndk/27.2.12479018/build/cmake/android.toolchain.cmake",
 '-DANDROID_ABI=arm64-v8a','-DANDROID_PLATFORM=android-23','-DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON',
 "-DGEN_EXE=$root/src/build-host-gen/bin/gen.exe",'-DLAF_BACKEND=skia',
 "-DSKIA_DIR=$root/skia","-DSKIA_LIBRARY_DIR=$root/skia/out/Release-arm64",
 '-DCMAKE_CXX_FLAGS_RELEASE=-O2 -DNDEBUG','-DCMAKE_C_FLAGS_RELEASE=-O2 -DNDEBUG')
cmake -S src -B $native -G Ninja @opt @opts
if ($LASTEXITCODE) {throw 'Android configure failed'}
if (!(Test-Path $hostGen)) {throw 'Build the host generator first'}
cmake --build $native --target aseprite-android
if ($LASTEXITCODE) {throw 'Android build failed'}
