param([int]$Start=1,[int]$End=6,[int]$Cols=4,[int]$Width=368,[string]$Name="Proof")
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$labels=Get-Content -LiteralPath "$PSScriptRoot/Names.txt" -Encoding utf8
$root=Split-Path $PSScriptRoot
$h=[Math]::Round($Width*804/1542)
$pad=[int]($Width*.023)
$cap=[int]($Width*.091)
$rows=[math]::Ceiling(($End-$Start+1)/$Cols)
$sheet=[System.Drawing.Bitmap]::new([int]($Cols*($Width+$pad)+$pad),[int]($rows*($h+$pad+$cap)+$pad))
$g=[System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::FromArgb(245,242,232))
$g.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.TextRenderingHint='AntiAliasGridFit'
$font=[System.Drawing.Font]::new("Segoe UI", [single]($Width*.037), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$brush=[System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(36,55,49))
$numbrush=[System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(155,63,34))
for ($i=$Start; $i -le $End; $i++){
 $id=(@(2,6,9,13,36,37)[$i-1]).ToString('00')
 $path="$PSScriptRoot/originals/$id.jpg"
 $im=[System.Drawing.Image]::FromFile($path)
 $x=$pad+(($i-$Start)%$Cols)*($Width+$pad)
 $y=$pad+[math]::Floor(($i-$Start)/$Cols)*($h+$cap+$pad)
 $g.DrawImage($im,[int]$x,[int]$y,[int]$Width,[int]$h)
 $im.Dispose()
 $g.DrawString($id,$font,$numbrush,[single]$x,[single]($y+$h+$cap*.16))
 $g.DrawString($labels[([int]$id)-1],$font,$brush,[single]($x+$Width*.074),[single]($y+$h+$cap*.16))
}
$sheet.Save("$PSScriptRoot/$Name.jpg",[System.Drawing.Imaging.ImageFormat]::Jpeg)
$font.Dispose(); $g.Dispose(); $sheet.Dispose()
