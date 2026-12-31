Add-Type -AssemblyName System.Drawing
$b=[Drawing.Bitmap]::new(1024,1024)
$g=[Drawing.Graphics]::FromImage($b)
$g.TextRenderingHint='SingleBitPerPixelGridFit'
$inks=@('9C2931','E5E2D5','21304A','D6A443','367158','2C555F','865438','A5553B','CB7783','D9C398','535957','25282C','659FA4','344A54','989C99','234984')
$br=@($inks|ForEach-Object{[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml("#$_"))})
function rectB($x,$y,$w,$h,$k){$g.FillRectangle($br[$k],$x,$y,$w,$h)}
function dotB($x,$y,$w,$h,$k){$g.FillEllipse($br[$k],$x,$y,$w,$h)}
function lineB($x,$y,$a,$c,$k,$w=2){$g.DrawLine([Drawing.Pen]::new($br[$k],$w),$x,$y,$a,$c)}
function polyB($k,$xy){$p=@();for($i=0;$i -lt $xy.Length;$i+=2){$p+=[Drawing.Point]::new($xy[$i],$xy[$i+1])};$g.FillPolygon($br[$k],[Drawing.Point[]]$p)}
function typeB($s,$x,$y,$w,$h,$k){
$p=[Drawing.Drawing2D.GraphicsPath]::new()
$p.AddString($s,[Drawing.FontFamily]::new('Rockwell'),1,100,[Drawing.PointF]::new(0,0),[Drawing.StringFormat]::GenericDefault)
$r=$p.GetBounds();$p.Transform([Drawing.Drawing2D.Matrix]::new($w/$r.Width,0,0,$h/$r.Height,$x-$r.X*$w/$r.Width,$y-$r.Y*$h/$r.Height));$g.FillPath($br[$k],$p);$p.Dispose()}
$g.Clear($br[11].Color)
typeB 'PIZZA & POP' 4 4 754 109 1
typeB 'Slushies' 6 131 480 114 1
typeB 'PIZZA & POP' 5 265 495 75 1
typeB 'ORDER HERE' 5 357 238 41 1
typeB 'PICK UP' 265 357 184 41 1
typeB 'SLUSHIES' 5 415 196 38 1
typeB 'PIZZA' 240 415 150 38 1
typeB 'DO NOT' 520 260 177 42 1
typeB 'ENTER' 520 321 177 42 1
typeB 'CHEESE   •   PEPPERONI' 5 466 364 27 1
$sb=[Text.StringBuilder]::new()
for($y=0;$y -lt 500;$y++){
$z=0
for($x=0;$x -lt 768;$x++){
if($b.GetPixel($x,$y).R -gt 100){$z+=1 -shl ($x%6)}
if(($x%6) -eq 5){[void]$sb.Append([char](48+$z));$z=0}
}}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'geometry/Pizza.mask'),$sb.ToString())
