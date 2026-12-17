. "$PSScriptRoot\android-env.ps1"
$skia='skia/out/Release-arm64/libskia.a'
if (!(Test-Path compat/libskia-original.a)) { Copy-Item -LiteralPath $skia -Destination compat/libskia-original.a }
# Android 11 emulator ARM translation lacks scalar SIMD float-to-integer operations.
# Compile the affected units with scalar FP instead. Keep the original Skia sources.
$objects=@()
$flags=@('--target=aarch64-linux-android23','-march=armv8-a+nosimd','-O3','-std=c++17','-fPIC','-ffunction-sections','-fdata-sections','-fno-exceptions','-fno-rtti','-fvisibility=hidden','-fvisibility-inlines-hidden','-fstack-protector-strong','-D_FORTIFY_SOURCE=2','-DANDROID','-DNDEBUG')
foreach ($relative in 'src/core/SkMipmapAccessor.cpp','modules/skcms/skcms.cc','src/sksl/SkSLConstantFolder.cpp','src/sksl/analysis/SkSLGetLoopUnrollInfo.cpp','src/sksl/ir/SkSLConstructorCompound.cpp','src/sksl/ir/SkSLConstructorScalarCast.cpp','src/sksl/ir/SkSLFunctionCall.cpp') {
  $name=[IO.Path]::GetFileNameWithoutExtension($relative)
  if ($name -eq 'skcms') {
    $obj='compat/obj/libskcms.skcms.o'
    $opts=@('-DSKCMS_DISABLE_HSW','-DSKCMS_DISABLE_SKX','-Iskia/modules/skcms')
  } else {
    $obj="compat/obj/libskia.$name.o"
    $opts=@('-DSK_BUILD_FOR_ANDROID','-DSK_GANESH','-DSK_GL','-DSK_SUPPORT_GPU=1','-DSK_ENABLE_SKSL','-DSK_INTERNAL','-Iskia')
  }
  & "$llvm\clang++.exe" @flags @opts -c "skia/$relative" -o $obj
  if ($LASTEXITCODE) { throw "Failed to compile $name" }
  $code=& "$llvm\llvm-objdump.exe" -d $obj
  if ($LASTEXITCODE) {throw "Failed to inspect $name"}
  if ($code -match 'fcvtz[su]\s+[sd]\d+,') { throw "Unsupported instruction in $name" }
  $objects+=$obj
}
Copy-Item -LiteralPath compat/libskia-original.a -Destination $skia -Force
& "$llvm\llvm-ar.exe" rcs $skia @objects
if ($LASTEXITCODE) {throw 'Failed to update Skia'}
