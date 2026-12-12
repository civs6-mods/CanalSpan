if CS_WorldInputInstalled then return; end
if type(ConfirmPlaceDistrict) ~= "function" or type(RealizePlotArtForDistrictPlacement) ~= "function"
    or type(RealizeCurrentPlaceDistrictOrWonderPlot) ~= "function" or type(SetInsertModeParams) ~= "function"
    or type(ExitPlacementMode) ~= "function" then
    print("[CanalSpan] Active WorldInput does not expose the required placement functions.");
    return;
end
CS_WorldInputInstalled = true;
if not CanalSpan then include("CanalSpan_Common"); end
local C=CanalSpan;
local baseArt,baseHover,baseConfirm=RealizePlotArtForDistrictPlacement,RealizeCurrentPlaceDistrictOrWonderPlot,ConfirmPlaceDistrict;
local layer=UILens.CreateLensLayerHash("Districts");
local choices,focused={},{};
local owner,cityID,hover;
local locked=false;
local function selection()
    if GameConfiguration.IsAnyMultiplayer() then return;end
    local yield=UI.GetInterfaceModeParameter(CityCommandTypes.PARAM_YIELD_TYPE);
    if yield==YieldTypes.GOLD or yield==YieldTypes.FAITH then return;end
    local row=GameInfo.Districts[UI.GetInterfaceModeParameter(CityOperationTypes.PARAM_DISTRICT_TYPE)];
    if row and row.DistrictType=="DISTRICT_CS_LONG_CANAL" then
        local city=UI.GetHeadSelectedCity();if C.CanPlan(city)then return city;end
    end
end
local function clear()
    for _,index in ipairs(focused)do UILens.UnFocusHex(layer,index,"Placement_Valid");end
    focused={};LuaEvents.CanalSpan_ShowPlacementEnds(nil);
end
local function highlight(plan)
    clear();if not plan then return;end
    for _,index in ipairs(plan.Plots)do
        UILens.SetAdjacencyBonusDistict(index,"Placement_Valid",{});
        UILens.FocusHex(layer,index,"Placement_Valid");focused[#focused+1]=index;
    end
    LuaEvents.CanalSpan_ShowPlacementEnds(plan);
end
local function params(plan)
    local p=Map.GetPlotByIndex(plan.Anchor);
    local row=plan.Native and C.Native() or C.Type(plan.Span,plan.Direction);
    local result={[CityOperationTypes.PARAM_X]=p:GetX(),[CityOperationTypes.PARAM_Y]=p:GetY(),[CityOperationTypes.PARAM_DISTRICT_TYPE]=row.Hash};
    SetInsertModeParams(result);return result;
end
local function release() locked=false;clear();hover=nil;end
function RealizePlotArtForDistrictPlacement(...)
    local city=selection();if not city then return baseArt(...);end
    if locked then return;end
    clear();baseArt(...);choices={};owner=city:GetOwner();cityID=city:GetID();hover=nil;
    C.Visit(city,function(plan)
        for _,index in ipairs(plan.Plots)do
            choices[index]=choices[index] or {};table.insert(choices[index],plan);
            UILens.SetAdjacencyBonusDistict(index,"Placement_Valid",{});
        end
    end);
    LuaEvents.StrategicView_MapPlacement_ClearDistrictPlacementShadowHexes();
end
function RealizeCurrentPlaceDistrictOrWonderPlot(...)
    local city=selection();
    if not city or UI.GetInterfaceMode()~=InterfaceModeTypes.DISTRICT_PLACEMENT then return baseHover(...);end
    if locked then return;end
    if owner~=city:GetOwner() or cityID~=city:GetID() then RealizePlotArtForDistrictPlacement();end
    local index=UI.GetCursorPlotID();if hover==index then return;end;hover=index;
    local plans=choices[index];
    if plans and #plans==1 then highlight(plans[1]);else clear();end
    if not plans then baseHover(...);end
end
local function currentCity(city)
    local selected=selection();
    return UI.GetInterfaceMode()==InterfaceModeTypes.DISTRICT_PLACEMENT and selected and selected:GetOwner()==city:GetOwner() and selected:GetID()==city:GetID();
end
local function submit(city,plan,confirmed)
    if not currentCity(city) then return false,Locale.Lookup("LOC_CS_SELECTION_CHANGED");end
    local fresh=C.Find(city,Map.GetPlotByIndex(plan.Anchor),plan.Span,plan.Direction,false);
    if not fresh or not C.SameRoute(fresh,plan) or fresh.ClearanceKey~=confirmed then
        return false,Locale.Lookup("LOC_CS_ROUTE_CHANGED");
    end
    local operation=params(fresh);
    -- Same-player operations are processed in submission order. The gameplay
    -- handler validates ownership, human control, turn and the entire route.
    -- A rejected start leaves no root, so the native BUILD is also rejected.
    UI.RequestPlayerOperation(city:GetOwner(),PlayerOperations.EXECUTE_SCRIPT,
        {OnStart="CanalSpan_StartRoute",City=city:GetID(),Anchor=fresh.Anchor,Span=fresh.Span,
         Direction=fresh.Direction,ConfirmedClearance=confirmed});
    CityManager.RequestOperation(city,CityOperationTypes.BUILD,operation);
    release();ExitPlacementMode();return true;
end
function ConfirmPlaceDistrict(...)
    local city=selection();if not city then return baseConfirm(...);end
    if locked then return;end
    RealizePlotArtForDistrictPlacement();
    local index=UI.GetCursorPlotID();if not Map.IsPlot(index) then return;end
    local plans={};
    for _,plan in ipairs(choices[index] or {})do plans[#plans+1]=plan;end
    if #plans==0 then return baseConfirm(...);end
    table.sort(plans,function(a,b)
        if a.Span~=b.Span then return a.Span<b.Span;end
        if a.Direction~=b.Direction then return a.Direction<b.Direction;end
        return a.Anchor<b.Anchor;
    end);
    locked=true;clear();UILens.ClearLayerHexes(layer);
    LuaEvents.CanalSpan_OpenPlacementPicker(city,plans,highlight,function(plan,confirmed)return submit(city,plan,confirmed);end,
        function()release();if currentCity(city) then RealizePlotArtForDistrictPlacement();end end,
        function()release();ExitPlacementMode(true);end);
end
Events.InterfaceModeChanged.Add(function(old,new)
    if old==InterfaceModeTypes.DISTRICT_PLACEMENT and new~=old then release();choices={};owner=nil;cityID=nil;LuaEvents.CanalSpan_HidePlacementPicker();end
end);
Events.CitySelectionChanged.Add(function()
    if locked then
        local city=selection();
        if not city or city:GetOwner()~=owner or city:GetID()~=cityID then release();LuaEvents.CanalSpan_HidePlacementPicker();end
    end
end);
print("[CanalSpan] 0.5.0 long-canal placement attached");
