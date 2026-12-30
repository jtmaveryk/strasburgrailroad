-- All tracks use the survey coordinates of the 765 cab. X points to the
-- smokebox. Pose the shovel relative to the hands, then solve the arms.
local Path={scoop=3.23,open=4.86,cast=6.30,impact=6.59,close=7.02,rack=9.60,finish=12.05}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rad=math.rad
local function ease(a,b,t)
    local x=math.clamp((t-a)/(b-a),0,1)
    return x*x*(3-2*x)
end
Path.ease=ease

-- t, hip X,Z, heading, knee drop, forward bend, hand midpoint in cab XYZ,
-- shaft heading and pitch, blade roll. Ease independently at reversals.
local keys={
 {0,-85.30,-4.62,0,0,0},
 {.40,-85.02,-4.00,58,.20,18},
 {.90,-85.65,-2.02,132,.04,8},
 {1.45,-88.42,-1.36,166,0,5},
 {2.05,-91.21,-1.11,185,.08,10},
 {2.43,-91.55,-1.04,188,.22,19,-92.66,14.04,-1.44,180,-73,0},
 {2.72,-91.51,-.69,191,.24,16,-92.18,13.93,-.83,170,-42,4},
 {2.99,-91.02,-.37,191,.56,32,-91.37,13.21,-.21,174,-30,0},
 {3.23,-91.39,-.35,201,.74,39,-92.04,13.03,-.06,178,-23,0},
 {3.43,-91.46,-.30,202,.68,33,-92.20,13.23,.01,180,-17,-3},
 {3.79,-91.08,-.15,206,.31,17,-92.03,13.89,-.03,184,-5,1},
 {4.16,-90.21,.04,229,.14,10,-91.04,14.30,-.40,203,-2,0},
 {4.60,-88.82,.12,287,.09,6,-89.01,14.30,-.96,262,1,0},
 {5.03,-87.54,.12,352,.05,6,-86.78,14.16,-.51,334,-4,1},
 {5.65,-85.05,-.32,379,.08,8,-84.21,14.08,-.15,357,-7,0},
 {5.99,-84.56,-.48,383,.40,18,-84.03,13.84,-.10,361,-12,-2},
 {6.15,-84.43,-.49,384,.46,23,-83.82,13.66,-.06,362,-9,-3},
 {6.30,-84.08,-.46,372,.34,28,-83.10,13.64,-.04,361,1,6},
 {6.43,-84.05,-.45,367,.29,24,-82.99,13.70,0,360,0,27},
 {6.76,-84.48,-.38,388,.14,14,-83.54,14.08,.04,357,-10,9},
 {7.08,-85.10,-.36,363,.16,10,-84.16,14.39,-.50,340,-15,0},
 {7.57,-86.03,.02,286,.08,7,-85.83,14.28,-.93,272,-9,2},
 {8.07,-87.48,-.22,209,.06,6,-88.32,14.03,-.59,187,-12,-3},
 {8.79,-90.44,-.78,189,.12,12,-91.24,13.87,-.97,173,-20,0},
 {9.18,-91.48,-.98,190,.16,12,-92.28,14.29,-1.22,182,-41,0},
 {9.60,-91.55,-1.04,188,.22,19,-92.66,14.04,-1.44,180,-73,0},
 {9.95,-91.09,-1.04,121,.04,6},
 {10.34,-89.58,-1.24,39,.02,5},
 {11.12,-85.76,-1.96,-18,.04,7},
 {11.63,-85.04,-3.90,-22,.12,15},
 {12.05,-85.30,-4.62,0,0,0},
}
local function slope(a,b,c,i)
    if not a or not c or not a[i] or not c[i] then return 0 end
    local u=(b[i]-a[i])/(b[1]-a[1])
    local v=(c[i]-b[i])/(c[1]-b[1])
    if u*v<=0 then return 0 end
    return 2*u*v/(u+v)
end
local function rowAt(t)
    local j=2
    while j<#keys and t>keys[j][1] do j+=1 end
    local a,b=keys[j-1],keys[j]
    local dt=b[1]-a[1]
    local f=math.clamp((t-a[1])/dt,0,1)
    local q={}
    for i=2,math.min(#a,#b) do
        local m=slope(keys[j-2],a,b,i)
        local n=slope(a,b,keys[j+1],i)
        q[i]=a[i]+(b[i]-a[i])*f*f*(3-2*f)+dt*f*(1-f)*((1-f)*m-f*n)
    end
    return q
end
local function shaft(q)
    return C(q[7],q[8],q[9])*A(0,-rad(q[10]),0)*A(0,0,rad(q[11]))*A(rad(q[12]),0,0)
end
Path.rest=shaft(keys[6])
function Path.pose(t,home,height,standing,gate,blocked)
    t=math.clamp(t,0,Path.finish)
    local q=rowAt(t)
    local getUp=if standing then ease(1.52,2.30,t)*(1-ease(9.66,10.48,t)) else ease(.04,.85,t)*(1-ease(11.14,12.04,t))
    local walk=math.max(ease(.26,.65,t)*(1-ease(1.88,2.34,t)),
        ease(3.61,4.13,t)*(1-ease(5.51,5.97,t)),ease(6.68,7.4,t)*(1-ease(8.77,9.39,t)),
        ease(9.69,10.1,t)*(1-ease(11.3,11.87,t)))
    if standing and (t<2.4 or t>9.6) then walk*=getUp end
    local phase=t*8.9
    local back=ease(-88,-92,q[2])
    local shift=gate or CFrame.identity
    local f=V(math.cos(rad(q[4])),0,math.sin(rad(q[4])))
    local tool=if q[7] then shaft(q) else Path.rest
    if blocked then
        -- Hold the load clear of a reclosed casting and take it back.
        local halt=ease(5.26,5.97,t)*(1-ease(6.87,7.37,t))
        tool=tool:Lerp(C(-84.28,14.06,-.06),halt)
    end
    local atGate=ease(-88.4,-92,tool.X)
    -- The shaft passes beside the hip. Set the feet across the line of
    -- the throw so the rear hand stays outboard, even on the backswing.
    local brace=ease(2.46,2.99,t)*(1-ease(9.03,9.58,t))
    local drop=q[5]+brace*math.clamp(height-3,.0,.58)*.68
    local p=V(q[2],11.01+height-drop-.06*walk*math.cos(2*phase)-.11*back,q[3])
    if brace>0 then
        local forward=V(tool.XVector.X,0,tool.XVector.Z).Unit
        local side=forward:Cross(Vector3.yAxis)
        local thrust=ease(6.12,6.31,t)*(1-ease(6.44,6.84,t))
        local feet=tool.Position-forward*(.56+.32*thrust)-side*(1.10-.19*thrust)
        p=p:Lerp(V(feet.X,p.Y,feet.Z),brace)
        f=f:Lerp(forward*.72+side*.694,brace)
    end
    local cf=CFrame.lookAt(p,p+f)
    local body=home:Lerp(CFrame.identity:Lerp(shift,math.max(back,atGate*brace))*cf,getUp)
    tool=CFrame.identity:Lerp(shift,atGate)*tool
    local grasp=ease(2.02,2.43,t)*(1-ease(9.60,9.91,t))
    return body,tool,getUp,grasp,walk,phase,rad(q[6]),drop
end
return Path
