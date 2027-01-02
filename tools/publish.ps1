# publish.ps1 - copy .gsm by manifest.json, build README and zips, commit, push, GitHub release.
# UTF-8 with BOM (Windows PowerShell 5.1); object texts live in manifest.json / readme_head.md.
# Usage:  .\tools\publish.ps1 [-Tag 2026.11.29] [-NoRelease] [-DryRun]
param(
    [string]$Tag = (Get-Date -Format 'yyyy.MM.dd'),
    [switch]$NoRelease,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$gh   = 'C:\Program Files\GitHub CLI\gh.exe'
$utf8 = New-Object System.Text.UTF8Encoding($false)
Add-Type -AssemblyName System.IO.Compression.FileSystem

$m = [IO.File]::ReadAllText("$repo\manifest.json", $utf8) | ConvertFrom-Json
$src = $m.source_root
$objDir = Join-Path $repo 'objects'
$dist = Join-Path $repo 'dist'

# 1. copy objects (objects/ is rebuilt from scratch so removed entries disappear)
$missing = @()
foreach ($o in $m.objects) { if (-not (Test-Path -LiteralPath (Join-Path $src $o.file))) { $missing += $o.file } }
if ($missing) { throw "Not found in source_root:`n  " + ($missing -join "`n  ") }
if (Test-Path $objDir) { Remove-Item $objDir -Recurse -Force }
foreach ($o in $m.objects) {
    $dst = Join-Path $objDir $o.file
    New-Item -ItemType Directory -Force (Split-Path $dst -Parent) | Out-Null
    Copy-Item -LiteralPath (Join-Path $src $o.file) -Destination $dst
}
Write-Host ("Copied {0} objects" -f $m.objects.Count)
# bundles: folder with macros / tables that objects need; not listed as objects, goes to the section zip and the full zip
$bundle = @()
foreach ($b in $m.bundles) {
    if (-not (Test-Path -LiteralPath $b.from)) { throw "Bundle not found: $($b.from)" }
    New-Item -ItemType Directory -Force (Join-Path $objDir $b.to) | Out-Null
    foreach ($f in (Get-ChildItem -LiteralPath $b.from -File)) {
        $rel = Join-Path $b.to $f.Name
        Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $objDir $rel)
        $bundle += [pscustomobject]@{ file = $rel; sec = $b.sec }
    }
}
Write-Host ("Bundle files: {0}" -f $bundle.Count)

# 2. README
function Get-RawUrl([string]$rel) {
    $parts = ($rel -replace '\\','/').Split('/') | ForEach-Object { [Uri]::EscapeDataString($_) }
    "https://github.com/$($m.repo)/raw/main/objects/" + ($parts -join '/')
}
# previews: WebP rendered for the site (calc/static/calc/gdl_img, name = sha1(path with '/')[0..9]); copied to previews/
$imgSrc = 'C:\Users\drid\YandexDisk\AI\Claude\Расчеты\Онлайн\calc\static\calc\gdl_img'
$prevDir = Join-Path $repo 'previews'
if (Test-Path $prevDir) { Remove-Item $prevDir -Recurse -Force }
$sha1 = [Security.Cryptography.SHA1]::Create(); $prevCount = 0
function Get-Preview([string]$rel) {
    $h = (($sha1.ComputeHash($utf8.GetBytes(($rel -replace '\\','/'))) | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0,10)
    $f = "$imgSrc\gdl_$h.webp"
    if (-not (Test-Path -LiteralPath $f)) { return '' }
    New-Item -ItemType Directory -Force $prevDir | Out-Null
    Copy-Item -LiteralPath $f -Destination "$prevDir\gdl_$h.webp"; $script:prevCount++
    "<img src=`"previews/gdl_$h.webp`" width=`"96`">"
}
$secKeys = @($m.sections.PSObject.Properties.Name)
$pk = foreach ($k in $secKeys) {
    $s = $m.sections.$k
    "| $($s.ru) / $($s.en) | [gdl-library-$k.zip](https://github.com/$($m.repo)/releases/latest/download/gdl-library-$k.zip) |"
}
$rows = New-Object System.Collections.Generic.List[string]
foreach ($k in $secKeys) {
    $s = $m.sections.$k
    $rows.Add("")
    $rows.Add("### $($s.ru) · $($s.en)")
    $rows.Add("")
    $rows.Add("| Вид | Объект | Object | Статус | Нужно / Requires | .gsm |")
    $rows.Add("|---|---|---|---|---|---|")
    foreach ($o in ($m.objects | Where-Object { $_.sec -eq $k })) {
        $st = if ($o.status) { $o.status } elseif ($o.macro) { 'macro' } else { '' }
        $rq = if ($o.req) { ($o.req | ForEach-Object { $_ }) -join ', ' } else { '' }
        $name = Split-Path $o.file -Leaf
        $pv = Get-Preview $o.file
        $rows.Add("| $pv | $($o.ru) | $($o.en) | $st | $rq | [$name]($(Get-RawUrl $o.file)) |")
    }
}
$head = [IO.File]::ReadAllText("$repo\tools\readme_head.md", $utf8)
$readme = $head.Replace('{{PACKAGES}}', ($pk -join "`n")).Replace('{{TABLE}}', ($rows -join "`n").Trim())
[IO.File]::WriteAllText("$repo\README.md", $readme, $utf8)
Write-Host "README.md written, previews: $prevCount"
# site ml4nk reads the same manifest (pages/gdl_manifest.json); deploy the site separately
$site = 'C:\Users\drid\YandexDisk\AI\Claude\Расчеты\Онлайн\pages'
if (-not $DryRun -and (Test-Path -LiteralPath $site)) { Copy-Item "$repo\manifest.json" (Join-Path $site 'gdl_manifest.json'); Write-Host 'manifest -> site' }

# 3. zips (UTF-8 entry names; one root folder so the archive opens as a library)
if (Test-Path $dist) { Remove-Item $dist -Recurse -Force }
New-Item -ItemType Directory $dist | Out-Null
function New-Pack([string]$name, $objs) {
    # entry names with '/' (PS 5.1 CreateFromDirectory writes '\', which breaks the zip spec)
    $zip = [IO.Compression.ZipFile]::Open((Join-Path $dist "$name.zip"), 'Create', [Text.Encoding]::UTF8)
    try {
        foreach ($o in $objs) {
            $entry = 'ml4nk GDL/' + ($o.file -replace '\\','/')
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $objDir $o.file), $entry, 'Optimal')
        }
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, "$repo\LICENSE", 'ml4nk GDL/LICENSE.txt', 'Optimal')
    } finally { $zip.Dispose() }
}
New-Pack 'gdl-library-full' (@($m.objects) + $bundle)
foreach ($k in $secKeys) {
    New-Pack "gdl-library-$k" @((@($m.objects) + $bundle) | Where-Object { $_.sec -eq $k -or $_.sec -eq '*' })
}
Get-ChildItem $dist | ForEach-Object { Write-Host ("  {0}  {1:N0} KB" -f $_.Name, ($_.Length/1KB)) }

if ($DryRun) { Write-Host 'DryRun: no commit, no release'; return }

# 4. commit + push
Push-Location $repo
try {
    git add -A
    $changes = git status --porcelain
    if ($changes) {
        $msgFile = Join-Path $env:TEMP 'gdl-library-commit.txt'
        [IO.File]::WriteAllText($msgFile, "Release $Tag`n`nObjects: $($m.objects.Count)`n`nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`n", $utf8)
        git commit -q -F $msgFile
        Remove-Item $msgFile
    } else { Write-Host 'No changes to commit' }
    git push -q origin main
    if ($LASTEXITCODE) { throw 'git push failed' }

    # 5. release
    if (-not $NoRelease) {
        $notes = Join-Path $env:TEMP 'gdl-library-notes.md'
        $n = @("GDL library $Tag - Archicad $($m.archicad), $($m.objects.Count) objects.", '',
               'Full library: gdl-library-full.zip. Sections: ' + (($secKeys | ForEach-Object { "gdl-library-$_.zip" }) -join ', ') + '.', '',
               'License CC BY 4.0, author ml4nk.asia. See README for the object list and disclaimer.')
        [IO.File]::WriteAllText($notes, ($n -join "`n"), $utf8)
        & $gh release create $Tag (Get-ChildItem "$dist\*.zip").FullName --repo $m.repo --title "GDL library $Tag" --notes-file $notes --latest
        if ($LASTEXITCODE) { throw 'gh release create failed' }
        Remove-Item $notes
    }
} finally { Pop-Location }
Write-Host "Done: https://github.com/$($m.repo)"
