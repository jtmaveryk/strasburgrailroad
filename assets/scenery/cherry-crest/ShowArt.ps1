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
DrawFarmText 'SINGING CHICKEN' 180 37 802 92
DrawFarmText 'SHOW' 417 147 350 79
$g.TranslateTransform(94,121)
$g.RotateTransform(-22)
$g.FillEllipse($y,-35,-78,70,139)
foreach($i in -1,0,1){foreach($j in -2,-1,0,1,2){$g.FillEllipse($c,($i*18-5),($j*19-19),10,12)}}
$g.RotateTransform(40)
$g.FillEllipse($l,-32,4,31,86)
$g.RotateTransform(-89)
$g.FillEllipse($l,-48,13,31,94)
$g.ResetTransform()
$g.FillRectangle($c,804,260,216,248)
$g.FillRectangle($r,809,265,206,238)
DrawFarmText 'Shade Tent' 824 281 173 41
DrawFarmText 'Restrooms' 821 443 179 39
$g.FillRectangle($c,903,358,17,68)
$g.FillPolygon($c,[Drawing.Point[]]@([Drawing.Point]::new(912,331),[Drawing.Point]::new(865,373),[Drawing.Point]::new(959,373)))
$g.FillRectangle((PaintBrushHex '354239'),0,256,796,256)
DrawFarmText 'RECYCLE' 23 275 205 37
DrawFarmText 'TRAYS' 325 275 124 37
DrawFarmText 'TRASH' 595 275 152 37
$bmp.Save((Join-Path $PSScriptRoot 'textures/ShowLabels.png'),[Drawing.Imaging.ImageFormat]::Png)
$sb=[Text.StringBuilder]::new()
$last=-1;$n=0
for($j=0;$j -lt 512;$j++){for($i=0;$i -lt 1024;$i++){
 $v=$bmp.GetPixel($i,$j)
 $k=if($j -ge 256 -and $i -lt 796 -and $v.G -lt 140){6}elseif($v.G -gt 110 -and $v.R -lt 170){4}elseif($v.G -gt 148 -and $v.B -lt 100){3}elseif($v.G -gt 145){1}elseif($v.R -lt 127){2}elseif($v.G -gt 80){5}else{0}
 if($k -ne $last -or $n -ge 4095){if($n){[void]$sb.Append(($last*4096+$n).ToString('x4'))};$last=$k;$n=0};$n++
}}
[void]$sb.Append(($last*4096+$n).ToString('x4'))
[IO.File]::WriteAllText((Join-Path $PWD 'Show.rle'),$sb.ToString())
$sb.Length
