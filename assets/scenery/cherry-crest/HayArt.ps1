Add-Type -AssemblyName System.Drawing
$bmp=[Drawing.Bitmap]::new(1024,512)
$g=[Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode='AntiAlias'
function PaintBrushHex($hex){[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))}
$r=PaintBrushHex 'A22A20'
$c=PaintBrushHex 'FFF1C7'
$d=PaintBrushHex '581412'
$y=PaintBrushHex 'F6BC36'
$l=PaintBrushHex '7FA038'
$g.Clear($d.Color)
$g.FillRectangle($c,5,5,1014,246)
$g.FillRectangle($r,12,12,1000,232)

function DrawFarmText($str,$x,$top,$w,$h){
 $p=[Drawing.Drawing2D.GraphicsPath]::new()
 $p.AddString($str,[Drawing.FontFamily]::new('Rockwell'),1,100,[Drawing.PointF]::new(0,0),[Drawing.StringFormat]::GenericDefault)
 $b=$p.GetBounds()
 $p.Transform([Drawing.Drawing2D.Matrix]::new($w/$b.Width,0,0,$h/$b.Height,$x-$b.X*$w/$b.Width,$top-$b.Y*$h/$b.Height+5))
 $g.FillPath($d,$p)
 $p.Transform([Drawing.Drawing2D.Matrix]::new(1,0,0,1,0,-5))
 $g.FillPath($c,$p)
}
$g.Clear($r.Color)
$b=PaintBrushHex '372119'
$w=PaintBrushHex 'B88146'
$g.FillRectangle($c,367,5,139,500)
$g.FillRectangle($r,370,223,133,81)
$g.FillRectangle($l,370,304,133,81)
$g.FillRectangle($y,370,385,133,116)
function LetterFarm($str,$x,$top,$width,$height,$ink){
 $p=[Drawing.Drawing2D.GraphicsPath]::new()
 $p.AddString($str,[Drawing.FontFamily]::new('Rockwell'),1,100,[Drawing.PointF]::new(0,0),[Drawing.StringFormat]::GenericDefault)
 $q=$p.GetBounds()
 $p.Transform([Drawing.Drawing2D.Matrix]::new($width/$q.Width,0,0,$height/$q.Height,$x-$q.X*$width/$q.Width,$top-$q.Y*$height/$q.Height))
 $g.FillPath($ink,$p)
}
LetterFarm 'For your safety' 380 33 112 21 $b
LetterFarm 'Please crawl' 383 84 107 17 $b
LetterFarm 'one at a time' 383 113 107 17 $b
LetterFarm 'through the' 383 142 107 17 $b
LetterFarm 'hay tunnels' 383 171 107 17 $b
LetterFarm 'Cherry Cobs' 379 250 115 24 $c
LetterFarm 'Lil Kernels' 379 331 115 24 $c
LetterFarm 'Tiny Sprout' 379 411 115 24 $b
LetterFarm 'Hay Tunnels' 392 453 90 16 $b
LetterFarm 'CHERRY CREST' 60 157 230 27 $c
LetterFarm 'HAY TUNNELS' 74 192 202 23 $c
LetterFarm 'Farm Yard Fun!' 115 227 123 13 $c
function OvalFarm($ink,$x,$y,$a,$h){$g.FillEllipse($ink,$x,$y,$a,$h)}
foreach($v in 0,1,2){
 $g.ResetTransform()
 if($v -eq 0){$g.TranslateTransform(174,97)}elseif($v -eq 1){$g.TranslateTransform(47,351)}else{$g.TranslateTransform(303,351)}
 $g.FillRectangle($b,-42,-55,84,110);$g.FillRectangle($c,-37,-50,74,100);$g.FillRectangle($w,-31,-44,62,88)
 if($v -eq 1){
 OvalFarm $b -43 -28 86 27
 OvalFarm $c -28 -31 56 71
 OvalFarm $b -26 -23 24 33
 OvalFarm $c -18 -13 7 8
 OvalFarm $b 10 -14 7 9
 OvalFarm $d -26 11 52 35
 OvalFarm $c -24 13 48 30
 foreach($i in -12,6){OvalFarm $b $i 21 6 12}
 }else{
 OvalFarm $b -28 -6 57 47;OvalFarm $c -25 -5 52 43
 OvalFarm $r -19 -35 14 21;OvalFarm $r -9 -40 17 25
 OvalFarm $c -22 -24 33 48;OvalFarm $b -15 -15 7 8
 OvalFarm $y -32 -7 16 9;OvalFarm $y -4 5 26 19
 }
}
$g.ResetTransform()
$g.FillRectangle($c,530,0,50,512)
$g.FillRectangle((PaintBrushHex '25519B'),590,0,400,512)
$bmp.Save((Join-Path $PSScriptRoot 'textures/HayArt.png'),[Drawing.Imaging.ImageFormat]::Png)
$sb=[Text.StringBuilder]::new()
$n=0;$last=-1
for($j=0;$j -lt 512;$j++){for($i=0;$i -lt 512;$i++){
 $v=$bmp.GetPixel($i,$j)
 $k=if($v.G -gt 110 -and $v.R -lt 165){4}elseif($v.G -gt 150 -and $v.B -lt 115){3}elseif($v.G -gt 155){1}elseif($v.R -lt 128){2}elseif($v.G -gt 90){5}else{0}
 if($k -ne $last -or $n -ge 4095){if($n){[void]$sb.Append(($last*4096+$n).ToString('x4'))};$last=$k;$n=0};$n++
}}
[void]$sb.Append(($last*4096+$n).ToString('x4'))
[IO.File]::WriteAllText((Join-Path $PWD 'Hay.rle'),$sb.ToString())
$sb.Length
