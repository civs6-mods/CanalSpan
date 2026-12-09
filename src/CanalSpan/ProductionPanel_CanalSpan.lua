if CS_ProductionInstalled then return; end
include("CanalSpan_ProductionList");
local filter = CanalSpan_FilterProductionData;
local reading = false;
local function project(data, ...) return filter(data), ...; end
local function finish(ok, ...)
    reading = false;
    if not ok then error((...), 0); end
    if select("#", ...) == 0 then return; end
    return project(...);
end
local function adapt(provider)
    if type(provider) ~= "function" then return provider; end
    return function(...)
        if reading then return provider(...); end
        reading = true;
        return finish(pcall(provider, ...));
    end;
end
if type(GetData) == "function" or type(GetPanelData) == "function" or type(GetDataHelper) == "function" then
    GetData, GetPanelData, GetDataHelper = adapt(GetData), adapt(GetPanelData), adapt(GetDataHelper);
elseif type(View) == "function" then
    local baseView = View;
    function View(data, ...) return baseView(filter(data), ...); end
else
    print("[CanalSpan] Active ProductionPanel does not expose a supported data provider.");
    return;
end
CS_ProductionInstalled = true;
