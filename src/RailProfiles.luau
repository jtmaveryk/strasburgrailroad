-- Boiler psi, wheel diameter (in), rated force (lbf), forward mph,
-- engine + tender and adhesive weight (lb), estimated rail hp. See the
-- fleet review for references, preserved condition, donors and estimates.
local profiles={}
local function family(name,psi,inches,pull,limit,weight,drivers,railHP,ids,options)
	for _,i in ids do
		local spec=table.clone(options or {})
		spec.family,spec.psi,spec.inches,spec.pull=name,psi,inches,pull
		spec.limit,spec.weight,spec.drivers,spec.railHP=limit,weight,drivers,railHP
		spec.crew=not spec.hp and not spec.tank and name~="A4b"
		profiles[string.format("stock-%03d",i)]=spec
	end
end

family("M",200,56,40163,45,373700,169800,1350,{1,30,34,35,36,37,38,39,40,43,67,68,69,70,71,72,96})
family("E-10-a",170,63,26300,55,269860,120600,925,{2,3,21,22,23,24,25,77,78,79,85,86,91,97,99,100,101})
-- 7312's shortened 3,100 Imperial gallon, 7 ton tender. Allow about
-- 48,500 lb empty plus 45,050 lb consumables (gross weight estimated).
family("O-9-a",165,56,31000,20,247000,153384,900,{62,63,64,73,74,75},{reverse=15})
family("J",300,70,80000,110,872600,288000,5100,{41,42})
-- PRR Form 109-J engine and tender weights in working order. Pair the
-- D16sb with 55 P 55a, the K4s with 110 P 75a and the A5s with 55 S 66a.
family("D16sb",175,68,23902,65,281000,98500,1050,{27,47,48})
family("K4s",205,80,44460,90,541500,209300,2850,{49},{findDriversByRadius=4})
-- The original 1902 E2, the E7s renamed for the fair and the E2a as built.
family("Atlantic",185,80,21477,80,286000,110630,1200,{50},{class="E2"})
family("Atlantic",205,80,28670,80,329000,127200,1550,{51},{class="E7s"})
family("Atlantic",205,80,23799,80,318667,110001,1375,{52},{class="E2a"})
family("A5s",185,50,30192,25,252900,131750,780,{54})
family("A4b",200,50,20890,25,190000,104000,520,{59,66})
family("Porter",180,46,25817,20,128000,128000,550,{94},{tank=true})
family("Lady",175,43,16500,30,92000,92000,400,{31},{tank=true})
-- Travelling event stock, zero traction. The City of St. Thomas
-- reports 14.9 tons for the three-axle unit. Percy was reported at
-- 12 tons at his 2014 debut. Interpret both as US short tons.
family("Dummy",nil,48,0,20,29800,0,0,{17},{tank=true,replica=true})
family("Percy",nil,36,0,20,24000,0,0,{57},{tank=true,replica=true})

-- Nameplate hp is distinct from power at the wheel rims. Starting ratings
-- use the railroads' 25% adhesion ratings. PRR Form 109-M p.19 GS-4
-- (9331) and NYC 1954 pp.268-268A DES-18C (9618, later 8618).
-- Tank capacities are US gallons. Idle and full-load gallons per hour
-- are estimates for the pair of D17000s or the single 8-567B. Compressor
-- output is total free air in ft^3/min. Receiver volumes are estimates.
family("GE 44-ton",nil,33,22137,30,88550,88550,260,{53,65},{
	hp=380,tankGal=250,idleGPH=2,ratedGPH=24,continuous=13000,hourly=15500,
	fieldUp=15.4,fieldDown=14,idleRPM=400,run1=550,maxRPM=1000,
	compressorCFM=100,receiverFt3=20,brakeSchedule="14-EL",
})
family("SW8",nil,40,57650,65,230600,230600,655,{76,93},{
	hp=800,tankGal=600,idleGPH=3,ratedGPH=46,continuous=31200,
	transitionUp=9.4,transitionDown=6.1,idleRPM=275,run1=275,maxRPM=800,
	compressorCFM=225,receiverFt3=30,brakeSchedule="6-BL",
})

-- Working supplies. US gallons and pounds in the tender or side tanks.
-- The final two columns are estimated pounds of feed water and coal per
-- hp-hour at sustained output, distinct from the compressed cold start.
local stores={
	M={10000,20000,27,4.6}, ["E-10-a"]={6005,20000,23,4.1},
	["O-9-a"]={3723,14000,27,4.6}, J={20000,70000,19.5,3.5},
	D16sb={5600,26000,23,4.1}, K4s={11300,43600,22,3.9},
	E2={4000,13000,27,4.6}, E2a={7000,20000,27,4.6}, E7s={7000,20000,23,4.1},
	A5s={5700,15150,23,4.1}, A4b={3500,11000,27,4.6},
	-- Rebuilt BEDT 15. Nominal 1.5 metric tonne bunker (rounded to lb).
	Porter={1450,3300,27,4.6}, Lady={1100,3400,27,4.6},
}
-- Working pump fits for the steam fleet. CFM of free air, estimated
-- receiver volume (ft^3), lb of steam per 100 ft^3. Representative single
-- and cross-compound tests from the Westinghouse Air-Brake Handbook.
local single={39,24,60}
local compound={122,30,19.65}
local pumps={
	M=compound,["E-10-a"]=compound,["O-9-a"]=single,J={244,40,19.65},
	D16sb=single,K4s=compound,E2=single,E2a=single,E7s=compound,
	A5s=single,A4b=single,Porter={39,18,60},Lady={39,16,60},
}
for _,spec in profiles do
	if not spec.psi then continue end
	local data=assert(stores[spec.class or spec.family])
	spec.gallons,spec.coal,spec.waterRate,spec.coalRate=table.unpack(data)
	local pump=assert(pumps[spec.class or spec.family])
	spec.compressorCFM,spec.receiverFt3,spec.steamPer100=table.unpack(pump)
end

-- Native No. 90 and its converted liveries retain their existing controller.
family("Decapod",200,56,48960,50,nil,nil,nil,{60,80,81,82,83,84,87,88,92})
profiles["stock-027"].addPilotPort=true
return profiles
