Add-Type -AssemblyName System.Drawing
$bmp=[Drawing.Bitmap]::new(1024,256)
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
$g.FillRectangle($y,200,124,624,3)
function DrawFarmText($str,$x,$top,$w,$h){
 $p=[Drawing.Drawing2D.GraphicsPath]::new()
 $p.AddString($str,[Drawing.FontFamily]::new('Rockwell'),1,100,[Drawing.PointF]::new(0,0),[Drawing.StringFormat]::GenericDefault)
 $b=$p.GetBounds()
 $p.Transform([Drawing.Drawing2D.Matrix]::new($w/$b.Width,0,0,$h/$b.Height,$x-$b.X*$w/$b.Width,$top-$b.Y*$h/$b.Height+5))
 $g.FillPath($d,$p)
 $p.Transform([Drawing.Drawing2D.Matrix]::new(1,0,0,1,0,-5))
 $g.FillPath($c,$p)
}
DrawFarmText "HANGIN' OUT AT" 226 33 572 70
DrawFarmText "CHERRY CREST ADVENTURE FARM" 39 147 946 71
foreach($x in 143,881){
 $g.TranslateTransform($x,70)
 $g.RotateTransform($(if($x -lt 512){17}else{-17}))
 $g.FillEllipse($y,-21,-45,42,80)
 foreach($i in -1,0,1){foreach($j in -2,-1,0,1,2){$g.FillEllipse($c,($i*11-3),($j*11-14),6,7)}}
 $g.RotateTransform(-44);$g.FillEllipse($l,-25,-13,19,63)
 $g.RotateTransform(88);$g.FillEllipse($l,6,-13,19,63)
 $g.ResetTransform()
}
foreach($x in 25,999){foreach($z in 25,231){$g.FillEllipse($d,($x-6),($z-5),12,12);$g.FillEllipse($c,($x-4),($z-5),8,8)}}
$bmp.Save((Join-Path $PSScriptRoot 'textures/HanginOut.png'),[Drawing.Imaging.ImageFormat]::Png)
$sb=[Text.StringBuilder]::new()
$last=-1;$n=0
for($j=0;$j -lt 256;$j++){for($i=0;$i -lt 1024;$i++){
 $v=$bmp.GetPixel($i,$j)
 $k=if($v.G -gt 110 -and $v.R -lt 170){4}elseif($v.G -gt 148 -and $v.B -lt 100){3}elseif($v.G -gt 145){1}elseif($v.R -lt 127){2}elseif($v.G -gt 80){5}else{0}
 if($k -ne $last -or $n -ge 4095){if($n){[void]$sb.Append(($last*4096+$n).ToString('x4'))};$last=$k;$n=0};$n++
}}
[void]$sb.Append(($last*4096+$n).ToString('x4'))
[IO.File]::WriteAllText((Join-Path $PWD 'sign.rle'),$sb.ToString())
$sb.Length
