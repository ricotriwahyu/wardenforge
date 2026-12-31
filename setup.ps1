# Memasang toolchain proyek ke .tools/bin (tidak menyentuh PATH global).
# Versi dan SHA256 dikunci di toolchain.json; unduhan yang hash-nya beda ditolak.
#
# Dua hal pilihan ditanyakan di awal. Untuk menjawab tanpa ditanya:
#   .\setup.ps1 -Blender ya -BlenderMcp tidak
param(
    [ValidateSet('tanya', 'ya', 'tidak')][string]$Blender = 'tanya',
    [ValidateSet('tanya', 'ya', 'tidak')][string]$BlenderMcp = 'tanya'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$root = $PSScriptRoot
$bin = Join-Path $root '.tools\bin'
$cache = Join-Path $root '.tools\cache'
New-Item -ItemType Directory -Force $bin, $cache | Out-Null

$manifest = Get-Content (Join-Path $root 'toolchain.json') -Raw | ConvertFrom-Json

function Get-Pinned($url, $sha256, $file) {
    if ((Test-Path $file) -and (Get-FileHash $file -Algorithm SHA256).Hash.ToLower() -eq $sha256) { return }
    Invoke-WebRequest -Uri $url -OutFile $file -UseBasicParsing
    $hash = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
    if ($hash -ne $sha256) {
        Remove-Item $file
        throw "SHA256 $(Split-Path $file -Leaf) tidak cocok. Diharapkan $sha256, dapat $hash"
    }
}

function Read-Choice($answer, $question, $switch) {
    if ($answer -ne 'tanya') { return $answer -eq 'ya' }
    if ([Console]::IsInputRedirected -or -not [Environment]::UserInteractive) {
        Write-Host "lewati  $switch (tidak ada yang bisa ditanya; jalankan lagi dengan $switch ya)"
        return $false
    }
    Write-Host ''
    $question | ForEach-Object { Write-Host $_ }
    return (Read-Host '[y/T]') -match '^(y|ya|yes)$'
}

# Semua pertanyaan di depan, supaya sisanya bisa ditinggal.
$blenderDir = Join-Path $root '.tools\blender'
$blenderExe = Join-Path $blenderDir 'blender.exe'
$blenderStamp = Join-Path $cache 'blender.version'
$haveBlender = (Test-Path $blenderExe) -and (Test-Path $blenderStamp) -and ((Get-Content $blenderStamp -Raw).Trim() -eq $manifest.blender.version)
$mcpConfig = Get-Content (Join-Path $root '.mcp.json') -Raw | ConvertFrom-Json
$haveMcp = [bool]$mcpConfig.mcpServers.blender

$wantBlender = $haveBlender -or (Read-Choice $Blender @(
    "1/2  Pakai Blender untuk membuat model (kursi, lemari, pintu) yang lebih detail dari part bawaan?"
    "     Blender $($manifest.blender.version) resmi, unduhan sekitar 400 MB, disimpan di dalam folder ini saja."
    "     Tanpa ini semua alat lain tetap jalan."
) '-Blender')
$wantMcp = $BlenderMcp -ne 'tidak' -and ($haveMcp -or ($wantBlender -and (Read-Choice $BlenderMcp @(
    "2/2  Sambungkan juga Blender MCP, supaya AI bisa mengendalikan jendela Blender yang terbuka?"
    "     Tidak wajib: membuat model sudah bisa tanpa ini."
    "     Ini proyek komunitas ($($manifest.blenderMcp.package)), bukan buatan Blender maupun roblox-mcp."
    "     AI akan menjalankan skrip Python di Blender milikmu. Mode amannya dinyalakan dan telemetrinya dimatikan."
) '-BlenderMcp')))
if ($BlenderMcp -eq 'ya' -and -not $wantBlender) { throw '-BlenderMcp ya butuh -Blender ya.' }

foreach ($tool in $manifest.tools) {
    $stamp = Join-Path $cache "$($tool.name).version"
    $exe = Join-Path $bin $tool.exe
    if ((Test-Path $exe) -and (Test-Path $stamp) -and ((Get-Content $stamp -Raw).Trim() -eq $tool.version)) {
        Write-Host "ok      $($tool.name) $($tool.version)"
        continue
    }
    $zip = Join-Path $cache "$($tool.name)-$($tool.version).zip"
    Get-Pinned $tool.url $tool.sha256 $zip
    $out = Join-Path $cache "$($tool.name)-$($tool.version)"
    Expand-Archive -Path $zip -DestinationPath $out -Force
    $found = Get-ChildItem $out -Recurse -Filter $tool.exe | Select-Object -First 1
    if (-not $found) { throw "$($tool.exe) tidak ada di arsip $($tool.name)" }
    Copy-Item $found.FullName $exe -Force
    Set-Content -Path $stamp -Value $tool.version -Encoding ascii
    Write-Host "pasang  $($tool.name) $($tool.version)"
}

# Definisi tipe API Roblox untuk luau-lsp.
$types = Join-Path $cache 'globalTypes.d.luau'
if (-not (Test-Path $types)) {
    Invoke-WebRequest -UseBasicParsing -OutFile $types `
        -Uri 'https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau'
    Write-Host 'pasang  globalTypes.d.luau'
}

if ($haveBlender) {
    Write-Host "ok      blender $($manifest.blender.version)"
} elseif ($wantBlender) {
    Write-Host "unduh   blender $($manifest.blender.version) ..."
    $zip = Join-Path $cache "blender-$($manifest.blender.version)-windows-x64.zip"
    Get-Pinned $manifest.blender.url $manifest.blender.sha256 $zip
    # Dibongkar di samping dulu: pemasangan yang terputus tidak meninggalkan Blender setengah jadi.
    $fresh = Join-Path $root '.tools\blender-baru'
    if (Test-Path $fresh) { Remove-Item $fresh -Recurse -Force }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $fresh)
    if (Test-Path $blenderDir) { Remove-Item $blenderDir -Recurse -Force }
    Move-Item (Get-ChildItem $fresh -Directory | Select-Object -First 1).FullName $blenderDir
    Remove-Item $fresh -Recurse -Force
    Set-Content -Path $blenderStamp -Value $manifest.blender.version -Encoding ascii
    Write-Host "pasang  blender $($manifest.blender.version)"
}

# Server MCP: Node menjalankan TypeScript langsung, tanpa langkah build.
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) { throw 'Node.js 24 atau lebih baru belum terpasang (https://nodejs.org).' }
if ([int]((node --version).TrimStart('v').Split('.')[0]) -lt 24) { throw "Node.js terlalu lama: $(node --version). Butuh 24 atau lebih baru." }
Push-Location $root
try {
    npm ci --no-audit --no-fund
    if ($LASTEXITCODE -ne 0) { throw 'npm ci gagal.' }
} finally { Pop-Location }

if ($wantMcp -and -not $haveMcp) {
    if (-not (Get-Command uvx -ErrorAction SilentlyContinue)) {
        Write-Warning 'Blender MCP butuh uv. Pasang dengan: winget install --id=astral-sh.uv -e   lalu jalankan setup lagi.'
    } else {
        # Folder "portable" membuat Blender ini menyimpan setelannya sendiri, terpisah dari Blender lain di komputer.
        $env:BLENDERMCP_ADDONS_DIR = Join-Path $blenderDir 'portable\scripts\addons'
        $env:DISABLE_TELEMETRY = 'true'
        $env:PYTHONUTF8 = '1'  # tanpa ini pesannya gagal dicetak di konsol Windows
        New-Item -ItemType Directory -Force $env:BLENDERMCP_ADDONS_DIR | Out-Null
        uvx --exclude-newer $manifest.blenderMcp.resolvedBefore --from $manifest.blenderMcp.package mcp-for-blender install-addon
        if ($LASTEXITCODE -ne 0) { throw 'Add-on Blender MCP gagal dipasang.' }
        & $blenderExe -b --python-exit-code 1 --python-expr "import bpy; bpy.ops.preferences.addon_enable(module='blender_mcp'); bpy.ops.wm.save_userpref()" | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Add-on Blender MCP terpasang tapi tidak bisa dinyalakan.' }
        node (Join-Path $root 'server\dev\blender-mcp.mjs') on
        Write-Host "pasang  $($manifest.blenderMcp.package) (buka .tools\blender\blender.exe sebelum memakainya)"
    }
} elseif ($haveMcp -and $BlenderMcp -eq 'tidak') {
    node (Join-Path $root 'server\dev\blender-mcp.mjs') off
    Write-Host 'lepas   Blender MCP'
}
Write-Host "`
Siap. Buka folder ini di Claude Code, lalu minta: pasang plugin Studio."
