-- Refinish only the sheet black, lettering background and firebox on the 765
-- atlas. Keep the existing maker's artwork, raised rivets and all spare islands.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local A=game:GetService("AssetService")
local original=game.ServerStorage.RailroadStock["765"].NKP_Boiler.SurfaceAppearance
assert(original.ColorMap=="rbxassetid://96084121293939")
assert(original.RoughnessMap=="rbxassetid://120297274777799")
-- The source is 2K. Studio may return the uploaded color as 1K. Keep the
-- original roughness, normal and metalness maps at their matching resolution.
local enamel=assert(A:CreateEditableImageAsync(original.ColorMapContent))
assert(enamel.Size==Vector2.new(2048,2048))
local extent=Vector2.new(2048,634)
local C=enamel:ReadPixelsBuffer(Vector2.zero,extent)
local rng=Random.new(8673)
local read=buffer.readu8
local clamp,abs,max,min,noise,exp=math.clamp,math.abs,math.max,math.min,math.noise,math.exp
local function write(b,i,v) buffer.writeu8(b,i,clamp(math.round(v),0,255)) end
local function rub(t) return exp(-t*t) end
for y=0,extent.Y-1 do
 for x=0,2047 do
  local target=if y<=430 and (x<1412 or x>1464) then (if x<1412 then 1 else 2)
   elseif y>=450 and y<=628 and x>=992 and x<=1531 then 3 else 0
  if target==0 then continue end
  local i=(y*2048+x)*4
  local r,g,b=read(C,i),read(C,i+1),read(C,i+2)
  if min(r,g,b)<4 or max(r,g,b)>81 or max(r,g,b)-min(r,g,b)>14 then continue end
  local grit=rng:NextNumber(-1,1)
  local fine=noise(x*.473,y*.427,1.38)
  local macro=noise(x*.022,y*.013,3.943)
  local film=noise(x*.09,y*.026,6.17)+.23*noise(x*.014,y*.042,1.1)
  local rain=noise(x*.47+.26*macro,y*.012,10.82)+.37*noise(x*.124,y*.016,11.49)
  local streak=clamp((rain+.15*fine+.07*grit-.25)*2.6,0,1)
  local base=(r+g+b)/3
  local warm,v
  if target==3 then
   -- Chalk in the staybolt field and localized heat scale at the mud ring.
   local ring=rub((y-604+10*macro)/17)
   local bloom=noise(x*.057,y*.071,4.93)
   local scale=max(0,bloom+.42*film+.14*grit-.2)
   local ash=2.2*rain+7.8*streak+4.5*fine+4.34*grit+13*macro+19*bloom-10*ring+9*scale
   v=clamp(29+base+ash,33,108)
   warm=3.65+3.9*film+6*scale+1.85*ring
  else
   local body=if target==1 then 1 else 1.22
   local scuff=max(0,.59*film+.51*rain+.17*grit+.2*fine-.28)
   local fade=body*(4.8*macro+3.4*film+5.7*streak+1.8*fine+1.9*grit+10*scuff)
   v=clamp(base+(if target==1 then 3 else 8)+fade,12,76)
   warm=clamp(.68*film+.9*streak+scuff,-1,1.9)
  end
  local edge=if target==3 then 1 else clamp((81-max(r,g,b))/22,0,1)
  local function blend(index,tint)
   local j=i+index
   write(C,j,read(C,j)*(1-edge)+tint*edge)
  end
  blend(0,v+warm)
  blend(1,v+(if target==3 then -.26*warm else 1))
  blend(2,v+(if target==3 then -1.27*warm else 2.27-warm))
 end
 if y%20==0 then task.wait() end
end
enamel:WritePixelsBuffer(Vector2.zero,extent,C)
return {Enamel=enamel}
