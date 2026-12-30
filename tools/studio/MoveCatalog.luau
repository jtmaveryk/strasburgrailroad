-- One-time migration for a copy of the pre-fleet place. Validate all inputs before moving anything.
assert(game.PlaceId == 5690559708 and not game:GetService("RunService"):IsRunning())
local catalog = {
	{"stock-001","N&W 475 (Excursion Livery W/ Whitewalls)",true},
	{"stock-002","AT&SF 576",true},
	{"stock-003","Black Livery 89",true},
	{"stock-004","BoxCar Freight Set",true},
	{"stock-005","Cagney #3",false},
	{"stock-006","Coach No.59 \"Grasshopper Level\"",false},
	{"stock-007","Coach No.62 \"Gobblers Knob\"",false},
	{"stock-008","Coach No.65 \"Walnut Hollow\"",false},
	{"stock-009","Coach No.70 \"Cherry Crest\"",false},
	{"stock-010","Coach No.72 \"Mill Creek\"",false},
	{"stock-011","Coach No.72 \"Mill Creek\"",false},
	{"stock-012","Coach No.96 \"William McFarlan\"",false},
	{"stock-013","Coach No.96 \"William McFarlan\"",false},
	{"stock-014","Coaches",false},
	{"stock-015","Combine No.60 \"Donald E.L. Hallock\"",false},
	{"stock-016","Combine No.60 \"Donald E.L. Hallock\"",false},
	{"stock-017","Dummy Thomas",true},
	{"stock-018","Empty FlatCar Freight Set Paradise",true},
	{"stock-019","FlatCar Freight Set",true},
	{"stock-020","FlatCar Freight Set Paradise",true},
	{"stock-021","GMR V1 ",true},
	{"stock-022","GMR V2",true},
	{"stock-023","GMR V3 ",true},
	{"stock-024","GMR V4",true},
	{"stock-025","GMR V5",true},
	{"stock-026","Half Hourly Coaches",true},
	{"stock-027","Hello Dolly",true},
	{"stock-028","Hopper Freight",true},
	{"stock-029","Hourly Coaches",true},
	{"stock-030","IV 475 (1999)",true},
	{"stock-031","Lady",true},
	{"stock-032","Mixed Freight Set",true},
	{"stock-033","Mixed Freight Set Paradise",true},
	{"stock-034","N&W \"382\" (2010)",true},
	{"stock-035","N&W \"382\" (2019)",true},
	{"stock-036","N&W 475 (2017-2018)",true},
	{"stock-037","N&W 475 (2019)",true},
	{"stock-038","N&W 475 (2020-2021)",true},
	{"stock-039","N&W 475 Christmas Lights",true},
	{"stock-040","N&W 475 Snow",true},
	{"stock-041","N&W Class J #611",true},
	{"stock-042","N&W Class J #611 Snow",true},
	{"stock-043","N&W M Class #475 repaired",true},
	{"stock-044","Open Car  #73 \"Pleasant  View\"",false},
	{"stock-045","Open Car #99 \"Valley View\"",false},
	{"stock-046","Open Car #99 \"Valley View\"",false},
	{"stock-047","PRR 1223",true},
	{"stock-048","PRR 1223 Penn Special",true},
	{"stock-049","PRR 3730 K4",true},
	{"stock-050","PRR 7002 1902",true},
	{"stock-051","PRR 7002 1939",true},
	{"stock-052","PRR 8063",true},
	{"stock-053","PRR 9331",true},
	{"stock-054","PRR 94",true},
	{"stock-055","PRR Business Coach",false},
	{"stock-056","Pennsylvania Coach Set",true},
	{"stock-057","Percy",true},
	{"stock-058","Powhatan Arrow",true},
	{"stock-059","RDG 1887",true},
	{"stock-060","SRC  90 13-23",true},
	{"stock-061","SRC \"Cinder Catcher\" Lounge Car w/ regen ANTILAG",true},
	{"stock-062","SRC 31 (2000)",true},
	{"stock-063","SRC 31 (60's)",true},
	{"stock-064","SRC 31 (80's)",true},
	{"stock-065","SRC 33",true},
	{"stock-066","SRC 4",true},
	{"stock-067","SRC 475 (1993-1995)",true},
	{"stock-068","SRC 475 (1996-1998/2000-2004)",true},
	{"stock-069","SRC 475 (2005-2012)",true},
	{"stock-070","SRC 475 (2013>2015-2016)",true},
	{"stock-071","SRC 475 (2014 1)",true},
	{"stock-072","SRC 475 (2014 2)",true},
	{"stock-073","SRC 7312",true},
	{"stock-074","SRC 7312 Christmas Lights",true},
	{"stock-075","SRC 7312 Snow",true},
	{"stock-076","SRC 8618",true},
	{"stock-077","SRC 89",true},
	{"stock-078","SRC 89 Christmas Lights",true},
	{"stock-079","SRC 89 Snow",true},
	{"stock-080","SRC 90 1980s",true},
	{"stock-081","SRC 90 Christmas Lights",true},
	{"stock-082","SRC 90 Egg",true},
	{"stock-083","SRC 90 Present Day",true},
	{"stock-084","SRC 90 Snow",true},
	{"stock-085","SRC 911",true},
	{"stock-086","SRC Egg 89",true},
	{"stock-087","SRC GW 90",true},
	{"stock-088","SRC GW 90 2013",true},
	{"stock-089","SRC Vintage Set \"Rutland 9194\" Boxcar",false},
	{"stock-090","Santa Fe Coaches",true},
	{"stock-091","SilverStar",true},
	{"stock-092","Slopeback 90",true},
	{"stock-093","Strasburg Mavis",true},
	{"stock-094","Strasburg Thomas",true},
	{"stock-095","Strasburg Thomas",false},
	{"stock-096","The bite of 475",true},
	{"stock-097","USATC  89",true},
	{"stock-098","Vintage Freight",true},
	{"stock-099","Yellow V1 89",true},
	{"stock-100","Yellow V2 89",true},
	{"stock-101","Yellow V3 89",true},
}
local source = game.ReplicatedStorage
local server = game.ServerStorage
assert(not server:FindFirstChild("RailroadStock") and not server:FindFirstChild("FleetWork"))
local refs, selected = {}, {}
for _,o in workspace.Spawners:GetDescendants() do
	if o:IsA("ObjectValue") and o.Name=="Model" and o.Value then
		assert(o.Value:IsA("Model") and o.Value.Parent == source)
		table.insert(refs,o)
		selected[o.Value]=true
	end
end
assert(#refs==86)
local chosen, pairsById = {}, {}
for _,row in catalog do
	local key,name,active=table.unpack(row)
	local model
	for _,m in source:GetChildren() do
		if not chosen[m] and m:IsA("Model") and m.Name==name and (selected[m]==true)==active then
			model=m
			break
		end
	end
	assert(model and not model:GetAttribute("StockId"), key.." / "..name)
	pairsById[key]=model
	chosen[model]=key
end
for _,ref in refs do assert(chosen[ref.Value]) end
local lib=Instance.new("Folder")
lib.Name="RailroadStock"
lib.Parent=server
for key,m in pairsById do
	m:SetAttribute("StockId",key)
	m.Parent=lib
end
for _,ref in refs do ref:SetAttribute("StockId",chosen[ref.Value]) end
local work=Instance.new("Folder")
work.Name="FleetWork"
work.Parent=server
for _,key in {"Baseline","Stage"} do
	local f=Instance.new("Folder")
	f.Name=key
	f.Parent=work
end
return #lib:GetChildren()
