param(
    [string]$ToolchainRoot = 'D:\CodexWork\flutter-rk3562\tools',
    [string]$Sdk = "$env:USERPROFILE\.agents\skills\haasui-falcon-app\templates\jsapi\iot-miniapp-sdk",
    [string]$Distro = 'QtBuild-24.04',
    [string]$CliRoot = "$env:APPDATA\npm\node_modules\aiot-vue-cli"
)
$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
$package = Get-Content "$project/package.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$cli = Get-Content "$CliRoot/package.json" -Raw -Encoding UTF8 | ConvertFrom-Json
if ($cli.version -ne $package.devDependencies.'aiot-vue-cli') { throw 'Unexpected Falcon CLI version' }

function ConvertTo-WslPath([string]$Path) {
    $fullPath = [IO.Path]::GetFullPath($Path)
    if ($fullPath -notmatch '^([A-Za-z]):\\(.*)$') { throw "Cannot map path $fullPath" }
    '/mnt/' + $Matches[1].ToLowerInvariant() + '/' + $Matches[2].Replace('\','/')
}

$compiler = ConvertTo-WslPath "$ToolchainRoot/aarch64--glibc--stable-2018.11-1/bin/aarch64-buildroot-linux-gnu-gcc"
$node = "$ToolchainRoot/node-v18.20.8-win-x64/node.exe"
$stage = Join-Path $project "build/$(New-Guid)"
$dist = Join-Path $project 'dist'
New-Item -ItemType Directory -Path "$stage/assets", "$stage/libs", $dist -Force | Out-Null
Copy-Item "$project/src" $stage -Recurse
Copy-Item "$project/package.json", "$project/icon.png" $stage
Copy-Item "$project/assets/speaker-control.sh" "$stage/assets/"
$library = "$stage/libs/libjsapi_speaker_control.so"
$backend = "$stage/assets/speaker-route"
$options = @('-std=gnu11','-O2','-Wall','-Wextra','-Werror','-s')
& wsl -d $Distro -- $compiler @options (ConvertTo-WslPath "$project/native/route.c") '-o' (ConvertTo-WslPath $backend)
if ($LASTEXITCODE) { throw 'Audio route build failed' }
& wsl -d $Distro -- $compiler @options '-fPIC' '-fvisibility=hidden' '-shared' '-isystem' (ConvertTo-WslPath "$Sdk/include") (ConvertTo-WslPath "$project/native/jsapi.c") '-o' (ConvertTo-WslPath $library)
if ($LASTEXITCODE) { throw 'Falcon JSAPI build failed' }

Push-Location $stage
try {
    & $node "$CliRoot/src/cli.js" -c -q -p
    if ($LASTEXITCODE) { throw 'Falcon AMR build failed' }
    $artifact = "$($package.appid).$($package.version.Replace('.', '_')).amr"
    & python "$project/check-amr.py" $artifact "$project/package.json"
    if ($LASTEXITCODE) { throw 'AMR inspection failed' }
    $output = Join-Path $dist "SpeakerControl-AArch64-$($package.version).amr"
    Copy-Item -LiteralPath $artifact -Destination $output -Force
    Get-FileHash -LiteralPath $output -Algorithm SHA256
} finally {
    Pop-Location
}
