Add-Type -AssemblyName System.Drawing
$bmp=[Drawing.Bitmap]::new(512,512)
$g=[Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode='AntiAlias'
function PaintBrushHex($hex){[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$hex"))}
$r=PaintBrushHex 'A22A20'
$c=PaintBrushHex 'FFF1C7'
$d=PaintBrushHex '581412'
$y=PaintBrushHex 'F6BC36'
$l=PaintBrushHex '7FA038'
$g.Clear($d.Color)
function DrawFarmText($str,$x,$top,$w,$h){
 $p=[Drawing.Drawing2D.GraphicsPath]::new()
 $p.AddString($str,[Drawing.FontFamily]::new('Rockwell'),1,100,[Drawing.PointF]::new(0,0),[Drawing.StringFormat]::GenericDefault)
 $b=$p.GetBounds()
 $p.Transform([Drawing.Drawing2D.Matrix]::new($w/$b.Width,0,0,$h/$b.Height,$x-$b.X*$w/$b.Width,$top-$b.Y*$h/$b.Height+5))
 $g.FillPath($d,$p)
 $p.Transform([Drawing.Drawing2D.Matrix]::new(1,0,0,1,0,-5))
 $g.FillPath($c,$p)
}
$g.Clear($c.Color)
$g.FillRectangle($r,4,4,504,120)
DrawFarmText 'Big Ball Corral' 86 25 405 79
$g.FillEllipse($y,34,16,30,73)
$g.FillPolygon($l,[Drawing.Point[]]@([Drawing.Point]::new(15,44),[Drawing.Point]::new(50,80),[Drawing.Point]::new(73,41),[Drawing.Point]::new(52,108)))
$g.FillEllipse($d,41,32,5,8);$g.FillEllipse($d,53,32,5,8)
$g.FillRectangle($d,0,128,512,384)
$g.FillRectangle($c,4,132,94,376)
$g.FillRectangle($l,4,231,94,62)
$g.FillRectangle($y,4,293,94,210)
foreach($p in @(@('For the safety',145),@('of all guests',166),@('please follow',187),@('the signs',208))){
 $g.DrawString($p[0],[Drawing.Font]::new('Arial',9,[Drawing.FontStyle]::Bold),$d,8,$p[1])
}
$g.DrawString('Tassel Tops',[Drawing.Font]::new('Arial',9,[Drawing.FontStyle]::Bold),$c,8,250)
$bmp.Save((Join-Path $PSScriptRoot 'textures/CorralArt.png'))
