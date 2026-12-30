-- Original knuckle coupler. The mating face sits at Z=0, the vehicle is toward +Z.
local assets=game:GetService("AssetService")
local function build(which)
	local em=assert(assets:CreateEditableMesh())
	local colors={}
	local function color(n)
		if not colors[n] then colors[n]=em:AddColor(Color3.fromHex(n),1) end
		return colors[n]
	end
	local iron,wear,edge,dark,cap="59483F","917D6C","725F51","342E2B","776C5F"
	local function tri(a,b,c,cid)
		local i=em:AddTriangle(a,b,c)
		local k=color(cid)
		em:SetFaceColors(i,{k,k,k})
		local n=em:AddNormal((em:GetPosition(b)-em:GetPosition(a)):Cross(em:GetPosition(c)-em:GetPosition(a)).Unit)
		em:SetFaceNormals(i,{n,n,n})
	end
	local function cross(a,b,c)
		return (b[1]-a[1])*(c[2]-a[2])-(c[1]-a[1])*(b[2]-a[2])
	end
	local function cast(points,bottom,top,base,bevel,trim)
		local n=#points
		local area=0
		for i,a in points do local b=points[i%n+1] area+=a[1]*b[2]-a[2]*b[1] end
		if area<0 then for i=1,math.floor(n/2) do points[i],points[n+1-i]=points[n+1-i],points[i] end end
		local function ring(y,inset)
			local vs={}
			for i,p in points do
				local prev,nextP=points[(i-2)%n+1],points[i%n+1]
				local a=Vector2.new(p[1]-prev[1],p[2]-prev[2]).Unit
				local b=Vector2.new(nextP[1]-p[1],nextP[2]-p[2]).Unit
				local f=inset/math.max(.3,1+a:Dot(b))
				vs[i]=em:AddVertex(Vector3.new(p[1]-(a.Y+b.Y)*f,y,p[2]+(a.X+b.X)*f))
			end
			return vs
		end
		local function side(lo,hi,tint)
			for i=1,n do
				local k=i%n+1
				tri(lo[i],hi[i],hi[k],tint)
				tri(lo[i],hi[k],lo[k],tint)
			end
		end
		local lower,upper=ring(bottom,bevel),ring(top,bevel)
		if bevel>0 then
			local a,b=ring(bottom+bevel,0),ring(top-bevel,0)
			side(lower,a,dark) side(a,b,base) side(b,upper,trim or edge)
		else side(lower,upper,base) end
		local idx={} for i=1,n do idx[i]=i end
		while #idx>=3 do
			local found=false
			for i,b in idx do
				local a,c=idx[(i-2)%#idx+1],idx[i%#idx+1]
				local pa,pb,pc=points[a],points[b],points[c]
				if cross(pa,pb,pc)<=.000001 then continue end
				local ok=true
				for _,d in idx do
					if d==a or d==b or d==c then continue end
					local q=points[d]
					if cross(pa,pb,q)>=0 and cross(pb,pc,q)>=0 and cross(pc,pa,q)>=0 then ok=false break end
				end
				if ok then
					tri(lower[a],lower[b],lower[c],base)
					tri(upper[a],upper[c],upper[b],base)
					table.remove(idx,i) found=true break
				end
			end
			assert(found,"Invalid coupling profile")
		end
	end
	local function pin(x,z,r,y0,y1,tint,n)
		local shape={}
		for i=1,n do local a=i*2*math.pi/n table.insert(shape,{x+r*math.sin(a),z+r*math.cos(a)}) end
		cast(shape,y0,y1,tint,.012,wear)
	end
	if which=="Head" then
		-- Drawbar, flared throat and fixed guard arm.
		cast({{-.45,4.88},{.45,4.88},{.45,2.32},{.69,1.50},{.69,1.08},{-.67,1.08},{-.45,2.44}},-.435,.435,iron,.06)
		-- One continuous guard wall. Keep the original outer width and hinge datum.
		cast({{-.43,2.03},{-.65,1.65},{-.91,1.28},{-1.04,.65},{-1.10,-.05},{-1.02,-.19},{-.91,-.06},{-.84,.56},{-.68,.72},{-.37,.79},{.31,.85},{.40,1.05},{.78,1.13},{.82,1.30},{.60,1.68},{.39,2.03}},-.60,.60,iron,.055)
		local function ear(y1,y2)
			cast({{.05,1.59},{.02,.91},{.21,.65},{.43,.51},{.65,.49},{.83,.55},{.92,.72},{.90,.94},{.76,1.32},{.52,1.59}},y1,y2,iron,.042,edge)
		end
		ear(.445,.68) ear(-.68,-.445)
		pin(.61,.76,.128,-.72,.71,dark,12)
		pin(.61,.76,.185,.665,.763,cap,12)
		pin(.61,.76,.086,.758,.786,dark,8)
		cast({{-.36,1.22},{-.09,.96},{.01,1.05},{.02,1.78},{-.22,1.88},{-.35,1.62}},.57,.655,dark,.03)
		cast({{-.27,1.16},{-.12,1.08},{-.08,1.62},{-.21,1.71}},.64,.687,cap,.017)
	else
		-- Knuckle and hook rotate as a single casting around the vertical pin.
		cast({{.39,.76},{.41,.29},{.47,.10},{.77,.10},{.81,.31},{.88,.71},{.82,.91},{.67,1.00},{.51,.98},{.39,.89}},-.425,.425,edge,.05,wear)
		cast({{.41,.38},{.43,-.17},{.18,-.17},{.02,-.095},{-.16,-.11},{-.29,-.22},{-.31,-.41},{-.22,-.55},{.15,-.61},{.54,-.56},{.74,-.39},{.82,-.14},{.84,.29},{.78,.40}},-.638,.638,iron,.055,wear)
		pin(-.055,-.337,.112,.633,.65,dark,10)
		pin(-.055,-.337,.065,.648,.665,cap,8)
	end
	local center=em:GetCenter()
	for _,v in em:GetVertices() do em:SetPosition(v,em:GetPosition(v)-center) end
	return em,center
end
return build
