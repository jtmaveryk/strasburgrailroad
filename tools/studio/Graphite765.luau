-- Studio Edit. Rail Drive only. Requires the 765 backup-lamp revision and the
-- matching RailDrive90, StockControls and BerkshireMotion sources from this checkout.
local store=game:GetService("ServerStorage")
local e=store.RailroadStock["765"]
local function editMode()
 assert(game.PlaceId==5690559708 and game.CreatorId==445190 and game.CreatorType==Enum.CreatorType.Group)
 assert(not game:GetService("RunService"):IsRunning() and e==store.RailroadStock["765"])
 assert(e:GetAttribute("RailDrive") and e:GetAttribute("StockId")=="stock-765" and e:GetAttribute("NKP765BackupLamp"))
 assert(store.Rail765Button.Model.Value==e)
end
editMode()
local function verify(model)
 assert(model:GetAttribute("NKP765Graphite")==1 and model:GetAttribute("RailDrive"))
 local _,size=model:GetBoundingBox()
 assert((size-model:GetAttribute("StockSpawnSize")).Magnitude<.003,"spawn bounds changed "..tostring(size-model:GetAttribute("StockSpawnSize")))
 local motors,seats,bones,hatches,blocked=0,0,0,0,0
 for _,p in model:GetDescendants() do
  if p:IsA("Motor6D") then
   assert(p.Part0 and p.Part1 and p.Part0:IsDescendantOf(model) and p.Part1:IsDescendantOf(model))
   motors+=1
  end
  if p:IsA("Seat") and p.Name:match("relief seat$") then seats+=1 end
  if p:IsA("Bone") and p.Name:match("^Span") then bones+=1 end
  if p:IsA("BasePart") then
   if p.CanCollide then blocked+=1 end
   if p.Name:match("^NKP_Hatch[123]$") then
    assert(p:IsDescendantOf(model.Tender) and p:FindFirstChildOfClass("ClickDetector") and p:GetAttribute("Hinge"))
    hatches+=1
   end
  end
 end
 assert(motors==54 and seats==2 and bones==18 and hatches==3,"765 control and rig check")
 assert(model.Tender:FindFirstChild("NKP_TankWell") and model.Tender:FindFirstChild("NKP_TankWater"))
 local n=0
 for _,p in e:GetDescendants() do if p:IsA("BasePart") and p.CanCollide then n+=1 end end
 assert(blocked==n,"collision count changed")
 local board=model["Pilot footboard"]
 assert(math.abs(board.Position.X+board.Size.X*.5+615.89)<.012,"board support")
 local wall=model.Firebox
 assert(math.abs(wall.Position.X-wall.Size.X*.5+681.705)<.012,"firebox clearance")
 for _,p in {model.NKP_Jacket,model.NKP_Apron,model.NKP_Flooring,model.NKP_Graphite,model.Tender.NKP_Coal} do
  local a=assert(p:FindFirstChildOfClass("SurfaceAppearance"),p.Name)
  assert(a.ColorMapContent and a.RoughnessMapContent and a.NormalMapContent)
 end
 local body=model.NKP_SheetMetal.SurfaceAppearance
 assert(body.MetalnessMap=="rbxassetid://110261917681598" and model.Tender.NKP_Tender.SurfaceAppearance.ColorMap==body.ColorMap,"sheet finish")
 for _,p in {model.NKP_SheetMetal,model.NKP_Cab,model.Tender.NKP_Tender,model.Tender.NKP_TankDetails} do
  local a=p.SurfaceAppearance
  assert(a.RoughnessMap=="rbxassetid://120297274777799" and a.MetalnessMap==body.MetalnessMap and a.NormalMap=="rbxassetid://128631861892644")
  assert(a.ColorMap~="rbxassetid://96084121293939" and a.ColorMap==body.ColorMap,p.Name)
 end
 assert(model.NKP_Frame.SurfaceAppearance.MetalnessMap~="" and model.NKP_Delivery.SurfaceAppearance.MetalnessMap~="","steel finish")
 return ("765 verified, %d motors, %d linked bones, %d auxiliary seats, %d fillers and %d collision parts"):format(motors,bones,seats,hatches,blocked)
end
if e:GetAttribute("NKP765Graphite") then return verify(e) end
local receipt=game:GetService("HttpService"):JSONDecode([==[{"items":{"CabReturns":{"cf":[-690.2716674804688,16.443248748779297,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":5254,"size":[1.1503971815109253,11.505501747131348,14.749395370483398],"uri":"rbxassetid://88234604222378&version=1","old":"rbxassetid://120800447236154&version=1"},"Hatch":{"cf":[-733.0911865234375,17.561140060424805,-23.393630981445312,1,0,0,0,1,0,0,0,1],"faces":356,"size":[5.154187202453613,0.40514639019966125,2.9444580078125],"uri":"rbxassetid://85491066165552&version=1"},"SafetyChain":{"cf":[-692.3095703125,13.6260986328125,-23.344711303710938,1,0,0,0,1,0,0,0,1],"faces":4704,"size":[3.286886215209961,0.7694236040115356,13.23880672454834],"uri":"rbxassetid://119303637115156&version=1","old":"rbxassetid://127918398762205"},"PeepGlass":{"cf":[-680.1430053710938,16.63199806213379,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":24,"size":[0.022990362718701363,3.481999397277832,13.823999404907227],"uri":"rbxassetid://123232683563586&version=1"},"Boiler":{"cf":[-651.0706176757812,14.710193634033203,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":2045,"size":[57.66033935546875,14.002572059631348,11.849142074584961],"uri":"rbxassetid://132668658286750&version=1","old":"rbxassetid://139125621834015&version=1"},"TankDetails":{"cf":[-723.3392333984375,10.1953125,-23.344947814941406,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":1826,"size":[59.41542053222656,16.894338607788086,14.629599571228027],"uri":"rbxassetid://88272529206367&version=1","old":"rbxassetid://79078415454194&version=1"},"Instruments":{"cf":[-682.1585083007812,18.201038360595703,-23.027463912963867,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":3890,"size":[3.1203253269195557,5.464311122894287,12.585600852966309],"uri":"rbxassetid://71850011680356&version=1","old":"rbxassetid://75332887526434"},"LampBrackets":{"cf":[-619.4488525390625,16.614500045776367,-24.07094955444336,1,0,0,0,1,0,0,0,1],"faces":1484,"size":[2.9845309257507324,5.143001079559326,3.375999927520752],"uri":"rbxassetid://84085042361819&version=1","old":"rbxassetid://134067367231388&version=1"},"CabDetail":{"cf":[-685.5366821289062,15.55660343170166,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6001,"size":[10.117023468017578,9.22715950012207,13.34262752532959],"uri":"rbxassetid://89260569977321&version=1","old":"rbxassetid://86898693825784&version=1"},"TankWell":{"cf":[-738.35498046875,12.186500549316406,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":2460,"size":[18.602996826171875,10.701000213623047,8.70300006866455],"uri":"rbxassetid://120332667271240&version=1"},"AirPumps":{"cf":[-649.3804321289062,12.018077850341797,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6758,"size":[69.35745239257812,17.582082748413086,12.171428680419922],"uri":"rbxassetid://121216713757732&version=1","old":"rbxassetid://134758609614594"},"SmokeboxFittings":{"cf":[-623.3563842773438,13.843999862670898,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":8364,"size":[13.109200477600098,13.921998977661133,13.63800048828125],"uri":"rbxassetid://127923778960709&version=1"},"Graphite":{"cf":[-626.7716064453125,15.78689956665039,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":7360,"size":[12.452576637268066,10.515400886535645,10.515399932861328],"uri":"rbxassetid://111764727578279&version=1"},"CabPipes":{"cf":[-685.4327392578125,16.550325393676758,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6109,"size":[9.876385688781738,11.088221549987793,14.003656387329102],"uri":"rbxassetid://104085915729513&version=1","old":"rbxassetid://128514318076410&version=1"},"Lamps":{"cf":[-619.250732421875,16.47193717956543,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":1700,"size":[3.860534906387329,5.851886749267578,3.0034286975860596],"uri":"rbxassetid://81823975447168&version=1","old":"rbxassetid://100972392479849&version=1"},"Mars":{"cf":[-618.6138305664062,18.300735473632812,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":1728,"size":[0.2441139817237854,1.51131272315979,1.5113134384155273],"uri":"rbxassetid://93966110821305&version=1","old":"rbxassetid://89350896016268"},"Tender":{"cf":[-722.1575317382812,11.918856620788574,-23.344528198242188,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":7844,"size":[60.10874557495117,18.591209411621094,15.210393905639648],"uri":"rbxassetid://107107204528656&version=1","old":"rbxassetid://93891020079325&version=1"},"LeftSash":{"cf":[-686.7864379882812,16.22534942626953,-30.355497360229492,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":1076,"size":[3.191661834716797,3.5939741134643555,0.3898777961730957],"uri":"rbxassetid://134254779919056&version=1","old":"rbxassetid://113541255153278&version=1"},"CabSteel":{"cf":[-685.1240234375,12.791537284851074,-23.061429977416992,1,0,0,0,1,0,0,0,1],"faces":6772,"size":[10.422999382019043,13.352927207946777,15.517038345336914],"uri":"rbxassetid://79349363865076&version=1"},"Coal":{"cf":[-710.8499755859375,20.318403244018555,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":11754,"size":[24.481719970703125,1.876596450805664,13.784456253051758],"uri":"rbxassetid://99561902631967&version=1","old":"rbxassetid://97023911334805"},"Manifold":{"cf":[-684.9866943359375,15.530237197875977,-23.791913986206055,1,0,0,0,1,0,0,0,1],"faces":18598,"size":[2.7655551433563232,9.088475227355957,12.667071342468262],"uri":"rbxassetid://136171506146780&version=1","old":"rbxassetid://138517329960567&version=1"},"Service":{"cf":[-685.6459350585938,15.629589080810547,-22.57775115966797,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":5246,"size":[4.756625175476074,9.419758796691895,8.089825630187988],"uri":"rbxassetid://93472284978427&version=1","old":"rbxassetid://134970249559612&version=1"},"Frame":{"cf":[-651.7466430664062,7.021278381347656,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":5658,"size":[67.94317626953125,8.975711822509766,12.69394302368164],"uri":"rbxassetid://105268441363026&version=1","old":"rbxassetid://132260620858104"},"Saddles":{"cf":[-647.8950805664062,12.503634452819824,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":5988,"size":[62.090118408203125,18.3187198638916,13.342629432678223],"uri":"rbxassetid://120090411607069&version=1","old":"rbxassetid://103637397970759"},"Casting":{"cf":[-653.8563232421875,10.970320701599121,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6109,"size":[78.18446350097656,17.097339630126953,14.554057121276855],"uri":"rbxassetid://85763805690213&version=1","old":"rbxassetid://74022945856360&version=1"},"Bell":{"cf":[-620.0516357421875,21.228588104248047,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":2162,"size":[1.918159008026123,1.949875831604004,1.918158769607544],"uri":"rbxassetid://118746930577543&version=1","old":"rbxassetid://113581179680989"},"Cab":{"cf":[-685.1737670898438,14.774829864501953,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":160,"size":[10.310815811157227,9.90475845336914,14.47520923614502],"uri":"rbxassetid://108640785317545&version=1","old":"rbxassetid://101620408147453&version=1"},"Optics":{"cf":[-619.9251098632812,17.28207015991211,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":5440,"size":[3.390279769897461,4.980538368225098,9.690099716186523],"uri":"rbxassetid://140280631077900&version=1"},"BackheadFittings":{"cf":[-684.6380004882812,15.531706809997559,-21.46611785888672,1,0,0,0,1,0,0,0,1],"faces":6468,"size":[1.9759995937347412,8.706587791442871,6.480339050292969],"uri":"rbxassetid://87955602935865&version=1","old":"rbxassetid://105813876186230&version=1"},"Backhead":{"cf":[-685.2218017578125,15.559938430786133,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":6739,"size":[9.479554176330566,9.464228630065918,14.098286628723145],"uri":"rbxassetid://118467946428202&version=1","old":"rbxassetid://110881033291445"},"LensGlass":{"cf":[-619.81396484375,17.28529930114746,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":1152,"size":[3.561821937561035,4.918999195098877,9.782877922058105],"uri":"rbxassetid://124490370902323&version=1"},"Lining":{"cf":[-685.0899658203125,16.888713836669922,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":8400,"size":[9.489999771118164,10.437427520751953,14.53454303741455],"uri":"rbxassetid://112885167391818&version=1","old":"rbxassetid://89449588013496&version=1"},"SheetMetal":{"cf":[-685.3370361328125,14.624353408813477,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":4972,"size":[10.272128105163574,7.655398368835449,14.602971076965332],"uri":"rbxassetid://74714218331398&version=1","old":"rbxassetid://88680310003270&version=1"},"Delivery":{"cf":[-652.3441162109375,11.892738342285156,-23.23747444152832,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":7246,"size":[66.92459869384766,19.121828079223633,13.473921775817871],"uri":"rbxassetid://94525521465345&version=1","old":"rbxassetid://101305605565787&version=1"},"TankWater":{"cf":[-738.3538208007812,16.369728088378906,-23.343950271606445,1,0,0,0,1,0,0,0,1],"faces":6688,"size":[18.145601272583008,0.09396246075630188,8.359999656677246],"uri":"rbxassetid://116523441607881&version=1"},"Apron":{"cf":[-691.9987182617188,10.903512954711914,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":3580,"size":[3.584562063217163,0.28897523880004883,10.644000053405762],"uri":"rbxassetid://93284236670393&version=1","old":"rbxassetid://115016728049018&version=1"},"RightSash":{"cf":[-686.7864379882812,16.22534942626953,-16.334400177001953,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":1076,"size":[3.191661834716797,3.5939741134643555,0.3898760974407196],"uri":"rbxassetid://105736471598608&version=1","old":"rbxassetid://131691305258046&version=1"},"Markers":{"cf":[-621.9862670898438,19.51695442199707,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":1912,"size":[2.3580398559570312,1.4551328420639038,11.657334327697754],"uri":"rbxassetid://135538594367911&version=1","old":"rbxassetid://95768964788380"},"InnerStep":{"cf":[-622.9829711914062,10.454794883728027,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":2884,"size":[14.044957160949707,15.908571243286133,12.71027946472168],"uri":"rbxassetid://117903154641466&version=1","old":"rbxassetid://115359831467082"},"BrakeStand":{"cf":[-684.2091674804688,13.917309761047363,-18.61626434326172,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":5820,"size":[1.9051512479782104,4.374173164367676,2.9019429683685303],"uri":"rbxassetid://94675664042196&version=1","old":"rbxassetid://133780417402819"},"Flooring":{"cf":[-685.2155151367188,11.696000099182129,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":280,"size":[9.466995239257812,0.12199963629245758,13.553999900817871],"uri":"rbxassetid://125725460580763&version=1"},"Jacket":{"cf":[-656.586669921875,15.786910057067871,-23.344947814941406,1,0,0,0,1,0,0,0,1],"faces":614,"size":[47.314666748046875,11.711997985839844,11.71199893951416],"uri":"rbxassetid://91086115678964&version=1"},"Pilot":{"cf":[-618.622314453125,11.834452629089355,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":10124,"size":[8.167410850524902,20.51931381225586,14.28205680847168],"uri":"rbxassetid://74900713583094&version=1","old":"rbxassetid://121890073887503"}},"assets":{"CabReturns":"rbxassetid://88234604222378&version=1","Hatch":"rbxassetid://85491066165552&version=1","Backhead":"rbxassetid://118467946428202&version=1","PeepGlass":"rbxassetid://123232683563586&version=1","Boiler":"rbxassetid://132668658286750&version=1","TankDetails":"rbxassetid://88272529206367&version=1","Instruments":"rbxassetid://71850011680356&version=1","Saddles":"rbxassetid://120090411607069&version=1","Normal":"rbxassetid://133849297719768","TankWell":"rbxassetid://120332667271240&version=1","AirPumps":"rbxassetid://121216713757732&version=1","SmokeboxFittings":"rbxassetid://127923778960709&version=1","Graphite":"rbxassetid://111764727578279&version=1","Enamel":"rbxassetid://83310063464790","CabPipes":"rbxassetid://104085915729513&version=1","Service":"rbxassetid://93472284978427&version=1","Casting":"rbxassetid://85763805690213&version=1","TankWater":"rbxassetid://116523441607881&version=1","ShoeWear":"rbxassetid://107955351622184","Mars":"rbxassetid://93966110821305&version=1","SheetMetal":"rbxassetid://74714218331398&version=1","Tender":"rbxassetid://107107204528656&version=1","LeftSash":"rbxassetid://134254779919056&version=1","Color":"rbxassetid://137838822306511","CabSteel":"rbxassetid://79349363865076&version=1","BrakeStand":"rbxassetid://94675664042196&version=1","RightSash":"rbxassetid://105736471598608&version=1","Manifold":"rbxassetid://136171506146780&version=1","CabDetail":"rbxassetid://89260569977321&version=1","Grain":"rbxassetid://115882050543560","Markers":"rbxassetid://135538594367911&version=1","Lining":"rbxassetid://112885167391818&version=1","Bell":"rbxassetid://118746930577543&version=1","Cab":"rbxassetid://108640785317545&version=1","Optics":"rbxassetid://140280631077900&version=1","BackheadFittings":"rbxassetid://87955602935865&version=1","Lamps":"rbxassetid://81823975447168&version=1","LensGlass":"rbxassetid://124490370902323&version=1","InnerStep":"rbxassetid://117903154641466&version=1","LampBrackets":"rbxassetid://84085042361819&version=1","Delivery":"rbxassetid://94525521465345&version=1","JacketPaint":"rbxassetid://105169354606626","Apron":"rbxassetid://93284236670393&version=1","Jacket":"rbxassetid://91086115678964&version=1","SafetyChain":"rbxassetid://119303637115156&version=1","Coal":"rbxassetid://99561902631967&version=1","Frame":"rbxassetid://105268441363026&version=1","Flooring":"rbxassetid://125725460580763&version=1","Roughness":"rbxassetid://128050270266229","Pilot":"rbxassetid://74900713583094&version=1"}}]==])
local function resolve(e,receipt)
 local A=game:GetService("AssetService")
 local items,maps={},{}
 for n,id in receipt.assets do
  if receipt.items[n] then continue end
  assert(id:match("^rbxassetid://%d+"),n)
  maps[n]=Content.fromUri(id)
 end
 for _,key in {"Color","Normal","Roughness","JacketPaint","Grain","ShoeWear","Enamel"} do assert(maps[key],key) end
 for n,v in receipt.items do
  assert(v.uri and receipt.assets[n]==v.uri,n.." is missing")
  local target
  if n=="LeftSash" or n=="RightSash" then
   target=e[n:sub(1,-5).." Rear Window"].Sash
  else
   target=e:FindFirstChild("NKP_"..n,true)
  end
  assert((not v.old and not target) or (target and v.old==target.MeshId),n.." wrong baseline")
  local data=Content.fromUri(v.uri)
  local part=A:CreateMeshPartAsync(data,{
   CollisionFidelity=if target then target.CollisionFidelity else Enum.CollisionFidelity.Box,
   RenderFidelity=Enum.RenderFidelity.Precise,
  })
  local size=Vector3.new(unpack(v.size))
  local cf=CFrame.new(unpack(v.cf))
  assert((part.MeshSize-size*.28).Magnitude<.007,n.." size "..tostring(part.MeshSize).." vs "..tostring(size*.28))
  if n=="SafetyChain" then assert(part.HasSkinnedMesh,"chain weights") end
  items[n]={part=part,size=size,cf=cf,old=v.old}
 end
 return items,maps
end

local function fit(model,items,maps)
 local function finish(p)
  local a=p:FindFirstChildOfClass("SurfaceAppearance") or Instance.new("SurfaceAppearance")
  a.ColorMapContent=maps.Color
  a.NormalMapContent=maps.Normal
  a.RoughnessMapContent=maps.Roughness
  a.MetalnessMap=""
  a.Color=if p.Name=="NKP_Graphite" then Color3.fromRGB(116,118,121) else Color3.fromRGB(193,196,201)
  p.Color=Color3.new(1,1,1)
  a.Parent=p
 end
 for n,v in items do
  local p
  if v.old then
   if n=="LeftSash" or n=="RightSash" then
    p=model[n:sub(1,-5).." Rear Window"].Sash
   else
    p=assert(model:FindFirstChild("NKP_"..n,true))
   end
   assert(p.MeshId==v.old,n.." asset changed")
   local tex=p.TextureContent
   p:ApplyMesh(v.part)
   p.TextureContent=tex
  else
   assert(not model:FindFirstChild("NKP_"..n,true))
   p=v.part:Clone()
   p.Name="NKP_"..n
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
   p.Color=Color3.new(1,1,1)
   p.Parent=model
  end
  p.Size,p.CFrame=v.size,v.cf
  if n=="SafetyChain" then
   local second=model:FindFirstChild("Rear chain links")
   assert(second and second.MeshId==v.old)
   assert(p.HasSkinnedMesh,"chain skin")
   local offset=Vector3.new(-600,0,-23.34495)
   for _,s in {-1,1} do
    local side=if s<0 then "L" else "R"
    local a=offset+Vector3.new(-90.73,13.934,6.56*s)
    local b=offset+Vector3.new(-93.897,13.824,5.842*s)
    p:SetAttribute("Cab"..side,p.CFrame:PointToObjectSpace(a))
    p:SetAttribute("Rest"..side,p.CFrame:PointToObjectSpace(b))
    p:SetAttribute("Latch"..side,model.Tender.PrimaryPart.CFrame:PointToObjectSpace(b))
    for k=0,8 do
     local key="Span"..side..k
     local pivot=p:FindFirstChild(key) or Instance.new("Bone")
     pivot.Name=key
     pivot.CFrame=CFrame.identity
     pivot.Parent=p
    end
   end
   second:Destroy()
  end
  if n=="SafetyChain" or n=="Optics" or n=="Mars" or n=="Bell" or n=="LensGlass" then
   local a=p:FindFirstChildOfClass("SurfaceAppearance")
   if a then a:Destroy() end
   p.TextureContent=Content.none
   p.Color=Color3.new(1,1,1)
   p.CastShadow=false
   p.Material=if n=="LensGlass" then Enum.Material.SmoothPlastic else Enum.Material.Metal
   p.Reflectance=if n=="LensGlass" then .16 else .07
   if n=="SafetyChain" then p.Reflectance=.025 end
   if n=="Bell" then p.CastShadow=true model.Clapper.NKP_Clapper.SurfaceAppearance.Color=Color3.fromRGB(74,71,67) end
   if n=="LensGlass" then p.Transparency=.846 end
  end
  if n=="SmokeboxFittings" or n=="CabSteel" or n=="TankWell" or n=="LampBrackets" then
   p.Material=Enum.Material.Metal
   p.Reflectance=if n=="TankWell" then 0 else .015
  end
  if n=="PeepGlass" then
   p.Transparency=.648
   p.Material=Enum.Material.Glass
   p.Reflectance=.184
   p.CastShadow=false
  end
  if n=="Jacket" or n=="Flooring" or n=="Apron" then
   p.TextureContent=Content.none
   p.Color=Color3.new(1,1,1)
   local a=p:FindFirstChildOfClass("SurfaceAppearance") or Instance.new("SurfaceAppearance")
   a.ColorMapContent=maps.JacketPaint
   a.NormalMapContent=maps.Grain
   a.RoughnessMapContent=maps.ShoeWear
   a.Parent=p
  end
  if n=="Graphite" or n=="Coal" then finish(p) end
 end
 -- Shift the backhead and its live 765 controls as one assembly. GOING, the
 -- stack, whistle port, body origin, trucks and tender stay in their original frames.
 local V=Vector3.new
 local origin=V(-600,0,-23.34495)
 -- Three copies share one moving filler mesh. Only the covers receive clicks.
 local tender=model.Tender
 local tank=tender.NKP_Tender
 local leaf=model.NKP_Hatch
 leaf.Parent=tender
 leaf.CanQuery=true
 leaf.Material=tank.Material
 leaf.DoubleSided=true
 tank.SurfaceAppearance:Clone().Parent=leaf
 for _,n in {"NKP_Tender","NKP_TankDetails","NKP_TankHardware"} do
  local shell=tender[n]
  assert(not shell.CanCollide)
  shell.CanQuery=false
 end
 model.NKP_TankWell.Parent=tender
 local water=model.NKP_TankWater
 water.Parent=tender
 water.Material=Enum.Material.SmoothPlastic
 water.Reflectance=.065
 water.Transparency=.12
 water.CastShadow=false
 local click=Instance.new("ClickDetector")
 click.MaxActivationDistance=13
 click.Parent=leaf
 for i=1,3 do
  local part=if i==1 then leaf else leaf:Clone()
  part.Name="NKP_Hatch"..i
  part.CFrame=leaf.CFrame-V((i-1)*5.264,0,0)
  part.Parent=tender
  local pt=origin+V(-133.091-5.264*(i-1),17.489,-1.477)
  part:SetAttribute("Hinge",part.CFrame:ToObjectSpace(CFrame.new(pt)))
  part:SetAttribute("Open",false)
 end
 local delta=V(2.695,0,0)
 local function shift(p) p.CFrame+=delta end
 local drive=model["GUI Drive"]
 local seat=drive.Drive
 for _,name in {"Firebox","Service","Footplate","Manifold","BackheadFittings","BrakeStand","Quadrant","DialTrim","Firebed","GrateCoal","Hearth","Flame1","Flame2","Flame3"} do
  shift(assert(model:FindFirstChild("NKP_"..name),name))
 end
 local h=model.AHandle
 local function hinge(name)
  local j=assert(h:FindFirstChild(name),name)
  assert(j:IsA("Motor6D") and j.Part0==h)
  local extra=if name=="AutoBrake" or name=="IndBrake" or name=="Reverse" then V(1.174,0,0) else Vector3.zero
  for _,p in j.Part1.Parent:GetDescendants() do if p:IsA("BasePart") then p.CFrame+=delta+extra end end
  j.C0+=h.CFrame:VectorToObjectSpace(delta+extra)
  assert(((h.CFrame*j.C0).Position-(j.Part1.CFrame*j.C1).Position).Magnitude<.002,name)
 end
 for _,name in {"Throttle","Reverse","AutoBrake","IndBrake","WhistleLever","FireLever","FireLeft","FireRight"} do hinge(name) end
 for i=0,6 do
  shift(model["DialFace"..i])
  hinge("Needle"..i)
 end
 h.Firedoor.Position+=h.CFrame:VectorToObjectSpace(delta)
 seat:SetAttribute("GratePort",drive.GOING.CFrame:PointToObjectSpace(h.Firedoor.WorldPosition))
 for _,p in {seat,drive.FiremanSeat} do
  local cam=p.CFrame*p:GetAttribute("CabEye")+delta
  shift(p)
  p.Position-=V(0,0,math.sign(p.Position.Z-origin.Z)*.4224)
  p:SetAttribute("CabEye",p.CFrame:PointToObjectSpace(cam))
  assert(math.abs(p.Position.X+685.297)<.004)
 end
 local collision=model.Firebox
 collision.Size-=V(delta.X,0,0)
 collision.Position+=delta*.5
 -- Bring the walkable surface back to the new tread edge. The pilot beam
 -- continues to support the inner end of both boards.
 local board=model["Pilot footboard"]
 assert(board:GetAttribute("BerkshireBodyBox") and math.abs(board.Size.X-1.10)<.01)
 board.Size-=V(.67,0,0)
 board.Position-=V(.335,0,0)
 -- The two spare seats behind the crew face the direction of travel. They have
 -- no controller, operator tag, zoom binding or remote entry point.
 for _,side in {-1,1} do
  local p=Instance.new("Seat")
  p.Name=if side>0 then "Right relief seat" else "Left relief seat"
  p.Transparency=1
  p.Anchored,p.Massless=true,true
  p.CanCollide,p.CanTouch,p.CanQuery=false,true,false
  p.Size=V(1.928,1.726,1.836)
  local center=origin+V(-88.814,12.95,4.619*side)
  p.CFrame=CFrame.lookAt(center,center+V(1,0,0))
  p.Parent=model
 end
 model:SetAttribute("NKP765BackheadShift",delta.X)
 local flags=assert(model:FindFirstChild("NKP_Flags"))
 assert(flags.MeshId=="rbxassetid://106431769514001")
 flags.CFrame-=Vector3.new(1.52,0,0)
 -- Keep the white drivers separate from the oiled steel of the motion.
 for _,hand in {"L","R"} do
  for _,member in {"Side","Main","Ecc","Link","Union","Valve","Radius","Lever","Crank","Cross"} do
   local part=assert(model:FindFirstChild("NKP_"..member..hand,true))
   local a=assert(part:FindFirstChildOfClass("SurfaceAppearance"))
   assert(a.ColorMap=="rbxassetid://96084121293939")
   a.Color=if member=="Side" or member=="Main" then Color3.fromRGB(198,194,187) else Color3.fromRGB(184,181,175)
  end
 end
 -- Only change the albedo here. The original 2K normals, metalness and roughness
 -- must stay together so Studio also renders the finish after a playtest.
 for _,p in model:GetDescendants() do
  if p:IsA("MeshPart") and (p.Name=="NKP_Tender" or p.Name=="NKP_SheetMetal"
    or p.Name=="NKP_Cab" or p.Name=="NKP_TankDetails" or p.Name=="NKP_Delivery"
    or p.Name=="NKP_Casting" or p.Name=="NKP_Fittings" or p.Name=="NKP_Frame") then
   local a=p:FindFirstChildOfClass("SurfaceAppearance")
   if a and a.ColorMap=="rbxassetid://96084121293939" then
    a.ColorMapContent=maps.Enamel
    assert(a.RoughnessMap=="rbxassetid://120297274777799" and a.MetalnessMap=="rbxassetid://110261917681598",p.Name)
   end
  end
 end
 model:SetAttribute("NKP765Graphite",1)
end

local items,maps=resolve(e,receipt)
local tmp=e:Clone()
fit(tmp,items,maps)
local report=verify(tmp)
tmp:Destroy()
assert(game.ServerScriptService.RailDrive90.Source:find("FillerHinge",1,true))
assert(game.ServerScriptService.StockControls.Source:find("local function bindFillers",1,true))
assert(game.StarterPlayer.StarterPlayerScripts.BerkshireMotion.Source:find("local function safetyChains",1,true))
editMode()
fit(e,items,maps)
verify(e)

for _,v in items do v.part:Destroy() end
return report
