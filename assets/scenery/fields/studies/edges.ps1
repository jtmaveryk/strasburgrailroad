Add-Type -AssemblyName System.Drawing
$bmp=[Drawing.Bitmap]::new(1044,578)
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


Write-PlateText 'Before' 26 14 26 '#203D2B' 'Segoe UI' Bold
Write-PlateText 'Closed edge' 526 14 26 '#203D2B' 'Segoe UI' Bold
for($i=0;$i -lt 2;$i++){
 $x=28+500*$i
 $n=@('Gap09.png','Closed09.png')[$i]
 $im=[Drawing.Image]::FromFile((Join-Path $PSScriptRoot $n))
 $g.DrawImage($im,[Drawing.Rectangle]::new($x,64,486,486),234,0,540,540,[Drawing.GraphicsUnit]::Pixel)
 $im.Dispose()
}
$bmp.Save((Join-Path $PSScriptRoot 'EdgeComparison.png'),[Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()
