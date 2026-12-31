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
$g.Clear($br[1].Color)
$words=@('ICE CREAM',"FARMER’S MARKET",'SCHOOL HOUSE','POST OFFICE','COUNTRY CRITTERS','BAIT & TACKLE','CAMP SPROUT','CHERRY CREST','SERVICE STATION','FIRE CO.  1','POLICE','DINER','THEATER','SPROUTSVILLE','REGULAR GAS','VETERINARY HOSPITAL')
$bg=@(1,9,0,1,1,5,4,0,1,0,2,0,2,1,0,1)
$fg=@(8,4,1,11,2,1,1,1,15,1,1,1,3,15,1,2)
for($i=0;$i -lt 16;$i++){
$x=($i%2)*384;$y=[math]::Floor($i/2)*64
rectB $x $y 384 64 $bg[$i]
typeB $words[$i] ($x+17) ($y+10) 350 44 $fg[$i]
}
$b.Save((Join-Path $PSScriptRoot 'textures/VillageArt.png'))
