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
$g.Clear($b.Color)
function FrameFarm($x,$y,$width,$height) {
 $g.FillRectangle($c,$x,$y,$width,$height)
 $g.FillRectangle($r,($x+5),($y+5),($width-10),($height-10))
}
FrameFarm 2 2 502 222
LetterFarm 'Solar Shed' 34 32 437 101 $c
LetterFarm 'Harvesting Sun Power' 38 154 430 43 $c
FrameFarm 515 2 260 176
LetterFarm 'Gathering' 533 24 222 52 $c
LetterFarm 'Barn' 558 95 168 55 $c
FrameFarm 782 2 238 152
LetterFarm 'Solar Power' 796 21 208 35 $c
LetterFarm 'Sunlight becomes' 803 76 194 20 $c
LetterFarm 'electricity' 835 109 128 19 $c
$g.FillRectangle($d,2,235,502,275)
$g.FillRectangle($y,2,400,502,110)
$g.FillEllipse($d,2,352,502,77)
LetterFarm 'Another Solar Installation by' 55 251 396 34 $c
LetterFarm 'SunLion' 24 321 165 36 $c
LetterFarm 'Energy' 322 305 153 30 $c
LetterFarm 'Systems Inc.' 297 347 189 24 $c
$g.FillEllipse($y,223,311,62,62)
foreach($i in 0..15){$g.TranslateTransform(254,342);$g.RotateTransform($i*22.5);$g.FillRectangle($y,-2,35,4,12);$g.ResetTransform()}
LetterFarm 'The King of Green Energy' 46 454 410 32 $b
FrameFarm 515 188 278 322
LetterFarm 'How Solar Works' 529 204 247 28 $c
$i=0
foreach($line in 'Solar cells collect sunlight','and convert it into a flow','of electric current.','','An inverter converts this','power for use by lights,','motors and equipment.','','Look inside to see the','solar energy display.'){
 if($line){LetterFarm $line 536 (255+23*$i) (8*$line.Length) 13 $c}
 $i++
}
FrameFarm 805 166 215 165
LetterFarm 'Party Central' 818 190 189 40 $c
LetterFarm 'Cherry Crest' 827 254 171 24 $c
LetterFarm 'Adventure Farm' 825 291 175 19 $c
$bmp.Save((Join-Path $PSScriptRoot 'textures/SolarArt.png'),[Drawing.Imaging.ImageFormat]::Png)
$sb=[Text.StringBuilder]::new()
$n=0;$last=-1
for($j=0;$j -lt 512;$j++){for($i=0;$i -lt 1024;$i++){
 $v=$bmp.GetPixel($i,$j)
 $k=if($v.G -gt 150 -and $v.B -lt 120){3}elseif($v.G -gt 148){1}elseif($v.R -lt 74){4}elseif($v.R -lt 130){2}else{0}
 if($k -ne $last -or $n -ge 4095){if($n){[void]$sb.Append(($last*4096+$n).ToString('x4'))};$last=$k;$n=0};$n++
}}
[void]$sb.Append(($last*4096+$n).ToString('x4'))
[IO.File]::WriteAllText((Join-Path $PWD 'Solar.rle'),$sb.ToString())
$sb.Length
