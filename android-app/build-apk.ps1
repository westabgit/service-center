$ErrorActionPreference = "Stop"

$base = "C:\Users\sobyo\.gemini\antigravity\scratch\service-center"
$toolsDir = "$base\.tools"
$javaHome = "$toolsDir\jdk"
$sdkRoot = "$toolsDir\android-sdk"
$buildTools = "$sdkRoot\build-tools\34.0.0"
$androidJar = "$sdkRoot\platforms\android-34\android.jar"

$appDir = "$base\android-app"
$srcDir = "$appDir\src\main"
$outDir = "$appDir\build"
$distDir = "$base\dist"

$env:JAVA_HOME = $javaHome
$env:PATH = "$javaHome\bin;$buildTools;$env:PATH"

# Sync latest web files into Android assets and web folder
Copy-Item "$base\index.html","$base\manifest.json","$base\icon.svg" -Destination "$srcDir\assets" -Force
Copy-Item "$base\index.html","$base\manifest.json","$base\icon.svg" -Destination "$base\web" -Force

# Prepare clean build directories
if (Test-Path $outDir) { Remove-Item $outDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path "$outDir\res-flat","$outDir\gen","$outDir\obj","$outDir\dex",$distDir | Out-Null

Write-Output "[1/6] Compiling Android resources (aapt2 compile)..."
& "$buildTools\aapt2.exe" compile --dir "$srcDir\res" -o "$outDir\res-flat\resources.zip"

Write-Output "[2/6] Linking resources & generating R.java (aapt2 link)..."
& "$buildTools\aapt2.exe" link `
  -I $androidJar `
  --manifest "$srcDir\AndroidManifest.xml" `
  -A "$srcDir\assets" `
  --java "$outDir\gen" `
  --min-sdk-version 24 `
  --target-sdk-version 34 `
  -o "$outDir\unaligned.apk" `
  "$outDir\res-flat\resources.zip"

Write-Output "[3/6] Compiling Java sources (javac)..."
$javaFiles = @(
  "$srcDir\java\kr\servicecenter\tv\MainActivity.java"
) + (Get-ChildItem "$outDir\gen" -Recurse -Filter "*.java" | ForEach-Object { $_.FullName })

& "$javaHome\bin\javac.exe" `
  -source 11 -target 11 `
  -encoding UTF-8 `
  -classpath $androidJar `
  -d "$outDir\obj" `
  @javaFiles

Write-Output "[4/6] Converting bytecode to Android DEX (d8)..."
$classFiles = Get-ChildItem "$outDir\obj" -Recurse -Filter "*.class" | ForEach-Object { $_.FullName }
& "$buildTools\d8.bat" --min-api 24 --lib $androidJar --output "$outDir\dex" @classFiles

Write-Output "[5/6] Packaging classes.dex into APK & zipalign..."
Push-Location "$outDir\dex"
& "$javaHome\bin\jar.exe" uf "$outDir\unaligned.apk" classes.dex
Pop-Location

& "$buildTools\zipalign.exe" -f -p 4 "$outDir\unaligned.apk" "$outDir\aligned.apk"

Write-Output "[6/6] Signing APK..."
$keystore = "$appDir\service-center-release.keystore"
if (!(Test-Path $keystore)) {
  & "$javaHome\bin\keytool.exe" -genkeypair -v `
    -keystore $keystore `
    -alias servicecenter `
    -keyalg RSA -keysize 2048 -validity 10000 `
    -storepass servicecenter2026 -keypass servicecenter2026 `
    -dname "CN=Service Center TV, OU=App, O=ServiceCenter, L=Seoul, C=KR"
}

$apkOut = "$distDir\service-center-v1.0.apk"
& "$buildTools\apksigner.bat" sign `
  --ks $keystore `
  --ks-key-alias servicecenter `
  --ks-pass pass:servicecenter2026 `
  --key-pass pass:servicecenter2026 `
  --out $apkOut `
  "$outDir\aligned.apk"

Write-Output "=== VERIFYING APK SIGNATURE ==="
& "$buildTools\apksigner.bat" verify --verbose $apkOut
$item = Get-Item $apkOut
Write-Output "SUCCESS! Built APK: $($item.FullName) ($([Math]::Round($item.Length / 1KB, 1)) KB)"
