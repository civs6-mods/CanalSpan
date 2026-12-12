-- Keep endpoint previews available after PopModal, with normal map input free.
local source='src/CanalSpan/'
local function control()
 return {hidden=false,text='',SetHide=function(s,v)s.hidden=v end,IsHidden=function(s)return s.hidden end,
 SetText=function(s,v)s.text=v end,GetText=function(s)return s.text end,
 SetWorldPositionVal=function()end,GetSizeY=function()return 60 end,SetSizeY=function()end,
 SetOffsetY=function()end,SetDisabled=function()end,SetSelected=function()end,
 RegisterCallback=function()end,CalculateSize=function()end,ReprocessAnchoring=function()end,CalculateInternalSize=function()end}
end
Controls=setmetatable({},{__index=function(t,k)local v=control();t[k]=v;return v end})
local managers={}
InstanceManager={new=function(_,kind)
 local m={rows={},ResetInstances=function(s)s.rows={}end,GetInstance=function(s)
  local r={Anchor=control(),Label=control(),Button=control()};s.rows[#s.rows+1]=r;return r
 end};managers[kind]=m;return m
end}
local records={a={Span=3,Plots={10,11,12}}}
local city={GetOwner=function()return 0 end,GetID=function()return 5 end}
Players={[0]={GetCities=function()return {Members=function()local done;return function()if not done then done=true;return 5,city end end end}end}}
Game={GetLocalPlayer=function()return 0 end};GameConfiguration={IsAnyMultiplayer=function()return false end}
CanalSpan={Records=function()return records end,HasWorksite=function()return true end}
function include(name)assert(name=='InstanceManager' or name=='CanalSpan_Common')end
local function event()return {Add=function(s)end,Remove=function()end}end
Events=setmetatable({},{__index=function(t,k)local e={Add=function(f)t[k].callback=f end,Remove=function()end};t[k]=e;return e end})
LuaEvents=setmetatable({},{__index=function(t,k)local e={Add=function(f)t[k].callback=f end,Remove=function()end};t[k]=e;return e end})
UI={GridToWorld=function(x,y)return x,y,0 end,GetHeadSelectedCity=function()return city end}
Map={GetPlotByIndex=function(i)return {GetX=function()return i end,GetY=function()return 0 end}end}
Locale={Lookup=function(x)return x end};Mouse={eMouseEnter=1,eLClick=2};MouseEvents={RButtonUp=1};KeyEvents={KeyUp=2};Keys={VK_ESCAPE=27}
InterfaceModeTypes={DISTRICT_PLACEMENT=1,SELECTION=2}
ContextPtr={hidden=true,SetHide=function(s,v)s.hidden=v end,SetInputHandler=function(_,f)ContextPtr.input=f end,
 SetShutdown=function(_,f)ContextPtr.shutdown=f end}
UIManager={PopModal=function(_,c)c.hidden=true end,PushModal=function(_,c)c.hidden=false end}
assert(loadfile(source..'CanalSpan_PlacementPicker.lua'))()
assert(not ContextPtr.hidden and Controls.PickerRoot.hidden,'endpoint context available without modal')
assert(ContextPtr.input(999,0)==false,'passive overlay does not consume normal input')
-- A modal session with no selectable choices exercises lifecycle without game UI.
city.GetBuildQueue=function()return {}end
-- Use a native choice with a minimal queue and native endpoint-free text.
city.GetBuildQueue=function()return {GetDistrictCost=function()return 100 end,GetTurnsLeft=function()return 2 end}end
CanalSpan.Native=function()return {Index=1,DistrictType='DISTRICT_CANAL'}end
CanalSpan.PreviewCost=function(_,span)return 100*span end
CanalSpan.PreviewTurns=function(_,span)return 2*span end
local previewed=0
LuaEvents.CanalSpan_OpenPlacementPicker.callback(city,{{Native=true,Span=1}},function()previewed=previewed+1 end,function()return true end,function()end,function()end)
assert(not Controls.PickerRoot.hidden and previewed==1)
BuildRoute()
assert(not ContextPtr.hidden and Controls.PickerRoot.hidden,'PopModal preserves endpoint context without input blocker')
assert(ContextPtr.input(999,0)==false)
-- Switching routes replaces the entire warning. Cancelling cannot transmit consent.
GameInfo={Features={[3]={Name='forest'}},Resources={[4]={Name='soybean'}},Improvements={[5]={Name='farm'}}}
Map.GetPlotByIndex=function(i)return {GetX=function()return i end,GetY=function()return 0 end,
 IsCity=function()return false end,GetDistrictType=function()return -1 end}end
Locale.Lookup=function(k,...)return table.concat({k,...},' ')end
local clean={Span=2,Direction=1,Start=9,Finish=12}
local dirty={Span=3,Direction=1,Start=9,Finish=13,ClearanceKey='approved tiles',
 Clearance={{Tile=1,Feature=3,Resource=-1,Improvement=-1},{Tile=3,Feature=-1,Resource=4,Improvement=5}}}
local sent,cancelled=0,0
local function open(choices)
 LuaEvents.CanalSpan_OpenPlacementPicker.callback(city,choices,function()end,function(p,consent)
  assert(p==dirty and consent==dirty.ClearanceKey);sent=sent+1;return true
 end,function()cancelled=cancelled+1 end,function()end)
end
open({dirty,clean});BuildRoute();assert(sent==0)
SelectRoute(1);assert(Controls.Feedback.text:find('LOC_CS_CLEAR_TILE 1 forest',1,true))
assert(Controls.Feedback.text:find('LOC_CS_CLEAR_TILE 3 soybean / farm',1,true))
assert(Controls.Build.text=='LOC_CS_CLEAR_BUILD')
SelectRoute(2);assert(Controls.Feedback.text=='' and Controls.Build.text=='LOC_CS_BUILD')
SelectRoute(1);ContextPtr.input(KeyEvents.KeyUp,Keys.VK_ESCAPE);assert(cancelled==1 and sent==0)
open({dirty});assert(Controls.Build.text=='LOC_CS_CLEAR_BUILD');BuildRoute();assert(sent==1 and Controls.PickerRoot.hidden)
print('CS_PICKER_PASS',8,'visibility, input, modal lifecycle, clearance summary, switching, cancel, consent')
