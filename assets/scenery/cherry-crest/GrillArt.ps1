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
function faceText($s,$x,$y,$w,$h,$font,$style){
$p=[Drawing.Drawing2D.GraphicsPath]::new()
$p.AddString($s,[Drawing.FontFamily]::new($font),$style,100,[Drawing.PointF]::new(0,0),[Drawing.StringFormat]::GenericDefault)
$r=$p.GetBounds();$p.Transform([Drawing.Drawing2D.Matrix]::new($w/$r.Width,0,0,$h/$r.Height,$x-$r.X*$w/$r.Width,$y-$r.Y*$h/$r.Height));$g.FillPath($br[1],$p);$p.Dispose()}
$g.Clear($br[11].Color)
faceText 'The' 16 12 130 73 'Segoe Script' 1
faceText 'BARN & GRILL' 127 46 619 105 'Arial' 1
faceText 'The' 38 186 85 47 'Segoe Script' 1
faceText 'BARN &' 75 238 284 95 'Arial' 1
faceText 'Grill' 159 345 194 93 'Segoe Script' 1
faceText 'THE BARN & GRILL' 432 207 300 27 'Arial' 1
lineB 425 247 743 247 1 2
foreach($j in 0..1){
$x=428+165*$j
foreach($i in 0..3){
$y=261+$i*54
$words=@('BURGERS','FRIES','CHICKEN','SIDES','HOT DOGS','SANDWICHES','SALADS','DRINKS')
faceText $words[($j*4+$i)] $x $y 99 13 'Arial' 1
foreach($z in 1..3){rectB $x ($y+15+6*$z) (98+($z*17)%33) 2 1}
dotB ($x+132) ($y+1) 10 10 1
}}
$sb=[Text.StringBuilder]::new()
for($y=0;$y -lt 500;$y++){
$z=0
for($x=0;$x -lt 768;$x++){
if($b.GetPixel($x,$y).R -gt 100){$z+=1 -shl ($x%6)}
if(($x%6) -eq 5){[void]$sb.Append([char](48+$z));$z=0}
}}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'geometry/Grill.mask'),$sb.ToString())
