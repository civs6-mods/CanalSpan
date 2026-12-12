-- Shared geometry. New completed extensions use an independent district type.
CanalSpan = {};
local C = CanalSpan;
C.Key = "CS_Extensions_v1";
function C.Native() return GameInfo.Districts.DISTRICT_CANAL; end
function C.Segment() return GameInfo.Districts.DISTRICT_CS_LONG_CANAL_SEGMENT; end
-- Pre-0.6 records used native districts. Keep their saved identities intact.
function C.EngineeringType(plan)
    return GameInfo.Districts[plan.DistrictType or "DISTRICT_CANAL"];
end
function C.Type(n,d) return GameInfo.Districts["DISTRICT_CS_CANAL_"..n.."_D"..d]; end
function C.Worksite() return GameInfo.Districts.DISTRICT_CS_WORKSITE_SEGMENT; end
function C.OwnWorksite(city,plan,index)
    local row=C.Worksite();local record=plan.Worksites and plan.Worksites[tostring(index)];
    local p=Map.GetPlotByIndex(index);local district=p and CityManager.GetDistrictAt(p);
    return row and record and C.Belongs(p,city) and p:GetDistrictType()==row.Index and district
        and (record.ID==nil or record.ID==district:GetID());
end
function C.Decode(value)
    local row=GameInfo.Districts[value];
    if row then local n,d=row.DistrictType:match("^DISTRICT_CS_CANAL_([23])_D([0-5])$");return tonumber(n),tonumber(d);end
end
function C.Belongs(p,city)
    local purchase=p and Cities.GetPlotPurchaseCity(p);
    return purchase and city and purchase:GetOwner()==city:GetOwner() and purchase:GetID()==city:GetID();
end
function C.Records(city) return city:GetProperty(C.Key) or {}; end
C.EngineeringKey="CS_Engineering_v1";
function C.EngineeringState()
    return Game.GetProperty(C.EngineeringKey) or {NextID=1,Groups={},Slots={}};
end
function C.EngineeringCity(plan)
    local player=Players[plan.Owner];local cities=player and player:GetCities();return cities and cities:FindID(plan.CityID);
end
function C.EngineeringValid(plan,city)
    if plan.Invalid or not city or city:GetOwner()~=plan.Owner or city:GetID()~=plan.CityID then return false;end
    local row=C.EngineeringType(plan);if not row then return false;end
    for i,index in ipairs(plan.Plots)do
        local p=Map.GetPlotByIndex(index);local d=p and CityManager.GetDistrictAt(p);
        if not C.Belongs(p,city) or p:GetDistrictType()~=row.Index or not d or not d:IsComplete()
            or d:GetID()~=plan.DistrictIDs[i] then return false;end
    end
    return true;
end
function C.EngineeringGroups(city)
    local groups={};for id,plan in pairs(C.EngineeringState().Groups)do
        if plan.Owner==city:GetOwner() and plan.CityID==city:GetID() then groups[id]=plan;end
    end;return groups;
end
function C.RepairProject(plan)return "PROJECT_CS_REPAIR_"..plan.Span.."_S"..plan.Slot;end
function C.RepairPermit(plan)return "BUILDING_CS_REPAIR_"..plan.Span.."_S"..plan.Slot;end
-- Only humans may plan a new extension. Existing records are deliberately
-- exempt: captured/legacy routes must still complete and retain their identity.
function C.CanPlan(city)
    local player=city and Players[city:GetOwner()];
    return player~=nil and player:IsHuman() and not GameConfiguration.IsAnyMultiplayer();
end
-- World Congress can accept EXECUTE_SCRIPT but refuse the following BUILD.
-- Its session object is UI-only. Gameplay exposes the blocking notification.
function C.CongressBlocked(city)
    local congress=Game.GetWorldCongress and Game.GetWorldCongress();
    if congress and congress:IsInSession() then return true;end
    local reason=EndTurnBlockingTypes and EndTurnBlockingTypes.ENDTURN_BLOCKING_WORLD_CONGRESS_SESSION;
    return reason and NotificationManager.GetFirstEndTurnBlocking(city:GetOwner())==reason;
end
function C.Entry()return GameInfo.Districts.DISTRICT_CS_LONG_CANAL;end
-- MaxPerPlayer=0 causes the UI cache to return the base Cost before placement.
-- Use the native canal's current quoted price for previews; the real worksite
-- queue remains authoritative, including modifiers that target district types.
function C.PreviewCost(city,span)
    return city:GetBuildQueue():GetDistrictCost(C.Native().Index)*span;
end
function C.PreviewTurns(city,span)
    -- The unplaced proxy also reports turns for its ungrown base cost.
    -- Scale the native quote instead; preserve the engine's unavailable sentinel.
    local turns=city:GetBuildQueue():GetTurnsLeft(C.Native().DistrictType);
    return type(turns)=="number" and turns>0 and turns*span or -1;
end
function C.Ready(city)
    local row=C.Native(); local player=Players[city:GetOwner()];
    return (not row.PrereqTech or player:GetTechs():HasTech(GameInfo.Technologies[row.PrereqTech].Index))
       and (not row.PrereqCivic or player:GetCulture():HasCivic(GameInfo.Civics[row.PrereqCivic].Index));
end
function C.Endpoint(p,city)
    if not p then return false;end
    if p:IsWater() then return p:GetOwner()==-1 or p:GetOwner()==city:GetOwner();end
    if p:GetOwner()~=city:GetOwner() then return false;end
    if p:IsCity() then return true;end
    local district=CityManager.GetDistrictAt(p);
    local kind=p:GetDistrictType();local segment=C.Segment();
    return (kind==C.Native().Index or (segment and kind==segment.Index))
        and district and district:IsComplete() and not district:IsPillaged();
end
local function hasTech(player,name)
    if not name then return true;end
    local tech=GameInfo.Technologies[name];
    return tech and player:GetTechs():HasTech(tech.Index);
end
local function bonusVisible(player,row)
    if not row or row.ResourceClassType~="RESOURCECLASS_BONUS" then return false;end
    -- IsResourceVisible is UI-only. Never put hidden resource names in the picker.
    local resources=player:GetResources();
    if resources.IsResourceVisible and not resources:IsResourceVisible(row.Hash) then return false;end
    if not hasTech(player,row.PrereqTech) then return false;end
    if not row.PrereqCivic then return true;end
    local civic=GameInfo.Civics[row.PrereqCivic];
    return civic and player:GetCulture():HasCivic(civic.Index);
end
-- Only a NEW route can propose removals. Existing worksites and automatic
-- recovery must never silently authorize a second round of clearing.
local function site(p,city,rootType,newType)
    if not C.Belongs(p,city) or p:IsWater() or p:IsMountain() or p:IsHills() or p:IsNaturalWonder()
      or Map.GetPlotDistance(p:GetX(),p:GetY(),city:GetX(),city:GetY())>3
      or p:IsCity() or p:GetWonderType()~=-1 then return false;end
    local district=p:GetDistrictType();
    if district~=-1 and district~=rootType then return false;end
    local terrain=GameInfo.Terrains[p:GetTerrainType()];local allowed=false;
    for row in GameInfo.District_ValidTerrains() do
        if row.DistrictType=="DISTRICT_CANAL" and terrain and row.TerrainType==terrain.TerrainType then allowed=true;break;end
    end
    if not allowed then return false;end
    local f,r,i=p:GetFeatureType(),p:GetResourceType(),p:GetImprovementType();
    if f==-1 and r==-1 and i==-1 then return true;end
    local player=Players[city:GetOwner()];
    if f~=-1 then
        local row=GameInfo.Features and GameInfo.Features[f];
        if not row or row.NaturalWonder then return false;end
        if row.Removable then
            if not newType or not hasTech(player,row.RemoveTech) then return false;end
        else
            -- e.g. Gathering Storm floodplains can remain under a district.
            local xp=GameInfo.Features_XP2 and GameInfo.Features_XP2[row.FeatureType];
            if not xp or not xp.ValidDistrictPlacement then return false;end
            f=-1;
        end
    end
    if newType and not p:CanHaveDistrict(newType,city:GetOwner(),city:GetID()) then return false;end
    if f==-1 and r==-1 and i==-1 then return true;end
    if not newType then return false;end
    if r~=-1 and not bonusVisible(player,GameInfo.Resources and GameInfo.Resources[r]) then return false;end
    if i~=-1 then
        local row=GameInfo.Improvements and GameInfo.Improvements[i];
        if not row or not row.Removable or row.BarbarianCamp or row.Goody or row.ImprovementOnRemove then return false;end
    end
    return true,{Index=p:GetIndex(),Feature=f,Resource=r,Improvement=i,
        Count=r~=-1 and p:GetResourceCount() or 0,Owner=i~=-1 and p:GetImprovementOwner() or -1,
        Pillaged=i~=-1 and p:IsImprovementPillaged() or false};
end
function C.Clear(p,city,rootType)
    return site(p,city,rootType,nil);
end
-- Bind the confirmation to exactly the contents previewed, in A-to-B order.
function C.ClearanceKey(changes)
    if not changes then return nil;end
    local parts={};
    for j,s in ipairs(changes)do
        parts[j]=table.concat({s.Index,s.Feature,s.Resource,s.Count,s.Improvement,s.Owner,s.Pillaged and 1 or 0},",");
    end
    return table.concat(parts,"|");
end
function C.StillMatches(city,s,newType)
    local valid,now=site(Map.GetPlotByIndex(s.Index),city,nil,newType);
    return valid and now and C.ClearanceKey({now})==C.ClearanceKey({s});
end
function C.HasWorksite(city,plan)
    local root=Map.GetPlotByIndex(plan.Anchor);local row=C.Type(plan.Span,plan.Direction);
    return row and C.Belongs(root,city) and root:GetDistrictType()==row.Index;
end
function C.Reserved(city,index,ignore)
    for key,plan in pairs(C.Records(city)) do
        if key~=ignore then
            if plan.Restore or plan.Conversion or C.HasWorksite(city,plan) then
                for _,i in ipairs(plan.Plots)do if i==index then return true;end end
            end
        end
    end
    return false;
end
function C.Find(city,anchor,n,d,existing)
    if not city or not anchor or type(n)~="number" or n%1~=0 or n<2 or n>3
      or type(d)~="number" or d%1~=0 or d<0 or d>5 or not C.Ready(city) then return;end
    if not existing and (not C.CanPlan(city) or C.CongressBlocked(city)) then return;end
    local row=C.Type(n,d);if not row then return;end
    local start=Map.GetAdjacentPlot(anchor:GetX(),anchor:GetY(),(d+3)%6);
    if not C.Endpoint(start,city) then return;end
    local plots={};local p=anchor;local key=tostring(anchor:GetIndex());local seen={[start:GetIndex()]=true};
    local changes;
    for j=1,n do
        local allowed=j==1 and existing and row.Index or nil;
        local record=existing and C.Records(city)[key];
        if j>1 and p and record and C.OwnWorksite(city,record,p:GetIndex()) then allowed=C.Worksite().Index;end
        if not p or seen[p:GetIndex()] then return;end
        local valid,change=site(p,city,allowed,not existing and row.Index or nil);
        if not valid or C.Reserved(city,p:GetIndex(),existing and key or nil) then return;end
        if change then
            changes=changes or {};change.Tile=j;changes[#changes+1]=change;
        end
        plots[j]=p:GetIndex();seen[p:GetIndex()]=true;p=Map.GetAdjacentPlot(p:GetX(),p:GetY(),d);
    end
    if not C.Endpoint(p,city) or seen[p:GetIndex()] then return;end
    return {Anchor=anchor:GetIndex(),Span=n,Direction=d,Plots=plots,Start=start:GetIndex(),Finish=p:GetIndex(),
        Clearance=changes,ClearanceKey=C.ClearanceKey(changes)};
end
function C.SameRoute(a,b)
    if not a or not b or a.Anchor~=b.Anchor or a.Span~=b.Span or a.Direction~=b.Direction
      or a.Start~=b.Start or a.Finish~=b.Finish or #a.Plots~=#b.Plots or a.ClearanceKey~=b.ClearanceKey then return false;end
    for i,index in ipairs(a.Plots)do if index~=b.Plots[i] then return false;end end
    return true;
end
function C.Visit(city,callback)
    if not C.CanPlan(city) or not C.Ready(city) or C.CongressBlocked(city) then return false;end
    local found=false;local seen={};
    for dx=-3,3 do for dy=-3,3 do
        local anchor=Map.GetPlot(city:GetX()+dx,city:GetY()+dy);
        if anchor and not seen[anchor:GetIndex()] then
            seen[anchor:GetIndex()]=true;
            for n=2,3 do for d=0,5 do
                local plan=C.Find(city,anchor,n,d,false);
                -- Reverse paths have identical cost and result; show just one.
                if plan and plan.Plots[1]<plan.Plots[n] then
                    found=true;if not callback then return true;end;callback(plan);
                end
            end end
        end
    end end
    return found;
end
