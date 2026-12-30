# Bundle only the verified image pairs. Zip entries share one flat directory.
$ErrorActionPreference='Stop'
$root=Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../previews')
$dir=Join-Path $root '765-detail'
$target=Join-Path $root 'NKP765-detail-pairs.zip'
$checksFile=Join-Path $root '../benchmarks/engineer/765-graphite.json'
$notes=Get-Content -LiteralPath (Join-Path $dir 'README.md') -Raw -Encoding utf8
$notes=$notes -replace '(?m)^(\[Open the matched photographs\]\(index.html\)) .*$', '$1'
$notes=$notes -replace '(?m) The \[earlier comparison set\].*$', ''
$notes=$notes.Replace('../../benchmarks/engineer/765-graphite.json','verification.json')
$notes=$notes.Replace('[client render check](../../benchmarks/engineer/Rendering765.luau)','client render check')
$notes=$notes.Split('## Reproduction and checks')[0].TrimEnd()
if ($notes.Contains('(../')) {throw 'Missing files in the portable notes'}
$docs=@{'README.md'=[Text.Encoding]::UTF8.GetBytes($notes);'verification.json'=[IO.File]::ReadAllBytes($checksFile)}
$ids=(Get-Content -LiteralPath (Join-Path $dir 'cameras.json') -Raw| ConvertFrom-Json).views.PSObject.Properties.Name
$alignment=Get-Content -LiteralPath (Join-Path $dir 'alignment.json') -Raw | ConvertFrom-Json
$checks=$alignment.PSObject.Properties.Name
if ($ids.Count -ne $checks.Count) {throw 'Alignment incomplete'}
$files=@('index.html','cameras.json','alignment.json')
foreach($id in $ids){
 if ($id -notmatch '^[a-z0-9]+$' -or $id -notin $checks){throw "Bad camera name or missing measurement $id"}
 $result=$alignment.$id
 if ($result.moving) {
  if ($result.moving.hits -lt ($result.moving.expected-1)) {throw "Check the projected positions in $id"}
 } elseif ($result.mode -ne '0,0') {throw "Check the stationary landmarks in $id"}
 $files+=@("$id-before.jpg","$id-after.jpg")
}
$inputs=foreach($f in $files){$file=Join-Path $dir $f; if(!(Test-Path -LiteralPath $file)){throw $file}; $file}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$stream=[IO.File]::Open($target,[IO.FileMode]::Create,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
try {
 $archive=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Create,$true)
 try {
  foreach($name in $docs.Keys) {
    $entry=$archive.CreateEntry($name)
    $s=$entry.Open()
    try { $s.Write($docs[$name],0,$docs[$name].Length) } finally { $s.Dispose() }
  }
  foreach($path in $inputs) {
    $fn=[IO.Path]::GetFileName($path)
    $level=if ($fn.EndsWith('.jpg')) { [IO.Compression.CompressionLevel]::NoCompression } else { [IO.Compression.CompressionLevel]::Optimal }
    $entry=[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $path, $fn, $level)
  }
 } finally {$archive.Dispose()}
} finally {$stream.Dispose()}
$archive=[IO.Compression.ZipFile]::OpenRead($target)
try {
 if($archive.Entries.Count -ne $files.Count+$docs.Count){throw 'item count'}
 $count=0
 foreach($name in $docs.Keys) {
   $s=$archive.GetEntry($name).Open()
   $memory=[IO.MemoryStream]::new($docs[$name])
   try {
     if ((Get-FileHash -InputStream $s).Hash -ne (Get-FileHash -InputStream $memory).Hash) {throw "zip mismatch $name"}
   } finally { $s.Dispose(); $memory.Dispose() }
   $count++
 }
 foreach($f in $files) {
   $entry=$archive.GetEntry($f); $s=$entry.Open()
   try { $check=(Get-FileHash -Algorithm SHA256 -InputStream $s).Hash } finally { $s.Dispose() }
   if($check -ne (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $dir $f)).Hash){throw "zip mismatch $f"}
   $count++
 }
 Write-Output "$count entries verified, $($ids.Count) aligned pairs"
} finally { $archive.Dispose() }
Get-Item -LiteralPath $target | Format-Table Name,Length
