-- Real gameplay code with engine failures injected at each conversion stage.
local source='src/CanalSpan/'
local native={Index=1,DistrictType='DISTRICT_CANAL'}
local segment={Index=91,DistrictType='DISTRICT_CS_LONG_CANAL_SEGMENT'}
local districts={DISTRICT_CANAL=native,[1]=native,DISTRICT_CS_LONG_CANAL_SEGMENT=segment,[91]=segment}
for n=2,3 do for d=0,5 do
 local row={Index=n*10+d,DistrictType='DISTRICT_CS_CANAL_'..n..'_D'..d}
 districts[row.Index]=row;districts[row.DistrictType]=row
end end
districts.DISTRICT_CS_WORKSITE_SEGMENT={Index=90,DistrictType="DISTRICT_CS_WORKSITE_SEGMENT"};districts[90]=districts.DISTRICT_CS_WORKSITE_SEGMENT
GameInfo={Districts=districts,Terrains={[0]={TerrainType='TERRAIN_GRASS'},[1]={TerrainType='TERRAIN_INVALID'}},
 District_ValidTerrains=function()local done=false;return function()if not done then done=true;return{DistrictType='DISTRICT_CANAL',TerrainType='TERRAIN_GRASS'}end end end}
local props,grid,events,fail,created,destroyed,multi,notifications
local function clone(t)if type(t)~='table'then return t end;local c={};for k,v in pairs(t)do c[k]=clone(v)end;return c end
local city={GetOwner=function()return 0 end,GetID=function()return 7 end,GetX=function()return 0 end,GetY=function()return 0 end,
 GetProperty=function(_,k)return clone(props[k])end,SetProperty=function(_,k,v)props[k]=clone(v)end}
local delta={{1,0},{0,1},{-1,1},{-1,0},{0,-1},{1,-1}}
local function at(x,y)
 local k=x..','..y;if grid[k]then return grid[k]end
 local p={x=x,y=y,index=(x+20)*50+y+20,owner=0,water=false,hills=false,feature=-1,resource=-1,improvement=-1,district=-1,wonder=-1,terrain=0,complete=false,pillaged=false}
 for name,field in pairs({GetX='x',GetY='y',GetIndex='index',GetOwner='owner',IsWater='water',IsHills='hills',GetResourceType='resource',GetFeatureType='feature',GetImprovementType='improvement',GetDistrictType='district',GetWonderType='wonder',GetTerrainType='terrain'})do local f=field;p[name]=function(s)return s[f]end end
 p.IsMountain=function()return false end;p.IsNaturalWonder=p.IsMountain;p.IsCity=function(s)return s.isCity or false end
 p.CanHaveDistrict=function(s,kind,owner,id)return not s.noBuild and owner==0 and id==7 and districts[kind]~=nil end
 p.GetResourceCount=function(s)return s.resource~=-1 and (s.count or 1) or 0 end
 p.GetImprovementOwner=function(s)return s.improvementOwner or s.owner end
 p.IsImprovementPillaged=function(s)return s.damaged or false end
 grid[k]=p;return p
end
Map={GetPlot=at,GetAdjacentPlot=function(x,y,d)return at(x+delta[d+1][1],y+delta[d+1][2])end,
 GetPlotDistance=function(x,y,a,b)return math.max(math.abs(x-a),math.abs(y-b),math.abs(x+y-a-b))end,
 GetPlotByIndex=function(i)for _,p in pairs(grid)do if p.index==i then return p end end end}
Cities={GetPlotPurchaseCity=function(p)if p.owner==0 then return city end end}
local function fire(name,...)for _,handler in ipairs(events[name] or {})do handler(...)end end
local function district(p)if p.district==-1 then return nil end;return {plot=p,GetID=function()return p.identity or p.index end,GetType=function()return p.district end,GetX=function()return p.x end,GetY=function()return p.y end,IsComplete=function()return p.complete end,IsPillaged=function()return p.pillaged end}end
CityManager={GetDistrictAt=district,DestroyDistrict=function(d)
 if fail and fail('destroy',d.plot.district,d.plot.index)then error('injected destroy failure')end
 d.plot.district=-1;d.plot.complete=false;destroyed=destroyed+1
end}
local queue={CreateIncompleteDistrict=function(_,kind,index,progress)
 local p=Map.GetPlotByIndex(index);assert(p.district==-1,'must not overwrite')
 if fail and fail('before',kind,index)then error('injected create failure')end
 p.district=kind;p.complete=progress==100;created=created+1
 fire('DistrictAddedToMap',0,99,7,p.x,p.y,kind)
 if fail and fail('after',kind,index)then error('injected post-create failure')end
end}
city.GetBuildQueue=function()return queue end
city.GetDistricts=function()return {Members=function()local key;return function()repeat key=next(grid,key);if not key then return end until grid[key].district~=-1;return key,district(grid[key])end end}end
GameInfo.Buildings={};GameInfo.Projects={}
Game={GetProperty=function(k)return clone(props['game:'..k])end,SetProperty=function(k,v)props['game:'..k]=clone(v)end}
Players={[0]={IsHuman=function()return true end,IsTurnActive=function()return true end,GetCities=function()return {FindID=function()return city end,Members=function()local done=false;return function()if not done then done=true;return 7,city end end end}end}}
Players[0].GetDistricts=city.GetDistricts
GameConfiguration={IsAnyMultiplayer=function()return multi end}
NotificationTypes={USER_DEFINED_1=1};Locale={Lookup=function(s)return s end}
NotificationManager={SendNotification=function()notifications=notifications+1 end}
function include(name)assert(loadfile(source..name..'.lua'))()end
local function reload()
 events={};Events=setmetatable({},{__index=function(t,k)local e={Add=function(f)events[k]=events[k]or{};table.insert(events[k],f)end};t[k]=e;return e end})
 GameEvents=Events
 assert(loadfile(source..'CanalSpan_Gameplay.lua'))()
end
local function fixture(n,d)
 props={};grid={};fail=nil;created=0;destroyed=0;multi=false;notifications=0;reload()
 local root=at(0,0);Map.GetAdjacentPlot(0,0,(d+3)%6).water=true
 local p=root;for j=1,n do p=Map.GetAdjacentPlot(p.x,p.y,d)end;p.water=true
 return root,assert(CanalSpan.Find(city,root,n,d,false))
end
local function start(root,plan)
 root.district=CanalSpan.Type(plan.Span,plan.Direction).Index;root.complete=false
 fire('DistrictAddedToMap',0,99,7,root.x,root.y,root.district)
 assert(CanalSpan.Records(city)[tostring(root.index)])
 for i=2,#plan.Plots do assert(CanalSpan.OwnWorksite(city,CanalSpan.Records(city)[tostring(root.index)],plan.Plots[i]))end
 created=0;destroyed=0
end
local function finish(root)
 root.complete=true;fire('DistrictBuildProgressChanged',0,99,7,root.x,root.y,root.district)
end
local function completed(plan)
 for _,i in ipairs(plan.Plots)do local p=Map.GetPlotByIndex(i);assert(p.district==91 and p.complete)end
 assert(next(CanalSpan.Records(city))==nil)
 local groups=CanalSpan.EngineeringGroups(city);local found=0;for _,group in pairs(groups)do if not group.Invalid then assert(CanalSpan.EngineeringValid(group,city));assert(group.Span==plan.Span);found=found+1 end end;assert(found==1)
end
local cases=0
for n=2,3 do for d=0,5 do
 local root,plan=fixture(n,d);local middle=Map.GetPlotByIndex(plan.Plots[2])
 for _,f in ipairs({'feature','resource','improvement','wonder'})do middle[f]=2;assert(not CanalSpan.Find(city,root,n,d,false),f);middle[f]=-1 end
 middle.terrain=1;assert(not CanalSpan.Find(city,root,n,d,false));middle.terrain=0
 middle.hills=true;assert(not CanalSpan.Find(city,root,n,d,false));middle.hills=false
 middle.owner=1;assert(not CanalSpan.Find(city,root,n,d,false));middle.owner=0
 middle.district=99;assert(not CanalSpan.Find(city,root,n,d,false));middle.district=-1
 assert(not CanalSpan.Find(city,root,n+.5,d,false));assert(not CanalSpan.Find(city,root,n,d+.5,false))
 start(root,plan);assert(CanalSpan.Reserved(city,middle.index));finish(root);completed(plan);cases=cases+1
end end
-- A changed plot blocks all work, preserves the investment and retries once cleared.
for _,field in ipairs({'wonder','resource','feature','improvement','district'})do
 local root,plan=fixture(3,0);start(root,plan);local middle=Map.GetPlotByIndex(plan.Plots[2]);middle[field]=99
 finish(root);assert(created==0 and middle[field]==99 and notifications==1)
 fire('PlayerTurnActivated',0);assert(notifications==1);middle[field]=-1;fire('PlayerTurnActivated',0);completed(plan);cases=cases+1
end
-- Every segment can fail before or after creation; no half route is left behind.
for _,stage in ipairs({'before','after'})do for segment=1,3 do
 local root,plan=fixture(3,0);start(root,plan);local failed=false
 fail=function(s,k,i)if not failed and s==stage and k==91 and i==plan.Plots[segment] then failed=true;return true end end
 finish(root);assert(failed and root.district==CanalSpan.Type(3,0).Index and root.complete)
 for i=2,3 do assert(Map.GetPlotByIndex(plan.Plots[i]).district==-1 or CanalSpan.OwnWorksite(city,CanalSpan.Records(city)[tostring(root.index)],plan.Plots[i]))end
 assert(CanalSpan.Records(city)[tostring(root.index)].Blocked)
 fail=nil;reload();fire('PlayerTurnActivated',0);completed(plan);cases=cases+1
end end
-- Persist an unresolved rollback (including a missing anchor) across context reload.
local root,plan=fixture(3,0);start(root,plan)
fail=function(s,k,i)return s=='before' and i==root.index end
finish(root);assert(root.district==-1);assert(CanalSpan.Reserved(city,plan.Plots[2]))
assert(CanalSpan.Records(city)[tostring(root.index)].Conversion)
fail=nil;reload();fire('PlayerTurnActivated',0);completed(plan);cases=cases+1
-- A failed rollback must not overwrite a foreign district or consume another route.
root,plan=fixture(3,0);start(root,plan)
fail=function(s,k,i)return (s=='before' and i==plan.Plots[3]) or (s=='destroy' and k==91) end
finish(root);assert(CanalSpan.Records(city)[tostring(root.index)].Conversion)
local middle=Map.GetPlotByIndex(plan.Plots[2]);middle.district=99;fail=nil
reload();fire('PlayerTurnActivated',0);assert(middle.district==99 and root.complete)
middle.district=-1;fire('PlayerTurnActivated',0);completed(plan);cases=cases+1
-- Stale plans cannot reserve a different type of worksite at the same anchor.
root,plan=fixture(2,0);start(root,plan);root.district=CanalSpan.Type(3,0).Index
assert(not CanalSpan.Reserved(city,plan.Plots[2]));cases=cases+1
-- Do not convert native single-tile canals, or run single-player scripts in MP.
root,plan=fixture(2,0);root.district=1;finish(root);assert(created==0 and destroyed==0)
root,plan=fixture(2,0);start(root,plan);multi=true;finish(root);assert(created==0 and destroyed==0);cases=cases+1
-- Endpoints retain ownership/completion/pillage rules.
root,plan=fixture(2,0);local endpoint=Map.GetPlotByIndex(plan.Start)
endpoint.owner=1;assert(not CanalSpan.Find(city,root,2,0,false))
endpoint.owner=-1;assert(CanalSpan.Find(city,root,2,0,false))
endpoint.owner=0;endpoint.water=false;endpoint.district=1;endpoint.complete=true
assert(CanalSpan.Find(city,root,2,0,false));endpoint.pillaged=true;assert(not CanalSpan.Find(city,root,2,0,false))
endpoint.pillaged=false;endpoint.complete=false;assert(not CanalSpan.Find(city,root,2,0,false));cases=cases+1
-- Missing map-edge tiles and wraparound loops must not create repeated segments.
root,plan=fixture(3,0);local adjacent=Map.GetAdjacentPlot
Map.GetAdjacentPlot=function(x,y,d)if x==1 and d==0 then return nil end;return adjacent(x,y,d)end
assert(not CanalSpan.Find(city,root,3,0,false));Map.GetAdjacentPlot=adjacent;cases=cases+1
Map.GetAdjacentPlot=function(x,y,d)if x==1 and d==0 then return root end;return adjacent(x,y,d)end
assert(not CanalSpan.Find(city,root,3,0,false));Map.GetAdjacentPlot=adjacent;cases=cases+1
-- Exhaust the supported endpoint categories for BOTH directed ends, lengths,
-- directions, and every occupied segment. This proves logic, not rendering.
local matrix=0
for n=2,3 do for d=0,5 do for _,a in ipairs({'water','city','canal','long'})do for _,b in ipairs({'water','city','canal','long'})do
 local root,plan=fixture(n,d)
 for i,kind in ipairs({a,b})do
  local p=Map.GetPlotByIndex(i==1 and plan.Start or plan.Finish)
  p.water=kind=='water';p.isCity=kind=='city';p.district=kind=='canal' and 1 or kind=='long' and 91 or -1;p.complete=true
 end
 plan=assert(CanalSpan.Find(city,root,n,d,false),'endpoint matrix')
 for _,index in ipairs(plan.Plots)do
  local p=Map.GetPlotByIndex(index)
  for _,field in ipairs({'feature','resource','improvement','wonder','district'})do
   p[field]=99;assert(not CanalSpan.Find(city,root,n,d,false),field);p[field]=-1
  end
  p.hills=true;assert(not CanalSpan.Find(city,root,n,d,false));p.hills=false
  p.owner=1;assert(not CanalSpan.Find(city,root,n,d,false));p.owner=0
  p.isCity=true;assert(not CanalSpan.Find(city,root,n,d,false));p.isCity=false
 end
 start(root,plan);finish(root);completed(plan);assert(created==n)
 matrix=matrix+1;cases=cases+1
end end end end
assert(matrix==192)
local recoveryMatrix=0
for n=2,3 do for d=0,5 do for _,stage in ipairs({'before','after'})do for segment=1,n do
 local root,plan=fixture(n,d);start(root,plan);local failed=false
 fail=function(s,k,i)if not failed and s==stage and k==91 and i==plan.Plots[segment]then failed=true;return true end end
 finish(root);assert(failed and root.district==CanalSpan.Type(n,d).Index and root.complete)
 for i=2,n do assert(Map.GetPlotByIndex(plan.Plots[i]).district==-1 or CanalSpan.OwnWorksite(city,CanalSpan.Records(city)[tostring(root.index)],plan.Plots[i]))end
 fail=nil;reload();fire('PlayerTurnActivated',0);completed(plan)
 recoveryMatrix=recoveryMatrix+1;cases=cases+1
end end end end
assert(recoveryMatrix==60)
-- Physical worksite models survive incomplete API operations and context reload.
for _,stage in ipairs({'before','after'})do for segment=2,3 do
 local root,plan=fixture(3,0);local injected=false
 fail=function(s,k,i)if not injected and s==stage and k==90 and i==plan.Plots[segment]then injected=true;return true end end
 root.district=CanalSpan.Type(3,0).Index;fire('DistrictAddedToMap',0,99,7,root.x,root.y,root.district)
 assert(injected and CanalSpan.Records(city)[tostring(root.index)])
 fail=nil;reload();fire('LoadGameViewStateDone')
 local saved=CanalSpan.Records(city)[tostring(root.index)]
 for i=2,3 do assert(CanalSpan.OwnWorksite(city,saved,plan.Plots[i]))end
 finish(root);completed(plan);cases=cases+1
end end
-- Old in-progress saves have no helper records: fill them without restarting production.
root,plan=fixture(3,0);root.district=CanalSpan.Type(3,0).Index;props[CanalSpan.Key]={[tostring(root.index)]=clone(plan)}
reload();fire('LoadGameViewStateDone');local saved=CanalSpan.Records(city)[tostring(root.index)]
for i=2,3 do assert(CanalSpan.OwnWorksite(city,saved,plan.Plots[i]))end
assert(not root.complete);cases=cases+1
-- Root removal cleans up only this route's exact recorded helper identities.
root,plan=fixture(3,0);start(root,plan);local second=Map.GetPlotByIndex(plan.Plots[2]);second.identity=second.index+10000;root.district=-1
fire('PlayerTurnActivated',0);assert(second.district==90);assert(Map.GetPlotByIndex(plan.Plots[3]).district==-1)
assert(next(CanalSpan.Records(city))==nil);cases=cases+1
-- Nonexistent player wrappers in actual GameCore can be truthy but have no cities.
Players[63]={GetCities=function()return nil end};fire('LoadGameViewStateDone');Players[63]=nil;cases=cases+1
-- AI cannot plan or start a new extension; known engineering records remain
-- usable after control changes to AI (capture/recovery must not be gated).
local human=Players[0].IsHuman
for n=2,3 do
 root,plan=fixture(n,0);Players[0].IsHuman=function()return false end
 assert(not CanalSpan.CanPlan(city) and not CanalSpan.Find(city,root,n,0,false))
 assert(not CanalSpan.Visit(city,function()error('AI must not enumerate routes')end))
 root.district=CanalSpan.Type(n,0).Index;fire('DistrictAddedToMap',0,99,7,root.x,root.y,root.district)
 assert(root.district==-1 and next(CanalSpan.Records(city))==nil and created==0)
 Players[0].IsHuman=human;cases=cases+1
 root,plan=fixture(n,0);start(root,plan);Players[0].IsHuman=function()return false end
 reload();fire('LoadGameViewStateDone');finish(root);completed(plan)
 Players[0].IsHuman=human;cases=cases+1
end
-- Real custom operation handler: valid human start, rejection without side
-- effects for AI/inactive players/bad requests, duplicate and partial failure.
do
 local root=fixture(3,0)
 local techKnown,civicKnown=false,false
 native.PrereqTech='TECH_TEST_CANAL'
 native.PrereqCivic='CIVIC_TEST_CANAL'
 GameInfo.Technologies={TECH_TEST_CANAL={Index=41}}
 GameInfo.Civics={CIVIC_TEST_CANAL={Index=17}}
 Players[0].GetTechs=function()return {HasTech=function(_,i)return i==41 and techKnown end}end
 Players[0].GetCulture=function()return {HasCivic=function(_,i)return i==17 and civicKnown end}end
 local build={City=7,Anchor=root.index,Span=3,Direction=0}
 for _,known in ipairs({{false,false},{true,false},{false,true}})do
  techKnown,civicKnown=known[1],known[2]
  assert(not CanalSpan.Find(city,root,3,0,false))
  fire('CanalSpan_StartRoute',0,build)
  assert(created==0 and root.district==-1)
 end
 techKnown,civicKnown=true,true
 fire('CanalSpan_StartRoute',0,build)
 assert(created==3)
 native.PrereqTech,native.PrereqCivic=nil,nil
 cases=cases+4
end
root,plan=fixture(3,0)
local request={City=7,Anchor=root.index,Span=3,Direction=0}
Players[0].IsHuman=function()return false end
fire('CanalSpan_StartRoute',0,request);assert(root.district==-1 and created==0)
Players[0].IsHuman=human;Players[0].IsTurnActive=function()return false end
fire('CanalSpan_StartRoute',0,request);assert(root.district==-1 and created==0)
Players[0].IsTurnActive=function()return true end
for _,bad in ipairs({{}, {City=7,Anchor=root.index,Span=4,Direction=0},{City=7,Anchor=root.index,Span=3,Direction=6}})do
 fire('CanalSpan_StartRoute',0,bad);assert(created==0)
end
fire('CanalSpan_StartRoute',0,request);assert(created==3 and not root.complete)
fire('CanalSpan_StartRoute',0,request);assert(created==3)
finish(root);completed(plan);cases=cases+1
root,plan=fixture(2,0);fail=function(s,k)return s=='before' and k==20 end
fire('CanalSpan_StartRoute',0,{City=7,Anchor=root.index,Span=2,Direction=0})
assert(root.district==-1 and next(CanalSpan.Records(city))==nil);cases=cases+1
-- Pre-placement capped types quote ungrown prices/turns: preview from native.
local quoted=7
local previewCity={GetBuildQueue=function()return {
 GetDistrictCost=function(_,kind)assert(kind==CanalSpan.Native().Index);return 810 end,
 GetTurnsLeft=function(_,kind)assert(kind==CanalSpan.Native().DistrictType);return quoted end}end}
assert(CanalSpan.PreviewCost(previewCity,3)==2430 and CanalSpan.PreviewTurns(previewCity,3)==21)
quoted=-1;assert(CanalSpan.PreviewTurns(previewCity,3)==-1)
quoted=0;assert(CanalSpan.PreviewTurns(previewCity,3)==-1);cases=cases+1
-- Resume a pre-0.6 partial conversion using its native journal, then finish as independent.
root,plan=fixture(3,0);start(root,plan);root.complete=true
local oldPlan=CanalSpan.Records(city)[tostring(root.index)]
local middle=Map.GetPlotByIndex(plan.Plots[2]);middle.district=1;middle.complete=true
oldPlan.Conversion={Attempted={[tostring(middle.index)]=true},RootRemoved=false}
props[CanalSpan.Key]={[tostring(root.index)]=clone(oldPlan)}
reload();fire('LoadGameViewStateDone');completed(plan);cases=cases+1
-- A new journal must never delete a native canal substituted by another mod.
root,plan=fixture(3,0);start(root,plan)
fail=function(s,k,i)return (s=='before' and i==plan.Plots[3]) or (s=='destroy' and k==91) end
finish(root);local saved=CanalSpan.Records(city)[tostring(root.index)];assert(saved.Conversion.DistrictType==segment.DistrictType)
local middle=Map.GetPlotByIndex(plan.Plots[2]);middle.district=1;fail=nil
reload();fire('PlayerTurnActivated',0);assert(middle.district==1 and root.complete)
middle.district=-1;fire('PlayerTurnActivated',0);completed(plan);cases=cases+1
-- Explicit clearance of bonus resources, removable features and improvements.
do
 local known,visible=true,true
 GameInfo.Features={[3]={FeatureType='FEATURE_FOREST',Removable=true,RemoveTech='TECH_MINING'},
  [4]={FeatureType='FEATURE_FLOODPLAINS'},[5]={FeatureType='FEATURE_JUNGLE',Removable=true,RemoveTech='TECH_BRONZE_WORKING'},
  [6]={FeatureType='FEATURE_HD_SWAMP',Removable=true,RemoveTech='TECH_IRRIGATION'},
  [7]={Removable=true,NaturalWonder=true},[8]={FeatureType='FEATURE_ICE'}}
 GameInfo.Features_XP2={FEATURE_FLOODPLAINS={ValidDistrictPlacement=true}}
 GameInfo.Resources={[3]={ResourceClassType='RESOURCECLASS_BONUS',Hash=34,ResourceType='RESOURCE_C_SOYBEAN'},
  [4]={ResourceClassType='RESOURCECLASS_LUXURY'},[5]={ResourceClassType='RESOURCECLASS_STRATEGIC'},
  [6]={ResourceClassType='RESOURCECLASS_ARTIFACT'}}
 GameInfo.Improvements={[3]={Removable=true},[4]={Removable=false},[5]={Removable=true,Goody=true}}
 GameInfo.Technologies={TECH_MINING={Index=23},TECH_BRONZE_WORKING={Index=24},TECH_IRRIGATION={Index=25}}
 Players[0].GetResources=function()return {IsResourceVisible=function(_,hash)assert(hash==34);return visible end}end
 Players[0].GetTechs=function()return {HasTech=function(_,tech)return known or tech~=23 end}end
 local mutations=0
 ImprovementBuilder={SetImprovementType=function(p,kind,owner)mutations=mutations+1;p.improvement=kind;p.improvementOwner=owner;p.damaged=false end,
  SetImprovementPillaged=function(p,value)p.damaged=value end}
 ResourceBuilder={SetResourceType=function(p,kind,count)mutations=mutations+1;p.resource=kind;p.count=count or 0 end}
 TerrainBuilder={SetFeatureType=function(p,kind)mutations=mutations+1;p.feature=kind end}
 local function setup(n,d)
  local a,base=fixture(n,d);local b=Map.GetPlotByIndex(base.Plots[2]);a.feature=3
  b.resource=3;b.count=2;b.improvement=3;b.damaged=true
  if n==3 then Map.GetPlotByIndex(base.Plots[3]).feature=6 end
  local fresh=assert(CanalSpan.Find(city,a,n,d,false))
  assert(fresh.ClearanceKey and #fresh.Clearance==n and fresh.Clearance[2].Tile==2)
  assert(not CanalSpan.SameRoute(fresh,base) and not CanalSpan.Clear(b,city))
  local req={City=7,Anchor=a.index,Span=n,Direction=d,ConfirmedClearance=fresh.ClearanceKey}
  mutations=0;return a,b,fresh,req
 end
 local function submit(req)fire('CanalSpan_StartRoute',0,req)end
 for n=2,3 do for d=0,5 do
  local a,b,p,req=setup(n,d)
  assert(CanalSpan.Visit(city) and mutations==0)
  submit(req);assert(created==n and a.feature==-1 and b.improvement==-1 and b.resource==-1)
  local saved=CanalSpan.Records(city)[tostring(a.index)]
  assert(saved and not saved.Clearance and not saved.ClearanceKey and not saved.Restore)
  local count=mutations;submit(req);assert(mutations==count)
  reload();fire('LoadGameViewStateDone');finish(a);completed(p);assert(mutations==count);cases=cases+1
 end end
 local a,b,p,req=setup(3,0)
 -- World Congress accepts player scripts while native city orders are locked.
 Game.GetWorldCongress=function()return {IsInSession=function()return true end}end
 assert(not CanalSpan.Visit(city));submit(req);Game.GetWorldCongress=nil
 EndTurnBlockingTypes={ENDTURN_BLOCKING_WORLD_CONGRESS_SESSION=55}
 NotificationManager.GetFirstEndTurnBlocking=function()return 55 end
 submit(req);assert(created==0 and mutations==0 and next(CanalSpan.Records(city))==nil)
 EndTurnBlockingTypes=nil;NotificationManager.GetFirstEndTurnBlocking=nil;cases=cases+1
 local key=req.ConfirmedClearance
 req.ConfirmedClearance=nil;submit(req);req.ConfirmedClearance='yes';submit(req);req.ConfirmedClearance=key
 known=false;submit(req);known=true;visible=false;submit(req);visible=true
 b.noBuild=true;submit(req);b.noBuild=false
 for _,test in ipairs({{a,'feature',5},{a,'feature',7},{a,'feature',8},{b,'resource',4},{b,'resource',5},
   {b,'resource',6},{b,'improvement',4},{b,'improvement',5},{b,'count',1},{b,'damaged',false},{b,'owner',1},
   {b,'district',42},{b,'wonder',1},{b,'improvement',-1}})do
  local plot,field,value=table.unpack(test);local old=plot[field];plot[field]=value
  submit(req);assert(mutations==0 and created==0 and next(CanalSpan.Records(city))==nil);plot[field]=old
 end
 local outlet=Map.GetPlotByIndex(p.Finish);outlet.water=false;outlet.district=11
 assert(not CanalSpan.Find(city,a,3,0,false));submit(req);assert(mutations==0 and created==0)
 cases=cases+1
 -- Non-removable features explicitly permitted under districts stay in place.
 a,p=fixture(2,0);a.feature=4;b=Map.GetPlotByIndex(p.Plots[2]);b.feature=5
 local wet=assert(CanalSpan.Find(city,a,2,0,false));assert(#wet.Clearance==1 and wet.Clearance[1].Tile==2)
 submit({City=7,Anchor=a.index,Span=2,Direction=0,ConfirmedClearance=wet.ClearanceKey})
 finish(a);completed(p);assert(a.feature==4 and b.feature==-1);cases=cases+1
 -- New obstructions during construction are never another permission to clear.
 a,b,p,req=setup(2,0);submit(req);b.feature=3;local count=mutations
 finish(a);reload();fire('PlayerTurnActivated',0);assert(b.feature==3 and mutations==count and notifications==1)
 b.feature=-1;fire('PlayerTurnActivated',0);completed(p);cases=cases+1
 for _,stage in ipairs({'before','after'})do for j=1,3 do
  a,b,p,req=setup(3,0);fail=function(s,_,index)return s==stage and index==p.Plots[j] end
  submit(req)
  assert(a.feature==3 and b.resource==3 and b.count==2 and b.improvement==3 and b.damaged)
  assert(Map.GetPlotByIndex(p.Plots[3]).feature==6 and next(CanalSpan.Records(city))==nil)
  for _,index in ipairs(p.Plots)do assert(Map.GetPlotByIndex(index).district==-1) end;cases=cases+1
 end end
 -- An API silently refusing removal must abort and restore earlier changes.
 a,b,p,req=setup(3,0);local setter=ResourceBuilder.SetResourceType
 ResourceBuilder.SetResourceType=function()end;submit(req);ResourceBuilder.SetResourceType=setter
 assert(a.feature==3 and b.resource==3 and b.improvement==3 and b.damaged and created==0)
 assert(next(CanalSpan.Records(city))==nil);cases=cases+1
 -- A synchronous callback changes a later resource after the initial preflight.
 a,b,p,req=setup(3,0);local setFeature=TerrainBuilder.SetFeatureType
 TerrainBuilder.SetFeatureType=function(plot,kind)
  setFeature(plot,kind);if plot==a and kind==-1 then b.resource=5 end
 end
 submit(req);TerrainBuilder.SetFeatureType=setFeature
 assert(created==0 and a.feature==3 and b.resource==5 and b.improvement==3 and b.damaged)
 assert(next(CanalSpan.Records(city))==nil);cases=cases+1
 -- A newly occupied outlet invalidates the entire route even after clearance.
 a,b,p,req=setup(3,0);outlet=Map.GetPlotByIndex(p.Finish)
 TerrainBuilder.SetFeatureType=function(plot,kind)
  setFeature(plot,kind);if plot.index==p.Plots[3] and kind==-1 then outlet.water=false;outlet.district=11 end
 end
 submit(req);TerrainBuilder.SetFeatureType=setFeature
 assert(created==0 and a.feature==3 and b.resource==3 and b.improvement==3 and b.damaged and outlet.district==11)
 assert(next(CanalSpan.Records(city))==nil);cases=cases+1
 -- Retry a failed undo after reloading without replaying any clearance.
 a,b,p,req=setup(3,0);fail=function(s,_,index)return s=='destroy' or (s=='after' and index==p.Plots[3])end
 submit(req);assert(CanalSpan.Records(city)[tostring(a.index)].Restore)
 assert(CanalSpan.Reserved(city,b.index));fail=nil;reload();fire('LoadGameViewStateDone')
 assert(a.feature==3 and b.resource==3 and b.improvement==3 and b.damaged and not CanalSpan.Reserved(city,b.index))
 assert(a.district==-1 and b.district==-1 and next(CanalSpan.Records(city))==nil);cases=cases+1
end
print('CS_MATRIX_PASS',matrix,'endpoint combinations',recoveryMatrix,'conversion failure points')
print('CS_TESTS_PASS',cases,'geometry, obstruction, rollback, reload, native and multiplayer cases')
