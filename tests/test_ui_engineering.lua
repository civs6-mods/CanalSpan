local source='src/CanalSpan/'
local damaged,unmanaged,valid=true,false,true
local plan={Span=3,Anchor=10,Plots={10,11,12},Pillaged=true}
local foreign={Type='PROJECT_OTHER',Name='unchanged',Extra={x=1}}
Game={GetProperty=function()return {}end};GameConfiguration={IsAnyMultiplayer=function()return false end}
Locale={Lookup=function(k,...)return k..':'..table.concat({...},',')end}
Map={GetPlotByIndex=function(i)return {GetX=function()return i end,GetY=function()return 2 end}end,GetPlot=function(x)return {GetIndex=function()return x end}end}
local queue={CanProduce=function()return false end,HasBeenPlaced=function()return true end}
local city={GetBuildQueue=function()return queue end,GetDistricts=function()return {Members=function()
 local i=0;return function()i=i+1;if i>2 then return end;local index=i==1 and 10 or 20
 return i,{GetType=function()return 1 end,IsPillaged=function()return i==1 and damaged or unmanaged end,GetX=function()return index end,GetY=function()return 2 end}
 end end}end}
CanalSpan={CanPlan=function()return false end,Decode=function()end,Visit=function()return false end,Native=function()return {Index=1}end,
 EngineeringGroups=function()plan.Pillaged=damaged;return {one=plan}end,EngineeringValid=function()return valid end,
 RepairProject=function()return 'PROJECT_CS_REPAIR_3_S1'end}
function include(name)assert(loadfile(source..name..'.lua'))()end
include('CanalSpan_ProductionList')
local cases=0
for _,concise in ipairs({false,true})do
 for _,mode in ipairs({'damaged','healthy','mixed','invalid'})do
  damaged=mode~='healthy';unmanaged=mode=='mixed';valid=mode~='invalid'
  local native={Type='DISTRICT_CANAL',Hash=1,Repair=damaged,IsPillaged=damaged,Enable=true,Disabled=false}
  local project={Type='PROJECT_CS_REPAIR_3_S1',Name='cached',Enable=true,IsRepeatable=true}
  local unused={Type='PROJECT_CS_REPAIR_2_S2'}
  local data={City=city,[concise and 'Districts' or 'DistrictItems']={native},[concise and 'Projects' or 'ProjectItems']={project,unused,foreign}}
  local result=CanalSpan_FilterProductionData(data)
  local districts=result[concise and 'Districts' or 'DistrictItems'];local projects=result[concise and 'Projects' or 'ProjectItems']
  assert(#projects==(damaged and valid and 2 or 1));assert(projects[#projects]==foreign)
  if damaged and valid then assert(projects[1].Name:find('3,10,2',1,true) and not projects[1].IsRepeatable)end
  if mode=='damaged'then assert(#districts==0)
  elseif mode=='mixed'then assert(#districts==1 and (concise and not districts[1].Enable or not concise and districts[1].Disabled))
  else assert(#districts==1)end
  assert(project.Name=='cached' and project.IsRepeatable and native.Enable and not native.Disabled)
  assert(#data[concise and 'Projects' or 'ProjectItems']==3);cases=cases+1
 end
end
-- Independent routes never hide or disable the native canal repair row.
plan.DistrictType='DISTRICT_CS_LONG_CANAL_SEGMENT';damaged=true;unmanaged=true;valid=true
for _,concise in ipairs({false,true})do
 local native={Type='DISTRICT_CANAL',Hash=1,Repair=true,IsPillaged=true,Enable=true,Disabled=false}
 local hidden={Type='DISTRICT_CS_LONG_CANAL_SEGMENT',Hash=91,Repair=true}
 local data={City=city,[concise and 'Districts' or 'DistrictItems']={native,hidden},DistrictPurchases={hidden,native},ProjectItems={{Type='PROJECT_CS_REPAIR_3_S1'}}}
 local r=CanalSpan_FilterProductionData(data);local rows=r[concise and 'Districts' or 'DistrictItems']
 assert(#rows==1 and rows[1]==native and native.Enable and not native.Disabled)
 assert(#r.DistrictPurchases==1 and r.DistrictPurchases[1]==native);assert(#r.ProjectItems==1);cases=cases+1
end
print('CS_ENGINEERING_UI_PASS',cases,'stock/Concise projects, healthy hiding, native fallback, cache and foreign rows')
