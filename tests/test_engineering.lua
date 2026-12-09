local source='src/CanalSpan/'
local state,plots,cities,events,fail,multi,nextID
local function clone(t)if type(t)~='table'then return t end;local r={};for k,v in pairs(t)do r[k]=clone(v)end;return r end
local function fire(name,...)for _,f in ipairs(events[name]or{})do f(...)end end
local function setup()
 state={};plots={};cities={};events={};fail=nil;multi=false;nextID=1
 Game={GetProperty=function(k)return clone(state[k])end,SetProperty=function(k,v)state[k]=clone(v)end}
 GameConfiguration={IsAnyMultiplayer=function()return multi end}
 GameInfo={Districts={DISTRICT_CANAL={Index=1,DistrictType='DISTRICT_CANAL'},DISTRICT_CS_LONG_CANAL_SEGMENT={Index=91,DistrictType='DISTRICT_CS_LONG_CANAL_SEGMENT'}},Buildings={},Projects={}}
 for n=1,3 do for s=1,36 do local index=n*100+s
  GameInfo.Buildings['BUILDING_CS_REPAIR_'..n..'_S'..s]={Index=index}
  local r={Index=index,ProjectType='PROJECT_CS_REPAIR_'..n..'_S'..s};GameInfo.Projects[r.ProjectType]=r;GameInfo.Projects[index]=r
 end end
 Map={GetPlotByIndex=function(i)return plots[i]end,GetPlot=function(x,y)return plots[x*100+y]end}
 Cities={GetPlotPurchaseCity=function(p)return p and cities[p.city]end}
 CityManager={GetDistrictAt=function(p)return p and p.district end}
 Players={};for owner=0,1 do local o=owner;Players[o]={GetCities=function()return {FindID=function(_,id)local c=cities[id];return c and c.owner==o and c end,Members=function()local k;return function()repeat k=next(cities,k);if not k then return end until cities[k].owner==o;return k,cities[k]end end}end}end
 for owner=0,1 do local o=owner;Players[o].GetDistricts=function()return {Members=function()local k;return function()repeat k=next(plots,k);if not k then return end until plots[k].owner==o and plots[k].district;return k,plots[k].district end end}end end
 local function bindEvents()Events=setmetatable({},{__index=function(t,k)local e={Add=function(f)events[k]=events[k]or{};table.insert(events[k],f)end};t[k]=e;return e end})end
 bindEvents()
 assert(loadfile(source..'CanalSpan_Common.lua'))();assert(loadfile(source..'CanalSpan_Engineering.lua'))()
end
local function makeCity(id,x,y,owner)
 local c={id=id,x=x,y=y,owner=owner or 0,props={},buildings={}}
 c.GetID=function(s)return s.id end;c.GetOwner=function(s)return s.owner end;c.GetX=function(s)return s.x end;c.GetY=function(s)return s.y end
 c.GetProperty=function(s,k)return clone(s.props[k])end;c.SetProperty=function(s,k,v)s.props[k]=clone(v)end
 c.pillagedBuildings={}
 c.GetBuildings=function(s)return {HasBuilding=function(_,i)return s.buildings[i]~=nil end,RemoveBuilding=function(_,i)s.buildings[i]=nil end,
 IsPillaged=function(_,i)return s.pillagedBuildings[i]==true end,SetPillaged=function(_,i,v)s.pillagedBuildings[i]=v end}end
 c.GetBuildQueue=function(s)return {CreateIncompleteBuilding=function(_,i,p,progress)assert(progress==100);s.buildings[i]=p end}end
 c.GetDistricts=function(s)return {Members=function()local k;return function()repeat k=next(plots,k);if not k then return end until plots[k].city==s.id and plots[k].district;return k,plots[k].district end end}end
 cities[id]=c;return c
end
local function makePlot(c,x,y)
 local p={index=x*100+y,x=x,y=y,city=c.id,owner=c.owner,kind=91};plots[p.index]=p
 p.GetIndex=function(s)return s.index end;p.GetX=function(s)return s.x end;p.GetY=function(s)return s.y end;p.GetOwner=function(s)return s.owner end;p.GetDistrictType=function(s)return s.kind end
 local d={id=nextID,damaged=false};nextID=nextID+1
 d.GetID=function(s)return s.id end;d.GetType=function()return p.kind end;d.GetX=function()return p.x end;d.GetY=function()return p.y end
 d.IsComplete=function()return true end;d.IsPillaged=function(s)return s.damaged end
 d.SetPillaged=function(s,v)
  if fail and fail('before',p.index,v)then error('injected flag failure')end
  s.damaged=v;fire('DistrictPillaged',p.owner,s.id,p.city,p.x,p.y)
  if fail and fail('after',p.index,v)then error('injected flag failure after mutation')end
 end
 p.district=d;return p
end
local function route(c,n,offset,d)
 local line={};for i=1,n do local p=makePlot(c,offset+i,2);line[#line+1]=p.index end
 return CanalSpan.RegisterEngineering(c,{Anchor=line[1],Plots=line,Direction=d or 0})
end
local function fresh(p)return CanalSpan.EngineeringState().Groups[p.ID]end
local function all(p,value)for _,i in ipairs(p.Plots)do assert(plots[i].district.damaged==value)end end
local function repair(c,p)fire('CityProjectCompleted',c.owner,c.id,GameInfo.Projects[CanalSpan.RepairProject(p)].Index)end
local count=0
-- Every nonempty initial damage mask, all lengths and six direction identities.
for n=1,3 do for direction=0,5 do for mask=1,2^n-1 do
 setup();local c=makeCity(7,0,0);makePlot(c,0,0);plots[0].kind=0
 local p=route(c,n,10,direction)
 for j,i in ipairs(p.Plots)do if math.floor(mask/2^(j-1))%2==1 then plots[i].district.damaged=true end end
 fire('LoadGameViewStateDone');all(p,true);assert(fresh(p).Pillaged)
 assert(c.buildings[GameInfo.Buildings[CanalSpan.RepairPermit(p)].Index])
 repair(c,p);all(p,false);assert(not fresh(p).Pillaged and not fresh(p).Pending)
 assert(not c.buildings[GameInfo.Buildings[CanalSpan.RepairPermit(p)].Index])
 repair(c,p);all(p,false);count=count+1
end end end
assert(count==66)
-- Pillage just one segment, including the former root, propagates immediately.
for n=2,3 do for segment=1,n do
 setup();local c=makeCity(7,0,0);makePlot(c,0,0);plots[0].kind=0;local p=route(c,n,10)
 plots[p.Plots[segment]].district:SetPillaged(true);all(p,true)
 plots[p.Plots[segment]].district:SetPillaged(false);all(p,false) -- a native repair also restores the entire object
 plots[p.Plots[segment]].district:SetPillaged(true);all(p,true)
 repair(c,p);all(p,false);count=count+1
end end
-- Two equal-length objects, another length and an old native single stay independent.
setup();local c=makeCity(7,0,0);makePlot(c,0,0);plots[0].kind=0
local a=route(c,3,10);local b=route(c,3,20);local short=route(c,2,30);local old=makePlot(c,41,2);old.kind=1
fire('LoadGameViewStateDone')
for _,p in pairs(CanalSpan.EngineeringGroups(c))do assert(p.Anchor~=old.index)end
old.district:SetPillaged(true)
for _,p in ipairs({a,b,short})do plots[p.Plots[1]].district:SetPillaged(true)end
repair(c,b);all(b,false);all(a,true);all(short,true);assert(old.district.damaged)
for _,p in pairs(CanalSpan.EngineeringGroups(c))do assert(p.Anchor~=old.index)end
old.district:SetPillaged(false);assert(not old.district.damaged);all(a,true);count=count+1
-- State survives a new Lua context and partial native flag failures recover.
for _,operation in ipairs({'damage','repair'})do for _,stage in ipairs({'before','after'})do for segment=1,3 do
 setup();local c=makeCity(7,0,0);makePlot(c,0,0);plots[0].kind=0;local p=route(c,3,10)
 if operation=='repair'then plots[p.Plots[1]].district:SetPillaged(true)end
 local injected=false;fail=function(s,index,v)if not injected and s==stage and index==p.Plots[segment] and v==(operation=='damage')then injected=true;return true end end
 if operation=='damage'then
  -- The trigger is a real native damage event; fail only inside sibling sync.
  plots[p.Plots[3]].district.damaged=true;fire('DistrictPillaged',0,plots[p.Plots[3]].district.id,7,plots[p.Plots[3]].x,2)
  -- Segment 3 is already set, so exercise it as a first/second trigger instead.
  if not injected and segment==3 then plots[p.Plots[3]].district.damaged=false;plots[p.Plots[1]].district.damaged=true;fire('LoadGameViewStateDone')end
 else repair(c,p)end
 assert(injected);assert(fresh(p).Pending)
 fail=nil;events={};Events=setmetatable({},{__index=function(t,k)local e={Add=function(f)events[k]=events[k]or{};table.insert(events[k],f)end};t[k]=e;return e end})
 assert(loadfile(source..'CanalSpan_Common.lua'))();assert(loadfile(source..'CanalSpan_Engineering.lua'))();fire('LoadGameViewStateDone')
 all(p,operation=='damage');assert(not fresh(p).Pending);count=count+1
end end end
-- Removal and same-position replacement cannot be touched by a stale repair.
setup();c=makeCity(7,0,0);makePlot(c,0,0);plots[0].kind=0;a=route(c,3,10);b=route(c,3,20)
plots[a.Plots[1]].district:SetPillaged(true);local gone=plots[a.Plots[2]];local oldID=gone.district.id;gone.district=nil;gone.kind=-1
fire('DistrictRemovedFromMap',0,oldID,7,gone.x,gone.y)
local replacement=makePlot(c,gone.x,gone.y);replacement.district.damaged=true
repair(c,a);assert(replacement.district.damaged);all(b,false);assert(fresh(a).Invalid);count=count+1
-- Capture keeps the same engineering identity and cannot revive a destroyed group.
local oldSlot=b.Slot;c.owner=1;c.id=8;cities[7]=nil;cities[8]=c
for _,p in pairs(plots)do p.city=8;p.owner=1 end
fire('CityTransfered',1,8);assert(fresh(b).Owner==1 and fresh(b).CityID==8 and fresh(b).Slot==oldSlot)
assert(fresh(a).Invalid)
plots[b.Plots[2]].district:SetPillaged(true);all(b,true)
local permit=GameInfo.Buildings[CanalSpan.RepairPermit(b)].Index
c.pillagedBuildings[permit]=true
fire('CityTransfered',1,8)
assert(not c.pillagedBuildings[permit]);all(b,true);count=count+1
fire('CityProjectCompleted',0,7,GameInfo.Projects[CanalSpan.RepairProject(b)].Index);all(b,true)
repair(c,fresh(b));all(b,false);count=count+1
-- Multiplayer guard and read-only identity checks never repair foreign tiles.
setup();c=makeCity(7,0,0);makePlot(c,0,0);plots[0].kind=0;a=route(c,3,10)
multi=true;plots[a.Plots[1]].district.damaged=true;fire('LoadGameViewStateDone');assert(not plots[a.Plots[2]].district.damaged);multi=false
plots[a.Plots[2]].owner=1;plots[a.Plots[2]].city=99;repair(c,a);assert(plots[a.Plots[1]].district.damaged);count=count+1
-- Old completed routes retain native identities without converting ordinary canals.
setup();c=makeCity(7,0,0);makePlot(c,0,0);plots[0].kind=0;a=route(c,3,10)
local saved=CanalSpan.EngineeringState();saved.Groups[a.ID].DistrictType=nil
for _,i in ipairs(a.Plots)do plots[i].kind=1 end
Game.SetProperty(CanalSpan.EngineeringKey,saved)
local old=makePlot(c,41,2);old.kind=1;old.district:SetPillaged(true)
fire('LoadGameViewStateDone');assert(CanalSpan.EngineeringValid(fresh(a),c))
plots[a.Plots[2]].district:SetPillaged(true);all(a,true);repair(c,a);all(a,false);assert(old.district.damaged)
for _,i in ipairs(a.Plots)do assert(plots[i].kind==1)end;count=count+1
-- Same IDs with the wrong district type must not be adopted or repaired.
setup();c=makeCity(7,0,0);makePlot(c,0,0);plots[0].kind=0;a=route(c,3,10)
plots[a.Plots[2]].kind=1;plots[a.Plots[2]].district:SetPillaged(true)
assert(not CanalSpan.EngineeringValid(fresh(a),c));assert(not plots[a.Plots[1]].district.damaged)
repair(c,a);assert(plots[a.Plots[2]].district.damaged);count=count+1
print('CS_ENGINEERING_PASS',count,'damage masks, immediate propagation, one-project repairs, isolated objects, reload failures, replacement, transfer, multiplayer')
