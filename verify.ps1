. "$PSScriptRoot\android-env.ps1"
$apk="$PSScriptRoot\package\Aseprite-Android-arm64.apk"
if (!(Test-Path -LiteralPath $apk)) {throw 'APK ausente'}
& "$tools\apksigner.bat" verify --verbose --print-certs $apk
if ($LASTEXITCODE) { throw 'Falha na verificação da assinatura' }
& "$tools\zipalign.exe" -c -P 16 4 $apk
if ($LASTEXITCODE) { throw 'Falha no alinhamento do APK' }
$meta=& "$tools\aapt2.exe" dump badging $apk
if ($LASTEXITCODE) { throw 'Falha na leitura do manifesto' }
$meta | Select-String '^(package:|sdkVersion:|minSdkVersion:|targetSdkVersion:|native-code:|launchable-activity:|uses-permission:|application-label:)'
if ($meta -match '^uses-permission:') {throw 'Permissão inesperada'}
if (!($meta -match "^native-code:.*arm64-v8a")) {throw 'ABI incorreta'}
$zip=[IO.Compression.ZipFile]::OpenRead($apk)
try {
  foreach ($e in 'classes.dex','AndroidManifest.xml','assets/data/gui.xml','assets/data/extensions/aseprite-theme/theme.xml','assets/data/strings/pt_BR.ini','assets/data/EULA.txt','lib/arm64-v8a/libaseprite-android.so') {
    if ($zip.GetEntry($e).Length -le 0) { throw "Ausente $e" }
  }
  $so="$PSScriptRoot\test\verified.so"
  [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry('lib/arm64-v8a/libaseprite-android.so'), $so, $true)
  "Total de entradas no APK = $($zip.Entries.Count)"
} finally { $zip.Dispose() }
$elf=& "$llvm\llvm-readelf.exe" -h -l -d -W $so
if ($LASTEXITCODE -or !($elf -match 'Machine:\s+AArch64') -or !($elf -match '^\s*LOAD\s')) {throw 'Biblioteca ARM64 inválida'}
$elf | Select-String 'Machine:|LOAD |NEEDED'
if (($elf -match '^\s*LOAD\s') -notmatch '0x4000\s*$') {throw 'Alinhamento ELF inesperado'}
$exports=& "$llvm\llvm-nm.exe" --dynamic --defined-only $so
if ($LASTEXITCODE) {throw 'Falha ao listar símbolos JNI'}
$java=Get-Content -Raw "$PSScriptRoot\src\android\app\src\main\java\org\aseprite\android\AsepriteBridge.java"
$methods=[regex]::Matches($java,'public static native \w+ (\w+)\(')
if (!$methods.Count) {throw 'Nenhum método JNI encontrado'}
foreach ($m in $methods) {
   $symbol='Java_org_aseprite_android_AsepriteBridge_'+$m.Groups[1].Value
   if (!($exports -match ("\b"+$symbol+'$'))) { throw "Ausente $symbol" }
}
"JNI verificado, $($methods.Count) métodos"
Get-FileHash -LiteralPath $apk -Algorithm SHA256 | Format-List
