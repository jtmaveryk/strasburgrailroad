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
$g.Clear($c.Color)
$g.FillRectangle($r,4,4,504,120)
DrawFarmText 'Post Pounder' 92 21 404 85
$g.FillEllipse($y,32,16,32,74)
$g.FillPolygon($l,[Drawing.Point[]]@([Drawing.Point]::new(10,43),[Drawing.Point]::new(50,84),[Drawing.Point]::new(79,38),[Drawing.Point]::new(53,104)))
$g.FillEllipse($d,40,31,6,9);$g.FillEllipse($d,53,31,6,9)
$g.DrawArc([Drawing.Pen]::new($d,2),41,39,16,14,0,180)
$g.FillRectangle($y,0,130,42,380)
for($i=0;$i -lt 17;$i++){
 $yy=132+20*$i
 $g.FillRectangle($d,0,$yy,42,1)
 $g.DrawString(([string](17-$i)+'00'),[Drawing.Font]::new('Arial',8,[Drawing.FontStyle]::Bold),$d,4,($yy+2))
}
$g.FillRectangle($r,48,133,104,136)
DrawFarmText 'Welcome To' 55 143 91 12
DrawFarmText 'the' 86 161 27 10
DrawFarmText 'Post Pounder' 53 178 94 12
$g.FillRectangle($c,54,201,91,2)
DrawFarmText 'One at a time' 61 212 77 9
DrawFarmText 'Stand clear' 66 233 65 9
$bmp.Save((Join-Path $PSScriptRoot 'textures/PoundArt.png'))
