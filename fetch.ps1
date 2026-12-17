param([string]$Url,[string]$Expected,[string]$Dest)
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$file = Join-Path 'downloads' ($Url.Split('/')[-1])
if (!(Test-Path -LiteralPath $file)) {
  curl.exe -fSLsS --retry 3 --connect-timeout 20 --max-time 600 -o "$file.part" $Url
  if ($LASTEXITCODE -ne 0) { throw "Download failed $Url" }
  Rename-Item -LiteralPath "$file.part" -NewName (Split-Path -Leaf $file)
}
$algo=if ($Expected.Length -eq 40) { 'SHA1' } else { 'SHA256' }
if ((Get-FileHash -LiteralPath $file -Algorithm $algo).Hash -ne $Expected) {throw "Hash mismatch $file"}
Write-Output "Verified $file"
New-Item -ItemType Directory -Path $Dest -Force | Out-Null
tar.exe -xf $file -C $Dest --strip-components 1
if ($LASTEXITCODE -ne 0) { throw "Unzip failed $file" }
Write-Output "Extracted $Dest"
