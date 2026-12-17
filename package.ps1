param([switch]$JavaOnly)
. "$PSScriptRoot\android-env.ps1"
function Invoke-BuildTool {
    param([string]$File, [string[]]$Arguments)
    & $File @Arguments
    if ($LASTEXITCODE -ne 0) {throw "Erro em $File ($LASTEXITCODE)"}
}
$src="$PSScriptRoot\src"
$main="$src\android\app\src\main"
$out="$PSScriptRoot\package"
$work="$out\tmp-$([Guid]::NewGuid().ToString('N').Substring(0,8))"
$release="$out\Aseprite-Android-arm64.apk"
$version='1.x-dev-e0bf1a7'
New-Item -ItemType Directory -Force -Path "$work\java","$work\classes","$work\dex" | Out-Null
Invoke-BuildTool "$tools\aapt2.exe" @('compile','--dir',"$main\res",'-o',"$work\res.zip")
Invoke-BuildTool "$tools\aapt2.exe" @('link','-o',"$work\app.apk",'-I',$jar,'--manifest',"$main\AndroidManifest.xml",'--version-code','1','--version-name',$version,'--java',"$work\java","$work\res.zip")
$sources=@(Get-ChildItem -Path "$main\java","$work\java" -Recurse -Filter *.java | ForEach-Object { $_.FullName })
Invoke-BuildTool 'javac.exe' (@('-encoding','UTF-8','-source','8','-target','8','-bootclasspath',"$jar;$tools\core-lambda-stubs.jar",'-d',"$work\classes") + $sources)
$classes=@(Get-ChildItem -LiteralPath "$work\classes" -Recurse -Filter *.class | ForEach-Object { $_.FullName })
Invoke-BuildTool "$tools\d8.bat" (@('--release','--min-api','23','--lib',$jar,'--output',"$work\dex") + $classes)
if ($JavaOnly) {Write-Output "Java OK. $($classes.Count) classes."; return}
$lib='libaseprite-android.so'
Invoke-BuildTool "$llvm\llvm-strip.exe" @('--strip-unneeded','-o',"$work\$lib","$native\lib\$lib")
$zip=[IO.Compression.ZipFile]::Open("$work\app.apk",[IO.Compression.ZipArchiveMode]::Update)
function Add-PackageFile([string]$File, [string]$Entry) {
    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$File,$Entry,[IO.Compression.CompressionLevel]::Optimal) | Out-Null
}
try {
    Add-PackageFile "$work\dex\classes.dex" 'classes.dex'
    Add-PackageFile "$work\$lib" "lib/arm64-v8a/$lib"
    Get-ChildItem -LiteralPath "$src\data" -Recurse -File | ForEach-Object {
        $rel=$_.FullName.Substring($src.Length+1).Replace('\','/')
        Add-PackageFile $_.FullName "assets/$rel"
    }
    Add-PackageFile "$PSScriptRoot\locale\CREDITOS.md" "assets/data/docs/TRANSLATORS.md"
    Add-PackageFile "$PSScriptRoot\locale\LICENSE.txt" "assets/data/docs/CC-BY-4.0.txt"
    foreach ($extra in 'README.md','AUTHORS.md','EULA.txt','docs/LICENSES.md') {
        Add-PackageFile "$src\$extra" "assets/data/$extra"
    }
} finally {$zip.Dispose()}
Invoke-BuildTool "$tools\zipalign.exe" @('-f','-P','16','4',"$work\app.apk","$work\aligned.apk")
$key="$PSScriptRoot\signing"
New-Item -ItemType Directory -Force -Path $key | Out-Null
$ks="$key\local.p12"
$pw="$key\password.dpapi"
try {
    if (!(Test-Path -LiteralPath $ks)) {
        $env:LOCAL_APK_PASS=[Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
        ConvertTo-SecureString $env:LOCAL_APK_PASS -AsPlainText -Force | ConvertFrom-SecureString | Set-Content -Encoding ascii -LiteralPath $pw
        Invoke-BuildTool 'keytool.exe' @('-genkeypair','-keystore',$ks,'-storetype','PKCS12','-storepass:env','LOCAL_APK_PASS','-alias','personal','-keyalg','RSA','-keysize','3072','-validity','10000','-dname','CN=Personal Android Build')
    } else {
        $secure=Get-Content -LiteralPath $pw | ConvertTo-SecureString
        $env:LOCAL_APK_PASS=[Net.NetworkCredential]::new('local',$secure).Password
    }
    Invoke-BuildTool "$tools\apksigner.bat" @('sign','--ks',$ks,'--ks-pass','env:LOCAL_APK_PASS','--v4-signing-enabled','false','--out',"$work\signed.apk","$work\aligned.apk")
} finally { $env:LOCAL_APK_PASS=$null }
Invoke-BuildTool "$tools\apksigner.bat" @('verify','--verbose','--print-certs',"$work\signed.apk")
Invoke-BuildTool "$tools\zipalign.exe" @('-c','-P','16','4',"$work\signed.apk")
Copy-Item -LiteralPath "$work\signed.apk" -Destination $release -Force
Get-FileHash -LiteralPath $release -Algorithm SHA256 | Format-List
