Add-Type -AssemblyName System.Drawing
$bmp=[Drawing.Bitmap]::new(1680,1350)
$g=[Drawing.Graphics]::FromImage($bmp)
$g.Clear([Drawing.ColorTranslator]::FromHtml('#F5F3EB'))
$g.InterpolationMode='HighQualityBicubic'
$g.TextRenderingHint='AntiAliasGridFit'
function Write-PlateText($s,$x,$y,$fontsize,$color='#233C31',$font='Segoe UI',$style='Regular'){
 $f=[Drawing.Font]::new($font,$fontsize,[Drawing.FontStyle]$style,[Drawing.GraphicsUnit]::Pixel)
 $br=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($color))
 $g.DrawString($s,$f,$br,$x,$y)
 $f.Dispose()
 $br.Dispose()
}
function Add-CropRender($name,$x,$y,$w,$h,$top,$height){
 $im=[Drawing.Image]::FromFile((Join-Path $PSScriptRoot ($name+'.png')))
 $g.DrawImage($im,[Drawing.Rectangle]::new($x,$y,$w,$h),0,$top,1056,$height,[Drawing.GraphicsUnit]::Pixel)
 $im.Dispose()
}
Write-PlateText 'WEST CROSSING     /     STRASBURG RAILROAD' 48 29 19 '#657466' 'Segoe UI' Bold
Write-PlateText 'Corn & wheat' 43 54 62 '#1D382D' Georgia
Write-PlateText 'BLENDER   /   FIELD STUDIES' 1301 48 21 '#4F6859' 'Segoe UI' Bold
Write-PlateText 'Existing pair    13,522 triangles' 1300 78 22 '#38463D'
$names='Early summer','Planted rows','Late harvest'
$values='8,149','12,963','13,117'
$labels='Fewer layers along the edges','Green corn and ripe wheat','Dry stalks and pale straw'
for($i=0;$i -lt 3;$i++){
 $x=52+532*$i
 $key='ABC'[$i].ToString()
 $b=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml(('#637645','#214F3B','#916033')[$i]))
 $g.FillRectangle($b,$x,158,512,5)
 $b.Dispose()
 Write-PlateText ($key+'   '+$names[$i]) ($x-2) 176 30 '#1F372E' 'Segoe UI' Bold
 Write-PlateText ($labels[$i]) ($x-2) 222 22 '#425647'
 Write-PlateText ($values[$i]+' triangles total') ($x-2) 256 22 '#334637' 'Segoe UI' Bold
 Add-CropRender ($key+'0') $x 313 512 202 61 417
 Add-CropRender ($key+'1') $x 525 512 262 0 540
 Add-CropRender ($key+'2') $x 797 512 252 10 520
 Add-CropRender ($key+'3') $x 1059 512 208 64 429
}
Write-PlateText 'Lane view, aerial view, corn and wheat detail     /     Same cameras and lighting across all three studies' 48 1290 21 '#536656'
$bmp.Save((Join-Path $PSScriptRoot 'Comparison.png'),[Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()
