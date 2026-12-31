Add-Type -AssemblyName System.Drawing
$b=[Drawing.Bitmap]::new(1024,1024)
$g=[Drawing.Graphics]::FromImage($b)
$g.TextRenderingHint='SingleBitPerPixelGridFit'
$inks=@('9D2826','F7EAD2','442E25','E3A732','73933B','416239','B88352','773F2D','D44822','D6BF84','4C5559','242927','819897','784934','E7D9BC','A7693D')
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
rectB 5 5 630 138 0
typeB "Corny's Ball-cade" 88 31 444 91 2
typeB "Corny's Ball-cade" 85 27 444 91 1
dotB 27 22 38 85 3
polyB 4 @(11,49,42,92,78,47,50,129)
dotB 34 41 6 10 2;dotB 50 41 6 10 2
lineB 34 60 44 66 2 3;lineB 44 66 55 59 2 3
dotB 565 28 60 60 6;lineB 575 36 611 80 2;lineB 575 78 616 41 2
dotB 540 59 56 56 1;polyB 11 @(553,84,563,73,579,79,577,94,562,97)
dotB 573 83 48 29 7;lineB 584 96 610 96 1
$i=0;foreach($s in @('Farmer Fling!', 'Barnyard Baseball','Bushel Basketball','Fields of Motion!','Soccer Kick!')){
$y=52*$i;rectB 644 ($y+2) 378 46 0;typeB $s 683 ($y+8) 300 32 1;$i++}
typeB 'CHERRY CREST' 26 178 248 30 0
typeB 'ADVENTURE FARM' 65 215 170 13 5
typeB 'Can you hit the broadside of our barn?' 12 251 276 14 2
lineB 12 275 288 275 7
rectB 57 353 186 100 9
polyB 7 @(38,363,76,308,150,288,224,308,262,363)
polyB 6 @(59,354,83,318,150,298,217,318,241,354)
rectB 131 280 38 41 6;polyB 7 @(122,286,150,270,178,286)
for($j=62;$j -lt 242;$j+=14){lineB $j 359 $j 452 6}
rectB 104 367 92 85 1;rectB 110 373 80 79 0;lineB 110 373 190 451 1 5;lineB 110 451 190 373 1 5
rectB 302 161 208 298 4
dotB 304 222 204 212 9
polyB 7 @(302,380,406,286,510,380,510,460,302,460)
lineB 302 383 406 285 1 6; lineB 406 285 510 383 1 6
foreach($j in @(346,406,466)){$y=if($j -eq 406){231}else{282};polyB 1 @($j,($y-25),($j+25),$y,$j,($y+25),($j-25),$y);dotB ($j-16) ($y-16) 32 32 5}
typeB 'HOME RUN' 347 176 118 18 1
rectB 0 466 510 126 5
for($j=0;$j -lt 512;$j+=17){rectB $j 466 2 126 1}
for($j=0;$j -lt 3;$j++){$x=85+170*$j;rectB ($x-53) 472 106 22 1;typeB @('Rookie','College','MVP')[$j] ($x-40) 476 80 14 0;foreach($a in @(-49,0,49)){rectB ($x+$a-20) 511 40 43 1;rectB ($x+$a-16) 515 32 35 11}}
rectB 0 604 512 32 11
for($i=0;$i -lt 510;$i+=32){lineB $i 604 ($i+24) 635 3 13}
rectB 16 651 141 78 3;rectB 16 651 141 22 0;typeB 'HEADS UP!' 23 655 127 15 1
typeB 'BEWARE OF' 28 680 116 14 11;typeB 'FLYING OBJECTS' 22 702 129 16 11
rectB 514 268 508 192 7
for($i=0;$i -lt 5;$i++){lineB 514 (310+$i*28) 1022 (310+$i*28) 6 1}
foreach($pt in @(@(560,393),@(640,393),@(728,313),@(808,313),@(896,353),@(976,353))){
$x,$y=$pt;dotB ($x-26) ($y-22) 52 44 1;rectB ($x-26) $y 52 22 1;rectB ($x-14) ($y-6) 28 22 0;rectB ($x-12) ($y-4) 24 18 1}
typeB 'FREE THROW' 548 351 110 14 1;typeB '3 POINTS' 892 302 86 14 1
rectB 514 464 508 264 12
rectB 514 580 508 148 4
rectB 548 495 440 153 5
for($i=552;$i -lt 987;$i+=15){lineB $i 495 $i 648 12 1}
for($i=495;$i -lt 650;$i+=15){lineB 548 $i 988 $i 12 1}
lineB 548 650 548 495 1 5;lineB 988 650 988 495 1 5;lineB 548 495 988 495 1 5
lineB 765 582 840 547 0 32;lineB 825 548 879 513 1 9;lineB 813 544 856 502 1 9
dotB 839 519 26 26 6;lineB 769 579 708 628 11 17;lineB 770 585 680 598 11 16
foreach($pt in @(@(583,610),@(657,537),@(761,627),@(939,561))){$x,$y=$pt;dotB ($x-31) ($y-31) 62 62 1;dotB ($x-27) ($y-27) 54 54 5}
typeB 'Gooooooal!!' 623 664 300 47 1
typeB 'Get it in the net!' 650 469 220 20 11
$b.Save((Join-Path $PSScriptRoot 'textures/BallArt.png'))
