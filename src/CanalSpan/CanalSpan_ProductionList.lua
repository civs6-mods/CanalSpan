if CanalSpan_FilterProductionData then return; end
if not CanalSpan then include("CanalSpan_Common"); end
local C = CanalSpan;

local function copy(source)
    local result = {};
    for key, value in pairs(source) do result[key] = value; end
    return result;
end
-- Leave unfamiliar dictionaries/proxies intact rather than discarding metadata.
local function isList(items)
    if type(items) ~= "table" or getmetatable(items) then return false; end
    local size, count = #items, 0;
    for key in pairs(items) do
        if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > size then return false; end
        count = count + 1;
    end
    return count == size;
end
local function itemType(item)
    if type(item) ~= "table" or getmetatable(item) or type(item.Type) ~= "string" then return; end
    return item.Type;
end
local function appendTip(tip, key)
    local extra = Locale.Lookup(key);
    tip = type(tip) == "string" and tip or "";
    if tip:find(extra, 1, true) then return tip; end
    return (tip ~= "" and tip .. "[NEWLINE][NEWLINE]" or "") .. extra;
end
local function filterDistricts(city,queue,items,combined,canExtend)
    if not isList(items) then return items;end
    local visible,changed={},false;
    for _,original in ipairs(items)do
        local item=original;local name=itemType(item);local keep=true;
        if name=="DISTRICT_CS_WORKSITE_SEGMENT" or name=="DISTRICT_CS_LONG_CANAL" or name=="DISTRICT_CS_LONG_CANAL_SEGMENT" then keep=false;
        elseif name and type(item.Hash)=="number" and C.Decode(name)then
            keep=queue:HasBeenPlaced(item.Hash);
            if keep then
                item=copy(item);local tip=combined and "BasicTT" or "ToolTip";
                item[tip]=appendTip(item[tip],"LOC_CS_RESUME_HELP");
                if combined then item.GoldUnlock=false;item.GoldEnable=false;item.FaithUnlock=false;item.FaithEnable=false;end
            end
        end
        if keep then visible[#visible+1]=item;end
        if not keep or item~=original then changed=true;end
    end
    -- Append one independent entry. In particular, never alter the original
    -- canal's disabled state, tooltip, purchases or placement command.
    if C.CanPlan(city) and C.Ready(city) then
        local row=C.Entry();local enabled=canExtend();
        local tip=Locale.Lookup("LOC_CS_LONG_CANAL_HELP");
        local reason=enabled and "" or Locale.Lookup(C.CongressBlocked(city) and "LOC_CS_CONGRESS" or "LOC_CS_NO_ROUTE");
        local cost=C.PreviewCost(city,2);local turns=C.PreviewTurns(city,2);
        visible[#visible+1]={Type=row.DistrictType,Name=row.Name,Hash=row.Hash,Kind="KIND_DISTRICT",
            IsDistrict=true,RequiresPlacement=true,OnePerCity=false,BasicType=row.DistrictType,Buildings={},Turns=turns,
            ToolTip=tip..(enabled and "" or "[NEWLINE]"..reason),BasicTT=tip,ReasonTT=reason,
            Disabled=not enabled,Enable=enabled,GoldUnlock=false,GoldEnable=false,FaithUnlock=false,FaithEnable=false,
            Cost=cost,CostTT=tostring(cost).." [ICON_Production]",TurnsLeft=turns,Progress=0,
            Repair=false,IsPillaged=false,Contaminated=false,ContaminatedTurns=0,HasBeenBuilt=false,IsComplete=false};
        changed=true;
    end
    return changed and visible or items;
end
local function filterPurchases(items)
    if not isList(items) then return items; end
    local visible = {};
    for _, item in ipairs(items) do
        local name = itemType(item);
        if name~="DISTRICT_CS_WORKSITE_SEGMENT" and name~="DISTRICT_CS_LONG_CANAL" and name~="DISTRICT_CS_LONG_CANAL_SEGMENT" and not (name and C.Decode(name)) then visible[#visible + 1] = item; end
    end
    return #visible ~= #items and visible or items;
end
local function engineeringRepairs(city,standard,combined,projects)
    if not Game or type(Game.GetProperty)~="function" or not C.EngineeringGroups then return standard,combined,projects;end
    local repairs,covered={},{};local any=false;local legacy=false;
    for _,plan in pairs(C.EngineeringGroups(city))do
        if C.EngineeringValid(plan,city)then
            local native=not plan.DistrictType or plan.DistrictType=="DISTRICT_CANAL";
            if native then legacy=true;for _,index in ipairs(plan.Plots)do covered[index]=true end end
            if plan.Pillaged and not plan.Pending then repairs[C.RepairProject(plan)]=plan;if native then any=true end end
        end
    end
    local unmanaged=false;
    for _,d in city:GetDistricts():Members()do
        if d:GetType()==C.Native().Index and d:IsPillaged() and not covered[Map.GetPlot(d:GetX(),d:GetY()):GetIndex()]then unmanaged=true;end
    end
    local function districts(items,concise)
        if not legacy or not isList(items)then return items;end
        local result,changed={},false;
        for _,item in ipairs(items)do
            if itemType(item)=="DISTRICT_CANAL" and (item.Repair or item.IsPillaged)then
                changed=true;
                if unmanaged then
                    local row=copy(item);
                    -- An integrity-broken old object can use native repair only
                    -- after managed objects, so native ordering cannot charge
                    -- for a grouped tile which the gameplay layer re-damages.
                    if any then
                        if concise then row.Enable=false;row.ReasonTT=Locale.Lookup("LOC_CS_REPAIR_UNMANAGED_WAIT");
                        else row.Disabled=true;row.ToolTip=appendTip(row.ToolTip,"LOC_CS_REPAIR_UNMANAGED_WAIT");end
                    end
                    result[#result+1]=row;
                end
            else result[#result+1]=item;end
        end
        return changed and result or items;
    end
    local filtered=projects;
    if isList(projects)then
        filtered={};local changed=false;
        for _,item in ipairs(projects)do
            local name=itemType(item);
            if name and name:match("^PROJECT_CS_REPAIR_")then
                changed=true;local plan=repairs[name];
                if plan then
                    local row=copy(item);local p=Map.GetPlotByIndex(plan.Anchor);
                    row.Name=Locale.Lookup("LOC_CS_REPAIR_POSITION",plan.Span,p:GetX(),p:GetY());
                    row.ToolTip=row.Name.."[NEWLINE]"..Locale.Lookup("LOC_CS_REPAIR_DESCRIPTION");
                    row.BasicTT=row.ToolTip;row.IsRepeatable=false;filtered[#filtered+1]=row;
                end
            else filtered[#filtered+1]=item;end
        end
        if not changed then filtered=projects;end
    end
    return districts(standard,false),districts(combined,true),filtered;
end
function CanalSpan_FilterProductionData(data)
    if GameConfiguration.IsAnyMultiplayer() or type(data) ~= "table" or getmetatable(data) then return data; end
    local city = data.City;
    if (type(city) ~= "table" and type(city) ~= "userdata") or type(city.GetBuildQueue) ~= "function" then return data; end
    local queue = city:GetBuildQueue();
    if not queue or type(queue.CanProduce) ~= "function" or type(queue.HasBeenPlaced) ~= "function" then return data; end
    local checked, extension = false, false;
    local function canExtend()
        if not checked then extension = C.Visit(city); checked = true; end
        return extension;
    end
    local standard = filterDistricts(city, queue, data.DistrictItems, false, canExtend);
    local combined = filterDistricts(city, queue, data.Districts, true, canExtend);
    local purchases = filterPurchases(data.DistrictPurchases);
    local projects;
    standard,combined,projects=engineeringRepairs(city,standard,combined,data.ProjectItems);
    local conciseProjects;
    if data.Projects~=nil then local a,b;a,b,conciseProjects=engineeringRepairs(city,standard,combined,data.Projects);end
    if standard == data.DistrictItems and combined == data.Districts and purchases == data.DistrictPurchases
        and projects==data.ProjectItems and conciseProjects==data.Projects then return data; end
    local result = copy(data);
    result.DistrictItems, result.Districts, result.DistrictPurchases = standard, combined, purchases;
    result.ProjectItems,result.Projects=projects,conciseProjects;
    return result;
end
