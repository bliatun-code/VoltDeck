-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 bliatun-code and VoltDeck contributors.
-- VoltDeck: theme-aware full-screen telemetry for FrSky Ethos / X20RS.
-- Configure one full-screen zone in Ethos. Scalar settings are saved per model.
-- Artwork is drawn natively. Model images and optional alert audio are user-selected.

-- SPDX-License-Identifier: MIT
-- Release form-owned upvalues without retargeting retained native setters.
local FormLifecycle = {}
function FormLifecycle.release(owner)
    if type(owner) ~= "table" then return end
    local releases = owner._deckFormReleases
    owner._deckFormReleases, owner._deckFormModel = nil, nil
    if releases then
        for index = 1, #releases do releases[index](); releases[index] = nil end
    end
end
function FormLifecycle.begin(owner, model, release)
    owner._deckFormModel, owner._deckFormReleases = model, {release}
end
function FormLifecycle.attach(owner, release)
    local releases = owner._deckFormReleases
    if releases then releases[#releases + 1] = release end
end
function FormLifecycle.modelChanged(owner, model)
    if owner._deckFormReleases and owner._deckFormModel ~= model then FormLifecycle.release(owner) end
end
function FormLifecycle.current(owner, generation, model, identity, valid)
    if not valid(owner) or not owner._deckFormReleases or owner.configGeneration ~= generation then return false end
    -- The active model cannot change inside the synchronous configure() build.
    -- Skip the native identity lookup there; later field callbacks check it fully.
    if owner._deckFormBuilding then return owner._deckFormModel == model end
    local actual = identity()
    return valid(owner) and owner._deckFormReleases ~= nil and owner.configGeneration == generation
        and owner._deckFormModel == model and actual == model
end
-- Model captured by the form under construction, else the caller's lookup.
function FormLifecycle.buildModel(owner, identity)
    if owner._deckFormBuilding and owner._deckFormReleases then return owner._deckFormModel end
    return identity()
end
-- ETHOS can keep menu and dialog functions after they close. Under the small loader
-- they become relays that let go of this file when it is released. Menu rows reuse
-- one relay per position; each dialog button gets its own and closes once released.
function FormLifecycle.relay(list, menu)
    local relay = FormLifecycle.loader and FormLifecycle.loader.relay
    if type(relay) == "function" and type(list) == "table" then
        for index, item in ipairs(list) do
            if menu then item[2] = relay(item[2], nil, index)
            else item.action = relay(item.action, true) end
        end
    end
    return list
end
function FormLifecycle.openDialog(options)
    FormLifecycle.relay(options.buttons)
    return form.openDialog(options)
end
-- A full-width text row on the same height as the native labels. A fixed height
-- cut off the lower part of letters such as g and p. Measured once per form.
local textY, textW, textH
function FormLifecycle.text(panel, message)
    local line = form.addLine("", panel)
    if not textY then
        local ok, slots = pcall(form.getFieldSlots, line, {0})
        local slot = ok and type(slots) == "table" and slots[1]
        if slot then textY, textW, textH = slot.y, slot.x + slot.w - 20, slot.h
        else textY, textW, textH = 0, 720, 30 end
    end
    return form.addStaticText(line, {x = 0, y = textY, w = textW, h = textH}, message)
end
function FormLifecycle.configure(owner, build, valid)
    if not valid(owner) then return end
    FormLifecycle.release(owner)
    local outer = owner._deckFormBuilding
    owner._deckFormBuilding, textY = true, nil
    local ok, problem = pcall(build, owner)
    owner._deckFormBuilding = outer
    if not ok then FormLifecycle.release(owner); error(problem, 0) end
end
-- SPDX-License-Identifier: MIT
-- Keep unresolved stored references distinct from an explicit user selection of None.
-- No lookup by a display label and no shared routing between widget instances.
local SourcePersistence = {}
function SourcePersistence.decode(raw, restore)
    local values, retained = {}, {}
    for key, value in pairs(raw) do
        local source = restore(value)
        values[key] = source
        if source == nil and value ~= nil and value ~= false and value ~= "" then
            retained[key] = value
        end
    end
    return values, retained
end
function SourcePersistence.value(owner, key, source, model)
    if source ~= nil and source ~= false then return source end
    if owner.sourceReadModel == model and owner.sourceFallback then
        local retained = owner.sourceFallback[key]
        if retained ~= nil then return retained end
    end
    return nil
end
function SourcePersistence.selected(owner, key)
    if owner.sourceFallback then owner.sourceFallback[key] = nil end
end
function SourcePersistence.notice(owner)
    return owner.sourceFallback and next(owner.sourceFallback) ~= nil
        and "Unavailable source selections retained. Reselect to change." or nil
end
-- SPDX-License-Identifier: MIT
-- One page for every telemetry source. Each source has one field here and none
-- elsewhere. A field always edits the widget's own link.
local SensorSetup = {}

local function readInfo(source)
    return source:name(), source:unit(), source:member(), source:options(), source:category()
end

local function sensorInfo(source)
    if type(source)~="userdata" and type(source)~="table" then return end
    local ok,name,unit,member,options,category=pcall(readInfo,source)
    if not ok or type(name)~="string" or name=="" or name=="---" or type(member)~="number"
        or category==nil or category==CATEGORY_NONE then return end
    return {source=source,name=name,unit=unit,member=member,options=options,category=category}
end

local function same(a,b)
    return a and b and a.member==b.member and a.options==b.options and a.name==b.name and a.unit==b.unit and a.category==b.category
end

-- Every telemetry sensor by member and by unit. ETHOS stops a press that runs too
-- many Lua instructions, and a model can have 100 sensors. Keep each loop short.
local function catalog()
    local ok, sources = pcall(system.getSources, CATEGORY_TELEMETRY_SENSOR)
    if not ok or type(sources)~="table" or #sources>128 then return end
    local byMember,byUnit,index,last={},{},0,#sources
    local function read()
        local list,kind=sources,CATEGORY_TELEMETRY_SENSOR
        while index<last do
            index=index+1
            local source=list[index]
            local name,unit,member=source:name(),source:unit(),source:member()
            if name~="" and name~="---" and member and source:category()==kind then
                local info={source=source,name=name,unit=unit,member=member,options=source:options(),category=kind,
                    tag=name:lower():gsub("[^%w]","")}
                byMember[member]=info
                if unit~=nil then
                    local bucket=byUnit[unit]
                    if bucket then bucket[#bucket+1]=info else byUnit[unit]={info} end
                end
            end
        end
    end
    -- An unreadable sensor ends the run. The next one goes on after it.
    for _=1,last do if pcall(read) then break end end
    return byMember,byUnit
end

local function oneOf(unit,a,b,c,d)
    return unit~=nil and (unit==a or unit==b or unit==c or unit==d)
end

local roleUnits={}
local function units(roles,...)
    local set={}
    for index=1,select("#",...) do
        local unit=select(index,...)
        if unit~=nil then set[#set+1]=unit end
    end
    for _,role in ipairs(roles) do roleUnits[role]=set end
end
units({"pack","rx1","rx2"},UNIT_VOLT,UNIT_MILLIVOLT)
units({"current","rxcurrent"},UNIT_AMPERE,UNIT_MILLIAMPERE)
units({"used","rxused"},UNIT_MILLIAMPERE_HOUR,UNIT_AMPERE_HOUR)
units({"rpm"},UNIT_RPM)
units({"rf"},UNIT_DB,UNIT_PERCENT)
units({"flow"},UNIT_MILLILITER_PER_MINUTE)
units({"temperature","escTemperature"},UNIT_CELSIUS,UNIT_FAHRENHEIT,UNIT_DEGREE_CELSIUS,UNIT_DEGREE_FAHRENHEIT)
units({"altitude"},UNIT_METER,UNIT_FOOT,UNIT_KILOMETER)
units({"vario"},UNIT_METER_PER_SECOND,UNIT_FOOT_PER_SECOND,UNIT_METER_PER_MINUTE,UNIT_FOOT_PER_MINUTE)
units({"airspeed","groundspeed"},UNIT_KILOMETER_PER_HOUR,UNIT_METER_PER_SECOND,UNIT_MILE_PER_HOUR,UNIT_KNOT)

local aliases={}
local function names(role, words)
    local set={}
    for name in words:gmatch("%S+") do set[name]=true end
    aliases[role]=set
end
names("pack","escvoltage escvolt escv packvoltage packvolt flightbatteryvoltage vfas")
names("current","esccurrent esca packcurrent flightbatterycurrent curr current")
names("used","escconsumption escconsumed escmah packconsumption consumedmah consumption capa")
names("rxcurrent","rxcurrent rxtotalcurrent")
names("rxused","rxconsumption rxconsuption rxconsumed rxtotalconsumed rxmah consumption consumedmah")
names("rx1","rxbatt rxbt rxvoltage rxbattery rxbatt1 rx1voltage rxvoltage1")
names("rx2","rxbatt2 rx2voltage rxvoltage2")
names("escTemperature","esctemp esctemperature")
names("altitude","alt altitude baroalt baroaltitude gpsalt gpsaltitude galt")
names("vario","vario vspeed verticalspeed vspd climbrate")
names("airspeed","airspeed pitot pitotairspeed aspd")
names("groundspeed","gpsspeed groundspeed gpsgroundspeed gspd")
names("genericCurrent","current curr")
names("genericUsed","consumedmah consumption capa")
names("genericRxUsed","consumedmah consumption")
names("engineTemp","enginetemperature enginetemp aestemp cht")
names("flow","aesflow fuelflow flow")
names("percent","batterypercent batteryremaining soc")

local function match(sensor, role)
    local u,n=sensor.unit,sensor.tag
    if role=="rf" then
        return (u==UNIT_DB and n:match("^rssi[%dgmhz]*$"))
            or (u==UNIT_PERCENT and n:match("^vfr[%dgmhz]*$"))
    elseif role=="rpm" or role=="temperature" then
        return true
    end
    return aliases[role][n]
end

-- The unit gives the measurement type, but several roles share the same
-- unit. Offer unit-only matches as manual choices when no role name matches.
local function sameMeasurement(sensor,role)
    local u,n=sensor.unit,sensor.tag
    if role=="flow" then
        return u==UNIT_MILLILITER_PER_MINUTE and not n:find("max",1,true)
            and not n:find("avg",1,true) and not n:find("average",1,true) and not n:find("minflow",1,true)
    elseif role=="pack" or role=="rx1" or role=="rx2" then
        if not oneOf(u,UNIT_VOLT,UNIT_MILLIVOLT) then return false end
        if n:match("cell%d*$") or n:match("^cell%d*voltage$") or n:match("^tx") then return false end
        if role=="pack" then return not n:match("^rx") end
        return not match(sensor,"pack") and not match(sensor,role=="rx1" and "rx2" or "rx1")
    elseif role=="current" or role=="rxcurrent" then
        if not oneOf(u,UNIT_AMPERE,UNIT_MILLIAMPERE) then return false end
        if role=="current" then return not n:match("^rx") end
        return not n:match("^esc") and not n:match("^pack")
    elseif role=="used" or role=="rxused" then
        if not oneOf(u,UNIT_MILLIAMPERE_HOUR,UNIT_AMPERE_HOUR) then return false end
        if role=="used" then return not n:match("^rx") end
        return not n:match("^esc") and not n:match("^pack")
    elseif role=="altitude" then
        return oneOf(u,UNIT_METER,UNIT_FOOT,UNIT_KILOMETER) and not n:find("dist",1,true)
    elseif role=="vario" then
        return oneOf(u,UNIT_METER_PER_SECOND,UNIT_FOOT_PER_SECOND,UNIT_METER_PER_MINUTE,UNIT_FOOT_PER_MINUTE)
            and not match(sensor,"airspeed") and not match(sensor,"groundspeed")
    elseif role=="airspeed" or role=="groundspeed" then
        return oneOf(u,UNIT_KILOMETER_PER_HOUR,UNIT_METER_PER_SECOND,UNIT_MILE_PER_HOUR,UNIT_KNOT)
            and not match(sensor,"vario") and not match(sensor,role=="airspeed" and "groundspeed" or "airspeed")
    end
    return false
end

local function manualOnly(row, sensor)
    local n=sensor.tag
    return (row.role=="current" and aliases.genericCurrent[n])
        or (row.role=="used" and aliases.genericUsed[n])
        or (row.role=="rxused" and aliases.genericRxUsed[n])
        or (row.role=="temperature" and not aliases.engineTemp[n])
end

local function readStringUnit(source) return source:stringUnit() end
local function readState(source) return source:state() end
local function readAge(source) return source:age() end
local function readUnit(source) return source:unit(),source:category() end
local function readKind(source) return source:category(),source:options() end
local function choice(value)
    if value==nil or value==false or value=="" then return false end
    local ok,category=pcall(readKind,value)
    return not (ok and CATEGORY_NONE~=nil and category==CATEGORY_NONE) and value
end

-- The same unit rules as the instruments use. GasDeck accepts explicit flow and
-- volume overrides; VoltDeck and GasDeck also read sources without a unit.
local function fits(cfg,role,source,unit,smart)
    if role=="remaining" then role=cfg.fuelMethod==4 and "percent" or "volume" end
    if cfg.fuelMethod and (role=="volume" or role=="flow" or role=="temperature") then
        local ok,label=pcall(readStringUnit,source)
        label=ok and type(label)=="string" and label:lower():gsub("%s","") or ""
        if role=="volume" then return cfg.volumeUnit~=1 or label=="l" or label=="ml" or label=="litre"
        elseif role=="flow" then return cfg.flowUnit~=1 or label=="ml/min" or label=="ml/m" or label=="ml/minute"
            or label=="l/m" or label=="l/min" or label=="ml/s" end
        label=label:gsub("[^a-z]","")
        return label=="c" or label=="f" or label=="celsius" or label=="fahrenheit"
    end
    if unit==UNIT_NONE and not smart and not cfg.modelType and role~="rf" then
        if role~="percent" then return true end
        local ok,label=pcall(readStringUnit,source)
        return ok and type(label)=="string" and label:gsub("%s","")=="%"
    end
    local allowed=roleUnits[role]
    if not allowed or #allowed==0 then return true end
    for _,value in ipairs(allowed) do if unit==value then return true end end
    return false
end

-- A check of the links in use when Configure opens and after each choice. It
-- never searches the sensor list. need(key): true is required, false is unused.
local function diagnosis(owner,rows,sourceFor,options)
    local cfg=owner.cfg or owner
    local count,first=0,nil
    local function problem(label,reason)
        count=count+1
        if not first then first=label.." - "..reason end
    end
    local function inspect(row,need)
        local key,label,role=row.key,row.label,row.role
        local s=sourceFor(key)
        if not s then
            if need then problem(label,"missing") end
            return
        end
        local info=sensorInfo(s)
        if not info then problem(label,"unavailable");return end
        local smart=cfg.batteryMethod==4 and (role=="pack" or role=="used" or role=="current")
            or cfg.fuelMethod and key:match("^rx[12]") and cfg[key:sub(1,3).."Method"]==4
        if info.category~=CATEGORY_TELEMETRY_SENSOR then
            if smart then problem(label,"telemetry required") end
            return
        end
        if role~="custom" and not fits(cfg,role,s,info.unit,smart) then problem(label,"wrong unit");return end
        local ok,on=pcall(readState,s)
        if not ok or on==false then problem(label,"offline");return end
        local valid,age=pcall(readAge,s)
        if smart and (not valid or type(age)~="number" or age~=age) or
            valid and type(age)=="number" and (age<0 or age>(cfg.freshSeconds or 3)*1000) then problem(label,"stale") end
    end
    for _,row in ipairs(rows) do
        if not row.active or options.active(row.key) then
            local need=options.need(row.key)
            if need~=false then inspect(row,need) end
        end
    end
    return first and ("Check "..count.." | "..first) or "No missing sensors."
end
units({"percent"},UNIT_PERCENT)
units({"cell"},UNIT_VOLT,UNIT_MILLIVOLT)
local DEFAULT_HINT="Suggest fills empty fields. Your own choices save at once."
local function amount(n,word) return n.." "..word..(n==1 and "" or "s") end

-- Returns two functions. The first adds one source field: key, label, role and
-- flags. The second completes the page. Role "custom" takes any source. Flags:
--   "active" the field follows options.active(key)
--   "own"    the pilot chooses it, it is never suggested
--   "copy"   it may show a sensor that another field also uses
-- options: bind(field,active), active(key), need(key), choose(role), advanced,
-- hint (no mAh sensor found), review(found) and methods(sources,changes).
-- ETHOS before 26.2 has no sensor list. There, and with All source types, each
-- field is the ordinary source field and nothing else on this page is built.
function SensorSetup.open(owner,panel,current,sourceFor,apply,options)
    local discover=CATEGORY_TELEMETRY_SENSOR~=nil and type(system.getSources)=="function" and type(form.addSensorField)=="function"
    local suggest=discover and not (options.advanced and owner.anySource)
    local cfg=owner.cfg or owner
    local rows,fields,filters=suggest and {},suggest and {},suggest and {}
    local picks,review
    local function filter(role)
        local accept=filters[role]
        if not accept then
            accept=function(source)
                local ready,unit,category=pcall(readUnit,source)
                -- Not a sensor: let the empty choice of the list through.
                return not ready or category~=CATEGORY_TELEMETRY_SENSOR or fits(cfg,role,source,unit)
            end
            filters[role]=accept
        end
        return accept
    end
    local function add(key,label,role,flags)
        local active=flags~=nil and flags:find("active",1,true)~=nil
        local function get()
            if not current() then return nil end
            local pick=picks and picks[key]
            if pick then return pick.source end
            local source=sourceFor(key)
            -- A retained stored name is text. Native fields accept only a source.
            return type(source)~="string" and source or nil
        end
        local function set(value)
            if not current() or active and not options.active(key) then return end
            local source=choice(value)
            if not current() then return end
            SourcePersistence.selected(owner,key)
            if picks then picks[key]=nil end
            apply({[key]=source},{})
            if review and current() then review() end
        end
        local line=form.addLine(label,panel)
        local field
        if suggest then
            if role~="custom" then
                local info=sensorInfo(sourceFor(key))
                -- Keep other source types and derived options such as Max editable.
                if not info or info.category==CATEGORY_TELEMETRY_SENSOR and (info.options or 0)==0 then
                    field=form.addSensorField(line,nil,get,set,filter(role))
                end
            end
            rows[#rows+1]={key=key,label=label,role=role,active=active,
                own=flags~=nil and flags:find("own",1,true)~=nil,copy=flags~=nil and flags:find("copy",1,true)~=nil}
        end
        field=field or form.addSourceField(line,nil,get,set)
        if active then options.bind(field,function() return options.active(key) end) end
        if fields then fields[#fields+1]=field end
    end
    local function types()
        if discover and options.advanced then
            form.addBooleanField(form.addLine("All source types",panel),nil,
                function() return current() and owner.anySource==true or false end,
                function(value) if current() then owner.anySource=value==true end end)
            FormLifecycle.text(panel,"All source types applies when Configure reopens.")
        end
    end
    FormLifecycle.attach(owner,function()
        picks,review,rows,fields,filters,options,owner,cfg=nil,nil,nil,nil,nil,nil,nil,nil
    end)
    if not suggest then return add,types end

    -- Suggestions. The draft lives only as long as this form, is shown in the
    -- same fields, and is stored only after the dialog has confirmed it.
    local states,known,remap,pending,open,status,hint,feedback
    local function on(row) return not row.active or options.active(row.key) end
    local function sourceState(source,byMember)
        if not source then return end
        local info=sensorInfo(source)
        if not info then return "Unavailable",nil end
        if info.category~=CATEGORY_TELEMETRY_SENSOR then return info.name,info end
        local sensor=byMember and byMember[info.member]
        -- Existing derived telemetry options are valid even when the catalog
        -- only lists their base sensor. Never use telemetry freshness here.
        if not byMember or (sensor and sensor.name==info.name) then return info.name,info end
        return "Unavailable",nil
    end
    -- Keep the current links until the entire plan has been checked. During a
    -- remap, two mapped sensors may have swapped slots after ETHOS discovery.
    local function stateFor(byMember,editing,release)
        local snapshot,used={},{}
        for i,row in ipairs(rows) do
            local source=sourceFor(row.key)
            local label,info=sourceState(source,byMember)
            local occupied=info or (byMember and sensorInfo(source))
            local member=occupied and occupied.category==CATEGORY_TELEMETRY_SENSOR and occupied.member
            local telemetry=info and info.category==CATEGORY_TELEMETRY_SENSOR
            local editable=editing and row.role~="custom" and not row.own and (not info or telemetry) and on(row)
            snapshot[i]={source=source,label=label,replaceable=source~=nil and info==nil,info=info,editable=editable,member=member}
            if member and not row.copy and not editable and (telemetry or editing or release) and not (release and release[i]) then
                used[member]=true
            end
        end
        return snapshot,used
    end
    local function put(line,message)
        if line and type(line.value)=="function" then line:value(message) end
    end
    local function show(message,detail)
        if not current() then return end
        put(status,message)
        put(hint,detail or DEFAULT_HINT)
        put(feedback,message)
    end
    local function refresh()
        if not current() then return end
        for i,row in ipairs(rows) do
            local enabled=on(row)
            -- A sensor field shows a value set by a script at its next repaint.
            -- Turning it off and on asks for one now.
            fields[i]:enable(not enabled);fields[i]:enable(enabled)
        end
    end
    local function clear(message)
        picks,pending,remap=nil,nil,nil
        refresh()
        show(message)
    end
    local function suggested(count)
        return amount(count,remap and "change" or "sensor").." suggested. Not saved until Apply."
    end
    -- Fields with several possible sensors, until each has got one.
    local function leftOpen()
        local labels={}
        for _,i in ipairs(open) do
            if not states[i].source or states[i].replaceable then labels[#labels+1]=rows[i].label end
        end
        if #labels>0 then
            return "Choose yourself: "..table.concat(labels,", ",1,math.min(3,#labels))..(#labels>3 and " +"..(#labels-3) or "")
        end
    end
    review=function()
        pending=nil
        local left=0
        if picks then
            states=stateFor(known,remap)
            for _ in pairs(picks) do left=left+1 end
        end
        show(left>0 and suggested(left) or diagnosis(owner,rows,sourceFor,options),picks and leftOpen())
    end
    -- The first free sensor for a role, and true when it is the only one with a
    -- fitting name. Several names, or only the unit, leave the choice to the pilot.
    local function candidate(role,byUnit,used)
        local fitting,allowed,first=aliases[role],roleUnits[role] or {},nil
        for _,unit in ipairs(allowed) do
            for _,sensor in ipairs(byUnit[unit] or {}) do
                if (fitting and fitting[sensor.tag] or not fitting and match(sensor,role)) and not used[sensor.member] then
                    if first then return first,false end
                    first=sensor
                end
            end
        end
        if first then return first,true end
        for _,unit in ipairs(allowed) do
            for _,sensor in ipairs(byUnit[unit] or {}) do
                if not used[sensor.member] and sameMeasurement(sensor,role) then return sensor,false end
            end
        end
    end
    local function scan(editing)
        if not current() then return end
        local byMember,byUnit=catalog()
        if not current() then return end
        if not byMember then clear("Sensor list unavailable. Choose in the fields.");return end
        local used
        picks,pending,remap,known,open={},nil,editing,byMember,{}
        states,used=stateFor(byMember,editing)
        local ready,found,missing,matches=0,{},false,{}
        for i,row in ipairs(rows) do
            local state,role=states[i],row.role
            if state.source and not state.replaceable then found[role]=true end
            if role~="custom" and not row.own and (state.editable or not state.source or state.replaceable) and on(row) then
                local result=matches[role]
                if not result then
                    result={candidate(role,byUnit,used)}
                    matches[role]=result
                end
                local first,certain=result[1],result[2]
                if first then found[role]=true end
                local keep=state.replaceable and not remap
                if remap and state.info then
                    -- Keep offline sensors and derived options, unless the unit cannot be used.
                    local online,on=pcall(readState,state.source)
                    keep=(state.info.options or 0)~=0 or same(state.info,first)
                        or (not online or on~=true) and fits(cfg,role,state.source,state.info.unit)
                end
                if certain and not keep and not manualOnly(row,first) and not (options.choose and options.choose(role)) then
                    picks[row.key]=first
                    ready=ready+1
                elseif first and (not state.source or state.replaceable) then open[#open+1]=i
                elseif not first and not state.source and (role=="used" or role=="rxused") then missing=true end
            end
        end
        -- Drop suggestions that reuse kept links, including chains. Leave swaps intact.
        local changed
        repeat
            changed=false
            for i,state in ipairs(states) do
                if not picks[rows[i].key] and state.member and not rows[i].copy then used[state.member]=true end
            end
            for key,sensor in pairs(picks) do
                if used[sensor.member] then
                    picks[key]=nil
                    ready=ready-1
                    changed=true
                end
            end
        until not changed
        refresh()
        local detail
        if missing and (found.pack or found.rx1 or found.rx2) and (found.current or found.rxcurrent) then detail=options.hint
        else detail=leftOpen() end
        show(ready>0 and suggested(ready)
            or #open>0 and "No certain match."
            or remap and "No changes suggested." or "No new matches. Try Remap.",
            detail or options.review and options.review(found))
    end
    local function methodPlan(changes,snapshot)
        if not options.methods or remap then return {},nil end
        local sources={}
        for i,row in ipairs(rows) do
            if not snapshot[i].replaceable then sources[row.key]=snapshot[i].source end
        end
        for key,source in pairs(changes) do sources[key]=source end
        return options.methods(sources,changes)
    end
    local function confirm()
        if not current() then return end
        if not picks then show("Press Suggest or Remap first.");return end
        local proposed,release,chosen,seen,count,replaced={},{},{},{},0,0
        for i,row in ipairs(rows) do
            local sensor=picks[row.key]
            if sensor then
                if seen[sensor.member] then show("Two fields have the same sensor. Choose in the fields.");return end
                seen[sensor.member],release[i],chosen[i]=true,true,sensor
                proposed[row.key]=sensor.source
                count=count+1
                if states[i].source then replaced=replaced+1 end
            end
        end
        for i,state in ipairs(states) do
            if not release[i] and state.member and not rows[i].copy and seen[state.member] then
                show("Already linked to "..rows[i].label..". Choose in the fields.")
                return
            end
        end
        local updates,methodMessage=methodPlan(proposed,states)
        local originals,methodCount={},0
        for key in pairs(updates) do originals[key]=owner[key];methodCount=methodCount+1 end
        if count==0 and methodCount==0 then show("No suggestions to save.");return end
        local message=remap and string.format("Add %d, replace %d. Only this widget's sensor links will change.",count-replaced,replaced)
            or (count>0 and "Save "..amount(count,"suggested sensor")..". " or "")..(methodMessage or "Other fields stay as they are.")
        local before,token=states,{}
        pending=token
        FormLifecycle.openDialog({title=remap and "Remap sensors?" or "Use sensor suggestions?",message=message,
            buttons={{label="Cancel",action=function() if pending==token then pending=nil end;return true end},
                {label=remap and "Apply changes" or "Use suggestions",action=function()
                    if not current() or pending~=token then return true end
                    pending=nil
                    local byMember=catalog()
                    if not current() then return true end
                    if not byMember then clear("Sensor list unavailable. No changes.");return true end
                    if remap then
                        for id,now in pairs(byMember) do
                            local info=known[id]
                            if not info or now.name~=info.name or now.unit~=info.unit or now.options~=info.options then
                                clear("Sensor list changed. Remap again.");return true
                            end
                        end
                        for id in pairs(known) do
                            if not byMember[id] then clear("Sensor list changed. Remap again.");return true end
                        end
                    end
                    local latest,used=stateFor(byMember,false,remap and release)
                    if not current() then return true end
                    local changes,valid={},true
                    for i,sensor in pairs(chosen) do
                        local state,row,now=latest[i],rows[i],byMember[sensor.member]
                        if state.source==before[i].source and (not state.source or state.replaceable or before[i].editable)
                            and on(row) and not used[sensor.member] and same(now,sensor) then
                            changes[row.key]=now.source
                        else valid=false end
                    end
                    local nextUpdates,nextMessage=methodPlan(changes,latest)
                    if nextMessage~=methodMessage then valid=false end
                    for key,value in pairs(updates) do
                        if owner[key]~=originals[key] or nextUpdates[key]~=value then valid=false end
                    end
                    for key in pairs(nextUpdates) do if updates[key]==nil then valid=false end end
                    -- Existing sources used by a method proposal must also stay
                    -- identified and unchanged while the confirmation is open.
                    if methodCount>0 or remap then
                        for i,state in ipairs(before) do
                            if state.source~=latest[i].source or state.label~=latest[i].label or state.member~=latest[i].member
                                or state.replaceable~=latest[i].replaceable
                                or state.info and not same(state.info,latest[i].info) then valid=false end
                        end
                    end
                    if not current() then return true end
                    if valid then
                        for key in pairs(changes) do SourcePersistence.selected(owner,key) end
                        local done=remap and "Sensor links updated." or "Suggestions saved."
                        apply(changes,updates)
                        if current() then clear(done) end
                    else clear("No changes. Find sensors again.") end
                    return true
                end}}})
    end
    local function pair(label,first,press,second,other)
        local line=form.addLine(label,panel)
        local ready,slots=pcall(form.getFieldSlots,line,{0,0})
        ready=ready and type(slots)=="table"
        form.addButton(line,ready and slots[1] or nil,{text=first,press=press})
        -- Without slots a second button would cover the first one.
        if not ready then line=form.addLine("",panel) end
        form.addButton(line,ready and slots[2] or nil,{text=second,press=other})
    end
    pair("Find sensors","Suggest",function() scan(false) end,"Remap",function() scan(true) end)
    status=FormLifecycle.text(panel,"")
    hint=FormLifecycle.text(panel,DEFAULT_HINT)
    FormLifecycle.attach(owner,function()
        states,known,remap,pending,open,status,hint,feedback=nil,nil,nil,nil,nil,nil,nil,nil
    end)
    return add,function()
        put(status,diagnosis(owner,rows,sourceFor,options))
        feedback=FormLifecycle.text(panel,"No suggestions yet.")
        pair("Suggestions","Apply...",confirm,"Clear",function() if current() then clear("Suggestions cleared.") end end)
        types()
    end
end
-- SPDX-License-Identifier: MIT
-- One volatile session per pack. Never write these values to widget storage.
local SmartFuel={}
do
    local levels={0,3,6,10,15,20,25,30,40,50,60,65,70,80,90,100}
    local curves={
        {3300,3541,3618,3658,3695,3721,3747,3761,3778,3802,3863,3899,3929,3991,4076,4176},
        {3300,3571,3651,3675,3710,3743,3761,3770,3790,3825,3914,3953,3990,4088,4197,4313}
    }
    local function estimate(chem,mv)
        local c=curves[chem]
        if mv<=c[1] then return 0 end
        for i=2,#c do
            if mv<=c[i] then
                return math.floor(100*(levels[i-1]+(levels[i]-levels[i-1])*(mv-c[i-1])/(c[i]-c[i-1]))+0.5)
            end
        end
        return 10000
    end
    local function number(v) return type(v)=="number" and v>=0 and v<math.huge end
    local function online(src,seconds)
        if src:state()~=true then return false end
        local age=src:age()
        return number(age) and age<=seconds*1000
    end
    function SmartFuel.fresh(src,seconds)
        local ok,valid=pcall(online,src,seconds or 2)
        return ok and valid
    end
    local function matches(x,y)
        return x:category()==y:category() and x:member()~=nil and x:member()==y:member()
            and (x:options() or 0)==(y:options() or 0)
    end
    function SmartFuel.sameSource(x,y)
        if not x or not y then return false end
        if x==y then return true end
        local ok,result=pcall(matches,x,y)
        return ok and result
    end
    local function sample(src,seconds,unit,alternate,factor)
        if src:category()~=CATEGORY_TELEMETRY_SENSOR or not online(src,seconds) then return end
        local u,v=src:unit(),src:value()
        if u==nil or not number(v) then return end
        if u==unit then return v elseif u==alternate and number(v*factor) then return v*factor end
    end
    local function read(src,...)
        if not src then return end
        local ok,v=pcall(sample,src,...)
        if ok then return v end
    end
    local function clear(s)
        s.since,s.low,s.high,s.referenceBP,s.difference,s.unstable=nil,nil,nil,nil,nil,nil
        s.start,s.atStart,s.lastGood=nil,nil,nil
        s.startPercent,s.partial,s.accepted,s.band,s.alert=nil,nil,nil,nil,nil
        s.epoch=(s.epoch or 0)+1
    end
    local function wait(s,reason,status)
        s.reason,s.status=reason,status
        return s
    end
    -- The start band belongs to the connection. Load and voltage recovery
    -- never reclassify it. The normal reserve alarm uses the live percentage.
    local function show(s)
        s.remaining=math.max(0,s.start-(s.used-s.atStart))
        s.percent=math.floor(100*s.remaining/s.capacity+0.5)
        s.ready=true
        if s.partial then
            if s.startPercent<s.critical then
                s.band,s.alert,s.accepted="red",2,nil
                return wait(s,"ready","LOW START")
            elseif s.startPercent<s.warn and not s.accepted then
                s.band,s.alert="yellow",1
                return wait(s,"ready","ACCEPT PACK")
            end
            s.band,s.alert="green",nil
        end
        return wait(s,"ready","SMART EST")
    end
    local function lock(s,partial)
        s.start=math.min(s.capacity*s.referenceBP/10000,s.capacity-s.used)
        s.atStart,s.reset,s.returnAt=s.used,nil,nil
        s.startPercent=math.floor(100*s.start/s.capacity+0.5)
        s.partial,s.accepted=partial,nil
        s.epoch=s.epoch+1
        return show(s)
    end
    local function update(s,now,a,reviewing)
        s.ready,s.percent,s.remaining,s.band,s.alert=false,nil,nil,nil,nil
        local warn,critical=a.warn or 70,a.critical or 50
        if not number(warn) or not number(critical) or warn>100 or critical<1 or critical>=warn
            or warn%1~=0 or critical%1~=0 then warn,critical=70,50 end
        if s.warn~=warn or s.critical~=critical then
            s.warn,s.critical=warn,critical
            s.epoch=(s.epoch or 0)+1
        end
        local cap,cells,chem=a.capacity,a.cells,a.chemistry
        local v,i,m=a.voltageSource,a.currentSource,a.consumptionSource
        local fresh=a.fresh or 2
        s.voltage=read(v,fresh,UNIT_VOLT,UNIT_MILLIVOLT,0.001)
        s.current=read(i,fresh,UNIT_AMPERE,UNIT_MILLIAMPERE,0.001)
        s.used=read(m,fresh,UNIT_MILLIAMPERE_HOUR,UNIT_AMPERE_HOUR,1000)
        local changed=s.model~=a.model or s.identity~=a.identity or cap~=s.capacity or cells~=s.cells or chem~=s.chemistry
            or v~=s.v or i~=s.i or m~=s.m
        if changed then
            clear(s)
            s.v,s.i,s.m,s.model,s.identity=v,i,m,a.model,a.identity
            s.capacity,s.cells,s.chemistry=cap,cells,chem
            s.last,s.reset,s.zero,s.offline,s.returnAt=nil,nil,nil,nil,nil
        end
        if not number(now) or not number(cap) or cap==0 or not number(cells) or cells<1 or cells%1~=0 or not curves[chem] then
            clear(s)
            return wait(s,"setup","CHECK PACK")
        end
        if a.valid==false or not a.model or a.model=="" then
            clear(s)
            return wait(s,"invalid",a.problem or "CHECK INPUTS")
        end
        -- Require an observed loss of pack voltage. A slow menu or a missing
        -- current sensor alone is not evidence of a disconnection. Some ESCs
        -- keep reporting a small residual voltage after the pack is unplugged.
        local delay=a.delay or 10
        -- Keep a qualified pack through a current/mAh outage. A gap in
        -- wakeups is different: we could have missed a battery swap.
        local previousPoll=s.polledAt
        s.polledAt=now
        local powered=s.voltage and s.voltage>1
        if not powered and (not s.offline or now<s.offline) then s.offline=now end
        if s.offline and now-s.offline>=delay then
            if s.returnAt~=true then
                clear(s)
                s.last,s.reset,s.zero,s.returnAt=nil,nil,nil,true
            end
        elseif s.lastGood and (now<s.lastGood or (previousPoll and now<previousPoll) or (not reviewing and
            ((s.start and now-(previousPoll or s.lastGood)>=delay) or (not s.start and now-s.lastGood>1)))) then
            clear(s)
            s.zero=nil
        end
        if powered then s.offline=nil end
        -- At reconnect the first frames can contain the previous mAh value.
        -- Start a bounded grace period only with the first complete sample.
        -- Only one return to a measured zero at idle qualifies. Never treat
        -- an in-session rollback as a fresh pack, even during a second glide.
        local idle=a.idle or math.min(1.5,math.max(0.3,3*cap/20000))
        if s.returnAt then
            if (s.returnAt~=true and (now<s.returnAt or now-s.returnAt>3))
                or (powered and s.current and (s.current>idle+0.000001 or (s.used and a.ground~=true))) then
                s.returnAt=nil
            elseif powered and s.used then
                if s.used==0 then
                    if s.last then clear(s) end
                    s.last,s.zero,s.returnAt=nil,true,nil
                elseif s.current and s.returnAt==true then
                    s.returnAt=now
                end
            end
        end
        if powered and s.used and s.returnAt~=true then
            if s.zero==nil then s.zero=s.used==0 end
            if s.last and s.used<s.last then
                clear(s)
                s.reset,s.zero,s.returnAt=true,false,nil
            end
            s.last=s.used
        end
        if not powered or not s.current or not s.used then
            if not s.start then clear(s) end
            if not powered then return wait(s,"voltage","NO VOLTAGE") end
            if not s.current then return wait(s,"current","NO CURRENT") end
            return wait(s,"counter","NO mAh")
        end
        s.lastGood=now
        if s.start then return show(s) end
        if a.ground~=true or s.current>0.000001+idle then
            clear(s)
            return wait(s,"idle",a.ground~=true and (a.idleStatus or "WAIT FOR IDLE") or "HIGH CURRENT")
        end
        local mv=s.voltage*1000/cells
        if mv<3000 or mv>(chem==1 and 4350 or 4500) or s.used>cap then
            clear(s)
            return wait(s,"range",s.used>cap and "CHECK mAh" or "CHECK CELLS")
        end
        local low,high=math.min(s.low or mv,mv),math.max(s.high or mv,mv)
        if (high-low)*cells>200.000001 then
            clear(s)
            s.unstable=now
            low,high=mv,mv
        end
        s.low,s.high,s.since=low,high,s.since or now
        if now-s.since<10 then
            local status=s.unstable and now-s.unstable<1 and "VOLT UNSTABLE"
                or "CHECKING PACK "..math.ceil(10-(now-s.since)).."s"
            return wait(s,"checking",status)
        end
        local ref,upper=estimate(chem,low),estimate(chem,high)
        local meter=10000*(1-s.used/cap)
        s.referenceBP=ref
        s.difference=math.max(math.abs(meter-ref),math.abs(meter-upper))
        -- A newly selected meter may already be counting on a partially
        -- charged pack. After the full idle check, use the lower estimate
        -- and the same start warnings as a measured zero. A counter that
        -- went backwards in this session is not a new start.
        if s.zero and not s.reset then return lock(s,true) end
        if s.difference>2000.000001 then
            if s.reset then
                s.lossDelay=delay
                return wait(s,"blocked","SMART BLOCKED")
            end
            -- A review dialog for a different reading cannot authorize this one.
            if reviewing then return wait(s,"checking","CHECK AGAIN") end
            return lock(s,true)
        end
        if s.reset or s.difference>1000.000001 or reviewing then
            return wait(s,"review",s.reset and "COUNTER RESET" or "SMART REVIEW")
        end
        return lock(s)
    end
    function SmartFuel.update(s,now,a) return update(s,now,a,false) end
    function SmartFuel.review(s)
        if not s or not s.referenceBP or not s.used or not (s.ready or s.reason=="review" or s.reason=="blocked") then
            return s and s.status or "CHECKING PACK"
        end
        local message=string.format("%.3f V/cell ~%.1f%%. Meter %.0f mAh.",s.low/1000,s.referenceBP/100,s.used)
        if s.band=="yellow" then
            if s.percent<s.critical then
                return string.format("Now %d%%, below %d%%. Cannot accept this pack.",s.percent,s.critical)
            end
            return string.format("Started at %d%%. Now %d%%. Accept this pack and silence the start warning?",s.startPercent,s.percent),
                {owner=s,epoch=s.epoch,time=s.lastGood,partial=true,voltage=s.voltage}
        end
        if s.band=="red" then
            return string.format("Started at %d%%, below %d%%. Start alarm cannot be silenced. Now %d%%.",s.startPercent,s.critical,s.percent)
        end
        if s.ready then
            return message..string.format(" Start %.1f%%. Used %.0f mAh since start.",100*s.start/s.capacity,s.used-s.atStart)
        end
        if s.reason=="blocked" then
            return string.format("Counter fell. Check mAh source. On ground, unplug pack and wait for NO VOLTAGE for %d s before reconnecting.",s.lossDelay)
        end
        local why=s.reset and "Meter reset." or "10-20 points apart."
        return message..string.format(" %s Accept %.1f%%?",why,math.min(s.referenceBP/100,100*(1-s.used/s.capacity))),
            {owner=s,epoch=s.epoch,time=s.lastGood,low=s.low,high=s.high,used=s.used}
    end
    function SmartFuel.confirm(s,ticket,now,a)
        if not ticket or ticket.owner~=s or ticket.epoch~=s.epoch
            or not number(now) or now<ticket.time or now-ticket.time>60 then return false,"CHECK AGAIN" end
        ticket.owner=nil
        if ticket.partial then
            if not s.ready or s.band~="yellow" or a.ground~=true then return false,"CHECK AGAIN" end
            update(s,now,a,true)
            if ticket.epoch~=s.epoch or s.band~="yellow" or s.percent<s.critical then return false,"CHECK AGAIN" end
            local idle=a.idle or math.min(1.5,math.max(0.3,3*s.capacity/20000))
            if s.current>idle+0.000001
                or math.abs(ticket.voltage-s.voltage)>0.200001 then return false,"CHECK AGAIN" end
            -- No change to the voltage reference or mAh baseline on acceptance.
            s.accepted=true
            s.epoch=s.epoch+1
            show(s)
            return true,s.status
        end
        if s.reason~="review" then return false,"CHECK AGAIN" end
        -- ETHOS can pause wakeups during a dialog. Require the same measured
        -- window, meter, identity and ground checks before accepting its offer.
        update(s,now,a,true)
        if s.reason~="review" or ticket.epoch~=s.epoch or ticket.low~=s.low or ticket.high~=s.high
            or ticket.used~=s.used then return false,"CHECK AGAIN" end
        lock(s)
        return true,s.status
    end
    -- One cadence per widget. Two RX warnings share it, with critical priority.
    -- The second pip is deferred to a later poll instead of blocking ETHOS.
    function SmartFuel.beep(widget,now,first,second)
        local level=math.max(first and first.alert or 0,second and second.alert or 0)
        if level==0 then
            if not widget.smartToneAt then return end
            widget.smartToneAt,widget.smartToneLevel,widget.smartDouble=nil,nil,nil
            return
        end
        local at=widget.smartToneAt
        if not at or now<at or now-at>=5 then
            widget.smartToneAt,widget.smartToneLevel,widget.smartDouble=now,level,level==2
        elseif level==2 and widget.smartToneLevel==1 then
            widget.smartToneLevel=2
            if now-at<0.25 then widget.smartDouble=true;return end
            widget.smartToneAt,widget.smartDouble=now,true
        elseif widget.smartDouble and level==2 and now-at>=0.25 then
            widget.smartDouble=nil
        else
            if level==1 then widget.smartDouble=nil end
            return
        end
        if type(system.playTone)=="function" then pcall(system.playTone,1650,120,0) end
    end
end
-- SPDX-License-Identifier: MIT
-- True while a value stays at or below its limit. Servo load and sensor noise give
-- short dips, so it must stay there for hold seconds. It ends above limit + gap or
-- when the reading is lost. Pass negative numbers for an upper limit.
local function belowLimit(owner, slot, value, limit, gap, hold, clock)
    local states = owner.limitStates
    local state = states and states[slot]
    if value == nil or value > limit + gap or value > limit and not (state and state.on) then
        if state then states[slot] = nil end
        return false
    end
    if not state or clock < state.since then
        if not states then states = {}; owner.limitStates = states end
        state = {since = clock}
        states[slot] = state
    end
    if clock - state.since >= hold then state.on = true end
    return state.on == true
end
local RenderLCD = lcd
local VERSION = "2026.12-v3"
local MAX_IMAGE_PIXELS = 160000
local BITMAP_RESERVE = 65536
local FLIGHT_SESSION
local HISTORY_POINTS = 180
local GRAPH_BINS = 48
local GRAPH_SOURCE_STEPS = 32
local GRAPH_BIN_STEPS = 24
local BITMAP_CACHE = setmetatable({}, {__mode = "v"})
-- Ethos 1.6 uses STD names for the medium fonts.
local VALUE_FONTS = {FONT_XXL, FONT_XL, FONT_L_BOLD, FONT_L, FONT_M_BOLD or FONT_STD_BOLD, FONT_M or FONT_STD, FONT_S, FONT_XS}
local SMALL_FONTS = {FONT_S, FONT_XS}
local SURFACE_HEIGHT = 480
local PACK_CHECK_MIN_CURRENT = 0.3 -- Allow receiver/servo idle load on small packs.
local PACK_CHECK_MAX_CURRENT = 1.5
local PACK_CHECK_SECONDS = 10
local PACK_CHECK_STABILITY_MV = 200 -- Whole-pack span, not per-cell variation.
local PACK_CHECK_AUTO_BP = 1000
local PACK_CHECK_MANUAL_BP = 2000
-- STC3115 default 4.20/4.35 V reference points, not a universal state of charge.
-- Published data: github.com/st-sw/STC3115GenericDriver/Docs/Config/.
local PACK_OCV_SOC = {0, 3, 6, 10, 15, 20, 25, 30, 40, 50, 60, 65, 70, 80, 90, 100}
local PACK_OCV_420 = {3300, 3541, 3618, 3658, 3695, 3721, 3747, 3761, 3778, 3802, 3863, 3899, 3929, 3991, 4076, 4176}
local PACK_OCV_435 = {3300, 3571, 3651, 3675, 3710, 3743, 3761, 3770, 3790, 3825, 3914, 3953, 3990, 4088, 4197, 4313}
local COLORS = {
    black = lcd.RGB(0, 0, 0),
    white = lcd.RGB(244, 247, 251),
    muted = lcd.RGB(145, 160, 175),
    accent = lcd.RGB(78, 218, 191),
    green = lcd.RGB(53, 220, 139),
    yellow = lcd.RGB(255, 211, 63),
    orange = lcd.RGB(255, 151, 48),
    red = lcd.RGB(255, 73, 91),
    border = lcd.RGB(106, 122, 139),
    track = lcd.RGB(112, 127, 144, 0.14),
}
local TYPES = {
    {name = "LiPo", full = 4.20, empty = 3.30, cellMinimum = 3.27, checkCurve = PACK_OCV_420},
    {name = "LiHV", full = 4.35, empty = 3.40, cellMinimum = 3.37, checkCurve = PACK_OCV_435},
    {name = "Li-ion", full = 4.20, empty = 3.00, cellMinimum = 2.97, checkCurve = PACK_OCV_420},
    {name = "LiFe", full = 3.65, empty = 2.80, cellMinimum = 2.77},
}
-- Zero denotes an unanswered setup question, never an electrical value.
local function batteryConfigured(w)
    return TYPES[w.chemistry] ~= nil and w.cellCount >= 1 and w.capacityMah >= 100
end
local function batteryDescription(w, separator)
    return (TYPES[w.chemistry] and TYPES[w.chemistry].name or "--") .. separator
        .. (w.cellCount > 0 and w.cellCount .. "S" or "--") .. separator
        .. (w.capacityMah >= 100 and w.capacityMah .. " mAh" or "--")
end
-- Stored by position in VD4. Never reorder; the Sensor setup page has its own order.
local SOURCE_KEYS = {"voltageSource", "currentSource", "consumptionSource", "rssi1Source", "rssi2Source",
    "rx1Source", "rx2Source", "txSource", "timerSource", "percentSource",
    "bottomSource", "rpmSource", "armSource", "throttleSource", "airborneSource", "graph1Source", "graph2Source"}
local SETTING_DEFS = {
    {"chemistry", 0, 0, #TYPES},
    {"cellCount", 0, 0, 16},
    {"capacityMah", 0, 0, 100000},
    {"alarmEnabled", true},
    {"alarmSound", ""},
    {"audioFolder", "/audio"},
    {"alertInterval", 10, 1, 600},
    {"mahDisplay", 1, 1, 2},
    {"preview", false},
    {"imageName", ""},
    {"backgroundMode", 1, 1, 3},
    {"backgroundColor", COLORS.black},
    {"accentColor", COLORS.accent},
    {"bottomDisplay", 2, 1, 2},
    {"bottomMinimum", 0, -100000, 999999},
    {"bottomMaximum", 100, -99999, 1000000},
    {"bottomDecimals", -1, -1, 3},
    {"bottomLabel", ""},
    {"redZone", 85, 10, 100},
    {"signalMinimum", 0, -150, 199},
    {"signalMaximum", 100, -149, 200},
    {"fontPath", ""},
    {"imageMode", 1, 1, 3},
    {"alarmEstimate", true},
    {"batteryMethod", 4, 1, 4},
    {"deckMode", 6, 1, 8},
    {"rpmMode", 1, 1, 2},
    {"motorKV", 0, 0, 10000},
    {"loadFactor", 100, 10, 100},
    {"rpmScale", 1, 1, 2},
    {"rpmMaximum", 12000, 1000, 200000},
    {"wattMaximum", 2000, 10, 100000},
    {"cellMaximum", 440, 200, 500},
    {"logEnabled", false},
    {"flightMinimum", 60, 60, 3600},
    {"throttleThreshold", 50, 10, 100},
    {"highThrottleSeconds", 5, 1, 120},
    {"endDelay", 10, 3, 120},
    {"throttleMinimum", -1024, -2048, 2047},
    {"throttleMaximum", 1024, -2047, 2048},
    {"rfWarnDB", 35, -149, 200},
    {"rfCriticalDB", 32, -150, 199},
    {"rfWarnPercent", 95, 1, 100},
    {"rfCriticalPercent", 50, 0, 99},
    {"rf1Profile", 1, 1, 3},
    {"rf2Profile", 1, 1, 3},
    {"rf2WarnDB", 35, -149, 200},
    {"rf2CriticalDB", 32, -150, 199},
    {"rf2WarnPercent", 95, 1, 100},
    {"rf2CriticalPercent", 50, 0, 99},
    {"autoLogEnabled", false},
    {"autoLogDelay", 5, 0, 120},
}
-- Keep the complete previous scalar layout for a lossless VD5 import.
local PREVIOUS_SETTING_DEFS = {}
for index, definition in ipairs(SETTING_DEFS) do PREVIOUS_SETTING_DEFS[index] = definition end
SETTING_DEFS[#SETTING_DEFS + 1] = {"customPosition", 3, 1, 3}
-- VD6 adds Custom position; keep its strict field count when importing it.
local DECK_SETTING_DEFS = {}
for index, definition in ipairs(SETTING_DEFS) do DECK_SETTING_DEFS[index] = definition end
-- Display choices never alter telemetry, methods or operational state. Existing
-- VD5/VD6 records omit this field and retain the complete Deck presentation.
SETTING_DEFS[#SETTING_DEFS + 1] = {"displayStyle", 1, 1, 2}
-- Preserve VD7's strict 54-field layout; VD8 adds the floor in integer tenths of an ampere.
local VD7_SETTING_DEFS = {}
for index, definition in ipairs(SETTING_DEFS) do VD7_SETTING_DEFS[index] = definition end
SETTING_DEFS[#SETTING_DEFS + 1] = {"idleCurrentFloorDeciA", 3, 3, 15}
-- VD8 and VD9 use the same fields. Only changed start thresholds need VD10.
local VD9_SETTING_DEFS = {}
for index, definition in ipairs(SETTING_DEFS) do VD9_SETTING_DEFS[index] = definition end
SETTING_DEFS[#SETTING_DEFS + 1] = {"smartWarn", 70, 2, 100}
SETTING_DEFS[#SETTING_DEFS + 1] = {"smartCritical", 50, 1, 99}
-- VD11 adds the alarm limits. It is written only when one of them, or the alert
-- on estimates, differs from its default. Other setups stay readable in 2026.12-v2.
local VD10_SETTING_DEFS = {}
for index, definition in ipairs(SETTING_DEFS) do VD10_SETTING_DEFS[index] = definition end
SETTING_DEFS[#SETTING_DEFS + 1] = {"batteryReserve", 30, 1, 90}
SETTING_DEFS[#SETTING_DEFS + 1] = {"rxAlarm", true}
SETTING_DEFS[#SETTING_DEFS + 1] = {"rxLimitDeciV", 45, 30, 100}
local SETTING_MAP = {}
for _, definition in ipairs(SETTING_DEFS) do SETTING_MAP[definition[1]] = definition end

-- SPDX-License-Identifier: MIT
-- Shared build-time code. Bundled into each widget; no runtime dependency.
local DeckCore = (function()
    local function clamp(value, minimum, maximum)
        return math.max(minimum, math.min(maximum, value))
    end
    local function round(value) return math.floor(value + 0.5) end
    local function finite(value)
        return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
    end
    -- Fixed readers for protected native calls. Polling runs about four times per
    -- second, also behind other widgets, so it must not create a closure per source.
    local function readCategory(source) return source:category() end
    local function readSample(source) return source:state(), source:value(), source:unit() end
    local function readStringUnit(source) return source:stringUnit() end
    local function readDetails(source) return source:name(), source:stringUnit(), source:decimals(), source:unit() end
    local function readUnit(source) return source:unit() end
    local function readValue(source) return source:value() end
    local function readStateValue(source) return source:state(), source:value() end
    local function selectedSource(source)
        if source == nil or source == false or source == "" then return nil end
        local ok, category = pcall(readCategory, source)
        if ok and CATEGORY_NONE ~= nil and category == CATEGORY_NONE then return nil, category end
        return source, ok and category or nil
    end
    local function getSource(parameters)
        local ok, source = pcall(system.getSource, parameters)
        if ok then return selectedSource(source) end
    end
    local function restoreSource(value)
        if type(value) == "string" and value ~= "" then return getSource(value)
        elseif type(value) == "number" then return getSource({category = CATEGORY_TELEMETRY_SENSOR, appId = value})
        elseif type(value) == "userdata" or type(value) == "table" then return selectedSource(value) end
    end
    local function validWidget(widget)
        return type(widget) == "table" and not widget.destroyed and type(widget.data) == "table"
            and type(widget.scratch) == "table" and finite(widget.nextPoll)
    end
    local function sample(source, quantity)
        source = selectedSource(source)
        if not source then return nil end
        local ok, active, value, unit = pcall(readSample, source)
        if not ok or not finite(value) then return nil end
        if active == false then
            local categoryOK, category = pcall(readCategory, source)
            if not categoryOK then return nil end
            if not (quantity == "timer" and category == CATEGORY_TIMER)
                and not (quantity == "control" and category ~= CATEGORY_TELEMETRY_SENSOR) then return nil end
        end
        if quantity == "signal" and unit ~= UNIT_DB and unit ~= UNIT_PERCENT then return nil end
        if quantity == "rpm" and unit ~= UNIT_RPM and unit ~= UNIT_NONE then return nil end
        if quantity == "voltage" and unit ~= UNIT_VOLT and unit ~= UNIT_MILLIVOLT and unit ~= UNIT_NONE then return nil end
        if quantity == "current" and unit ~= UNIT_AMPERE and unit ~= UNIT_MILLIAMPERE and unit ~= UNIT_NONE then return nil end
        if quantity == "capacity" and unit ~= UNIT_MILLIAMPERE_HOUR and unit ~= UNIT_AMPERE_HOUR and unit ~= UNIT_NONE then return nil end
        if quantity == "percent" then
            -- Accept explicitly labelled raw percent sources, never arbitrary voltage/current.
            if unit ~= UNIT_PERCENT then
                local labelOK, label = pcall(readStringUnit, source)
                if unit ~= UNIT_NONE or not labelOK or type(label) ~= "string" or label:gsub("%s", "") ~= "%" then return nil end
            end
            if value < 0 or value > 100 then return nil end
        end
        if quantity == "voltage" and unit == UNIT_MILLIVOLT then value = value / 1000
        elseif quantity == "current" and unit == UNIT_MILLIAMPERE then value = value / 1000
        elseif quantity == "capacity" and unit == UNIT_AMPERE_HOUR then value = value * 1000 end
        return value
    end
    local function details(source, name, label)
        source = selectedSource(source)
        local result = {name = name, label = label, decimals = 0, unit = nil}
        if source then
            local ok, n, l, d, u = pcall(readDetails, source)
            if ok then
                if type(n) == "string" and n ~= "" then result.name = n end
                if type(l) == "string" then result.label = l end
                if finite(d) then result.decimals = clamp(d, 0, 3) end
                result.unit = u
            end
        end
        return result
    end
    local function sourceDetails(source, name, label)
        local value = details(source, name, label)
        return value.name, value.label, value.decimals
    end
    local function rfDetails(source, name)
        source = selectedSource(source)
        if not source then return name, "dB" end
        local value = details(source, name, "")
        return value.name, value.unit == UNIT_PERCENT and "%" or value.unit == UNIT_DB and "dB" or "?"
    end
    local function metadata(widget, slot, source, clock, name, label, rf)
        if not validWidget(widget) then return name, rf and (not source and "dB" or "?") or label, 0 end
        local cache = widget.metadata or {}
        widget.metadata = cache
        local previous = cache[slot]
        local cached = previous
        if not cached or cached.source ~= source or clock < cached.clock or clock >= cached.clock + 5 then
            cached = details(source, name, label)
            cached.source, cached.clock = source, clock
        end
        local canonicalUnit = cached.unit
        if validWidget(widget) and source ~= nil and source ~= false and source ~= "" then
            local ok, unit = pcall(readUnit, source)
            canonicalUnit = ok and unit or nil -- canonical units must stay live
        end
        -- Native source calls can reenter changed/destroy or refresh this slot.
        -- Publish only into the same live cache; never revive invalidated state.
        if validWidget(widget) and widget.metadata == cache and cache[slot] == previous then
            cached.unit = canonicalUnit
            cache[slot] = cached
        end
        local unit = cached.label
        if rf then unit = not source and "dB"
            or canonicalUnit == UNIT_PERCENT and "%" or canonicalUnit == UNIT_DB and "dB" or "?" end
        return cached.name, unit, cached.decimals
    end
    -- Monotonic consumed-mAh high-water mark, separate from flight qualification.
    -- A sustained loss of a configured pack voltage is the same boundary as the log.
    local function batteryUsed(widget, slot, source, voltageSource, voltage, used, capacity, clock, key)
        widget.batteryStates = widget.batteryStates or {}
        local state = widget.batteryStates[slot]
        if not state or state.source ~= source or state.voltageSource ~= voltageSource
            or state.capacity ~= capacity or state.key ~= key then
            state = {source = source, voltageSource = voltageSource, capacity = capacity, key = key}
            widget.batteryStates[slot] = state
        end
        if selectedSource(voltageSource) then
            if voltage == nil then
                if not state.lossSince or clock < state.lossSince then state.lossSince = clock end
                if clock - state.lossSince >= widget.endDelay then state.newPack = true end
            else
                if state.newPack then state.high, state.uncertain, state.newPack = nil, nil, nil end
                state.lossSince = nil
            end
        end
        if used ~= nil then
            local tolerance = math.max(1, capacity * 0.001)
            if state.high and used + tolerance < state.high then state.uncertain = true end
            state.high = math.max(state.high or used, used)
        end
        return not state.uncertain and used or nil, state.uncertain == true
    end
    -- Cooldowns survive brief missing data, recovery and appearance edits.
    local function alarmReady(widget, slot, value, threshold, enabled, clock)
        widget.alertStates = widget.alertStates or {}
        local state = widget.alertStates[slot]
        if not state then state = {}; widget.alertStates[slot] = state end
        if value ~= nil then
            if value <= threshold then state.active = true
            elseif value >= threshold + 2 then state.active = false end
        end
        if not enabled or widget.preview or value == nil or value > threshold then return nil end
        if clock < (widget.audioUntil or 0) or clock < (state.nextDue or 0) then return nil end
        return state
    end
    local function alarmPlayed(widget, state, clock, interval, duration)
        duration = (duration or 0) + 0.5
        state.last, state.nextDue = clock, clock + math.max(interval, duration)
        widget.audioUntil = clock + duration
    end
    -- Strict, checksummed and versioned scalar records; unknown future schemas are read-only.
    local function decodeSettings(key, bytes, limit, digest, identityHex, decode, tag, definitions)
        if type(bytes) ~= "string" or #bytes > limit then return nil end
        local body, check = bytes:match("^(.*\n)CHECK=(%d+)\n$")
        if not body or tonumber(check) ~= digest(body) then return nil end
        local format, identity, sequence, payload = body:match("^(%u+%d+)|(%x+)|(%d+)\n(.*)$")
        sequence = tonumber(sequence)
        if identity ~= identityHex(key) or not sequence or sequence > 1000000000 then return nil end
        if format ~= tag then return nil, "Unsupported settings format; do not downgrade" end
        local values, count, position = {}, 0, 1
        while position <= #payload do
            local ending = payload:find("\n", position, true)
            if not ending then return nil end
            local name, kind, value = payload:sub(position, ending - 1):match("^([%a][%w]*)=([nbs]):(.*)$")
            if not name or values[name] ~= nil then return nil end
            if kind == "n" then value = tonumber(value); if not finite(value) then return nil end
            elseif kind == "b" then
                if value ~= "0" and value ~= "1" then return nil end
                value = value == "1"
            else
                if #value > 512 or #value % 2 ~= 0 or value:find("[^%x]") then return nil end
                value = value:lower():gsub("%x%x", decode)
            end
            values[name], count, position = value, count + 1, ending + 1
        end
        if values.schema ~= 1 then return nil, "Unsupported settings schema; do not downgrade" end
        values.schema, count = nil, count - 1
        if count ~= #definitions then return nil end
        for _, definition in ipairs(definitions) do
            if type(values[definition[1]]) ~= type(definition[2]) then return nil end
        end
        return {values = values, sequence = sequence, payload = payload, format = format}
    end
    -- Fixed-size native-font FIFO. Constant-time eviction; no retained custom fonts.
    local fitCache, fitKeys, fitCount, fitCursor = {}, {}, 0, 0
    local nativeFontHeights = {} -- fixed native font constants only
    local function fitText(value, width, height, customFont, small)
        value = tostring(value)
        local key = not customFont and (width .. "|" .. height .. "|" .. (small and "1" or "0") .. "|" .. value) or nil
        local cached = key and fitCache[key]
        if cached then return cached.font, cached.value, cached.w, cached.h end
        local fonts = small and SMALL_FONTS or VALUE_FONTS
        local chosen, tw, th
        if customFont and not small then
            RenderLCD.font(customFont); tw, th = lcd.getTextSize(value)
            if tw <= width and th <= height then return customFont, value, tw, th end
        end
        for index, font in ipairs(fonts) do
            -- Native font heights do not depend on label width. Do not repeatedly
            -- measure fonts that are already known to be too tall for this field.
            local knownHeight = nativeFontHeights[font]
            if not knownHeight or knownHeight <= height or index == #fonts then
                chosen = font; RenderLCD.font(font); tw, th = lcd.getTextSize(value)
                if not knownHeight then
                    nativeFontHeights[font] = th
                end
                if tw <= width and th <= height then break end
            end
        end
        if tw > width then
            local suffix = "..."
            local ew = lcd.getTextSize(suffix)
            if ew > width then value = ""
            else
                local low, high, best = 0, #value, 0
                while low < high do
                    local middle = math.ceil((low + high) / 2)
                    local boundary = middle
                    local byte = value:byte(boundary + 1)
                    while boundary > 0 and byte and byte >= 128 and byte < 192 do
                        boundary = boundary - 1; byte = value:byte(boundary + 1)
                    end
                    local candidate = value:sub(1, boundary) .. suffix
                    local candidateWidth = lcd.getTextSize(candidate)
                    if candidateWidth <= width then low, best = middle, boundary
                    else high = middle - 1 end
                end
                value = value:sub(1, best) .. suffix
            end
            tw, th = lcd.getTextSize(value)
        end
        if key then
            fitCursor = fitCursor % 64 + 1
            local previous = fitKeys[fitCursor]
            if previous then fitCache[previous] = nil else fitCount = fitCount + 1 end
            fitKeys[fitCursor] = key
            fitCache[key] = {font = chosen, value = value, w = tw, h = th}
        end
        return chosen, value, tw, th
    end
    return {clamp = clamp, round = round, finite = finite, selectedSource = selectedSource,
        getSource = getSource, restoreSource = restoreSource, validWidget = validWidget,
        sample = sample, sourceDetails = sourceDetails, rfDetails = rfDetails, metadata = metadata,
        batteryUsed = batteryUsed, alarmReady = alarmReady, alarmPlayed = alarmPlayed,
        decodeSettings = decodeSettings, fitText = fitText,
        readCategory = readCategory, readUnit = readUnit, readValue = readValue, readStateValue = readStateValue,
        readStringUnit = readStringUnit,
        cacheSize = function() return fitCount end}
end)()
local clamp, round, finite = DeckCore.clamp, DeckCore.round, DeckCore.finite
local selectedSource, getSource, restoreSource = DeckCore.selectedSource, DeckCore.getSource, DeckCore.restoreSource
local validWidget, sample = DeckCore.validWidget, DeckCore.sample
local sourceDetails, rfDetails = DeckCore.sourceDetails, DeckCore.rfDetails

-- Drawing stays complete when ETHOS repaints behind a Home popup.
-- Only the first held paint records resolved native commands, never live telemetry.
local DisplayFrame = {active = nil}
DisplayFrame.proxy = setmetatable({}, {__index = lcd})
local unpackFrame = table.unpack or unpack
DisplayFrame.proxy.font = function(value)
    DisplayFrame.active.font = value
    return lcd.font(value)
end
DisplayFrame.proxy.color = function(value)
    DisplayFrame.active.color = value
    return lcd.color(value)
end
DisplayFrame.proxy.drawText = function(a, b, c, d)
    local frame = DisplayFrame.active
    local commands = frame.commands
    local index = #commands + 1
    if index <= 1536 then
        commands[index] = {"drawText", a, b, c, d, n = 4, color = frame.color, font = frame.font}
        frame.textBytes = frame.textBytes + #c
    else frame.overflow = true end
    return lcd.drawText(a, b, c, d)
end
DisplayFrame.proxy.drawBitmap = function(a, b, c, d, e)
    local frame = DisplayFrame.active
    local commands = frame.commands
    local index = #commands + 1
    if index <= 1536 then
        commands[index] = {"drawBitmap", a, b, c, d, e, n = 5, color = frame.color}
    else frame.overflow = true end
    return lcd.drawBitmap(a, b, c, d, e)
end
DisplayFrame.proxy.drawFilledRectangle = function(a, b, c, d)
    local frame = DisplayFrame.active
    local commands = frame.commands
    local index = #commands + 1
    if index <= 1536 then
        commands[index] = {"drawFilledRectangle", a, b, c, d, n = 4, color = frame.color}
    else frame.overflow = true end
    return lcd.drawFilledRectangle(a, b, c, d)
end
DisplayFrame.proxy.drawFilledCircle = function(a, b, c)
    local frame = DisplayFrame.active
    local commands = frame.commands
    local index = #commands + 1
    if index <= 1536 then
        commands[index] = {"drawFilledCircle", a, b, c, n = 3, color = frame.color}
    else frame.overflow = true end
    return lcd.drawFilledCircle(a, b, c)
end
DisplayFrame.proxy.drawFilledTriangle = function(a, b, c, d, e, f)
    local frame = DisplayFrame.active
    local commands = frame.commands
    local index = #commands + 1
    if index <= 1536 then
        commands[index] = {"drawFilledTriangle", a, b, c, d, e, f, n = 6, color = frame.color}
    else frame.overflow = true end
    return lcd.drawFilledTriangle(a, b, c, d, e, f)
end
DisplayFrame.proxy.drawLine = function(a, b, c, d)
    local frame = DisplayFrame.active
    local commands = frame.commands
    local index = #commands + 1
    if index <= 1536 then
        commands[index] = {"drawLine", a, b, c, d, n = 4, color = frame.color}
    else frame.overflow = true end
    return lcd.drawLine(a, b, c, d)
end
-- The widget calls only these fixed primitive signatures. Text is already fitted.
-- Check caps after the complete paint; only text draws count their byte lengths.
function DisplayFrame.finish(frame)
    frame.count = #frame.commands
    if frame.textBytes > 65536 then frame.overflow = true end
end
function DisplayFrame.key(widget, width, height)
    return table.concat({width, height, tostring(widget.configGeneration),
        tostring(widget.runtimeModel or widget.peakModelKey), tostring(widget.logVisible),
        tostring(widget.diagnosticsVisible), tostring(widget.modelImage), tostring(widget.valueFont)}, ":")
end
function DisplayFrame.replay(frame)
    local font, color
    for index = 1, frame.count do
        local command = frame.commands[index]
        if command.font ~= nil and command.font ~= font then lcd.font(command.font); font = command.font end
        if command.color ~= nil and command.color ~= color then lcd.color(command.color); color = command.color end
        if command[1]=="roundedShape" then DisplayFrame.roundedShape(command[2],command.color)
        elseif command[1]=="signalBar" then DisplayFrame.signalBar(command[2],command.color)
        else lcd[command[1]](unpackFrame(command, 2, command.n + 1)) end
    end
end

-- Private automatic display hold; telemetry and complete paint remain independent.
-- A visible, unfocused widget is not sufficient evidence of a Home popup.
local DisplayControl = {}
function DisplayControl.clear(widget)
    local state = widget.displayControl
    if not state then return end
    state.frame = nil
    state.epoch = (state.epoch or 0) + 1
    if state.holdUntil then state.pending = true end
    state.holdUntil, state.heldAt, state.focusedAt, state.exitUntil = nil, nil, nil, nil
    state.fullScreen = nil
    widget.focusRepaintAt = nil
end
function DisplayControl.hold(widget, clock)
    local state = widget.displayControl
    if not state or not state.fullScreen or not finite(clock) then return end
    if not state.holdUntil then state.heldAt, state.holdUntil = clock, clock + 30 end
    state.focusedAt, state.exitUntil = nil, nil
    widget.focusRepaintAt = nil
end
function DisplayControl.check(widget, clock)
    local state = widget.displayControl
    if not state then return end
    -- Hidden pages must discard arming too, before a later unfocused return.
    if not finite(clock) or type(lcd.isVisible) ~= "function" then
        DisplayControl.clear(widget); return
    end
    local visibleOK, visible = pcall(lcd.isVisible)
    if not validWidget(widget) then return end
    if not visibleOK or type(visible) ~= "boolean" or not visible then
        DisplayControl.clear(widget); return
    end
    if not state.holdUntil then return end
    -- Timeout and API failures release the hold, never indefinitely freeze a dashboard.
    if clock < state.heldAt or clock >= state.holdUntil or type(lcd.hasFocus) ~= "function" then
        DisplayControl.clear(widget); return
    end
    local focusOK, focused = pcall(lcd.hasFocus)
    if not validWidget(widget) then return end
    if not focusOK or type(focused) ~= "boolean" or focused then
        DisplayControl.clear(widget)
    end
end
function DisplayControl.request(widget)
    if not validWidget(widget) then return end
    local state = widget.displayControl
    if not state or not state.holdUntil then
        if state then state.pending = nil end
        lcd.invalidate()
    end
end
function DisplayControl.paint(widget, width, height)
    local state = widget.displayControl
    if not state then state = {}; widget.displayControl = state end
    local clock = os.clock()
    if not finite(clock) then DisplayControl.clear(widget); return end
    if not state.lcdWidth then
        if type(system.getVersion) ~= "function" then DisplayControl.clear(widget); return end
        local ok, version = pcall(system.getVersion)
        if not validWidget(widget) then return end
        if not ok or type(version) ~= "table" or not finite(version.lcdWidth)
            or not finite(version.lcdHeight) or version.lcdWidth <= 0 or version.lcdHeight <= 0 then
            DisplayControl.clear(widget); return
        end
        state.lcdWidth, state.lcdHeight = version.lcdWidth, version.lcdHeight
    end
    if width ~= state.lcdWidth or height ~= state.lcdHeight
        or type(lcd.hasFocus) ~= "function" or type(lcd.resetFocusTimeout) ~= "function" then
        DisplayControl.clear(widget); return
    end
    state.fullScreen = true
    local ok, focused = pcall(lcd.hasFocus)
    if not validWidget(widget) then return end
    if not ok or type(focused) ~= "boolean" then DisplayControl.clear(widget); return end
    if focused then
        if state.holdUntil then DisplayControl.clear(widget); state.fullScreen = true end
        -- RTN is passed to ETHOS. Do not rearm during its deliberate focus exit.
        if state.exitUntil and clock < state.exitUntil then
            state.focusedAt = nil; widget.focusRepaintAt = state.exitUntil; return
        end
        state.exitUntil = nil
        local renewed = pcall(lcd.resetFocusTimeout)
        if not validWidget(widget) then return end
        if not renewed then DisplayControl.clear(widget); return end
        state.focusedAt, widget.focusRepaintAt = clock, clock + 4
    else
        widget.focusRepaintAt = nil
        if state.exitUntil then
            state.exitUntil, state.focusedAt = nil, nil
        elseif state.focusedAt then
            local elapsed = clock - state.focusedAt
            if elapsed >= 0 and elapsed < 8 then DisplayControl.hold(widget, clock)
            else state.focusedAt = nil end
        end
    end
end
-- View controls are local to the focused widget; native Home retains its routing.
local Navigation = {}
function Navigation.key(value, constant)
    return type(constant) == "number" and value == constant
end
function Navigation.view(widget)
    return widget.diagnosticsVisible and "diagnostics" or widget.logVisible and "log" or "dashboard"
end
function Navigation.show(widget, diagnostics)
    DisplayControl.clear(widget)
    widget.autoLogDue = nil
    widget.logVisible, widget.diagnosticsVisible, widget.refresh = false, diagnostics, true
    local state = widget.navigation
    if state then state.selected, state.view = nil, Navigation.view(widget) end
    lcd.invalidate()
end
function Navigation.event(widget, category, value, x, y)
    if not validWidget(widget) or not finite(value) then return false end
    local key = Navigation.key(category, EVT_KEY)
    local touch = Navigation.key(category, EVT_TOUCH)
    if not key and not touch then return false end
    local clock = os.clock()
    if not finite(clock) then widget.navigation = nil; return false end
    local ok, focused
    if type(lcd.hasFocus) == "function" then ok, focused = pcall(lcd.hasFocus) end
    if not validWidget(widget) then return false end
    if not ok or focused ~= true then
        widget.navigation = nil
        -- Observe native Dashboard RTN even after Home took focus, as before.
        -- Log/diagnostics still leave popup RTN routing and its held frame alone.
        if key and Navigation.view(widget) == "dashboard"
            and (Navigation.key(value, KEY_RTN_FIRST) or Navigation.key(value, KEY_EXIT_FIRST)
                or Navigation.key(value, KEY_RTN_BREAK) or Navigation.key(value, KEY_EXIT_BREAK)
                or Navigation.key(value, KEY_RTN_LONG) or Navigation.key(value, KEY_EXIT_LONG)) then
            DisplayControl.clear(widget)
            local display = widget.displayControl
            if display then display.exitUntil = clock + 1 end
        end
        return false
    end
    local view, modelIdentity = Navigation.view(widget), widget.runtimeModel or widget.peakModelKey
    local state = widget.navigation
    if state and (state.model ~= modelIdentity or state.view ~= view or clock < state.clock) then
        widget.navigation, state = nil, nil
    end
    if state then
        state.clock = clock
        if state.rtnUntil and clock > state.rtnUntil then state.rtnUntil = nil end
        if state.enterUntil and clock > state.enterUntil then state.enterUntil, state.enterLong = nil, nil end
        if state.touchUntil and clock > state.touchUntil then state.touchUntil = nil end
    end
    if key then
        local first = Navigation.key(value, KEY_RTN_FIRST) or Navigation.key(value, KEY_EXIT_FIRST)
        local release = Navigation.key(value, KEY_RTN_BREAK) or Navigation.key(value, KEY_EXIT_BREAK)
        local long = Navigation.key(value, KEY_RTN_LONG) or Navigation.key(value, KEY_EXIT_LONG)
        if first or release or long then
            -- A fresh press supersedes a missing release; it never eats an extra Dashboard RTN.
            if first and state then state.rtnUntil = nil end
            if state and state.rtnUntil and (release or long) then
                if release then state.rtnUntil = nil else state.rtnUntil = clock + 30 end
                return true
            end
            if view ~= "dashboard" then
                state = state or {model = modelIdentity, view = view, clock = clock}
                widget.navigation = state
                if release then state.rtnUntil = nil else state.rtnUntil = clock + 30 end
                state.enterUntil, state.enterLong, state.touchUntil = nil, nil, nil
                Navigation.show(widget, false)
                return true
            end
            DisplayControl.clear(widget)
            local display = widget.displayControl
            if display then display.exitUntil = clock + 1 end
            return false
        end
        if state then state.rtnUntil, state.touchUntil = nil, nil end
        local enterFirst = Navigation.key(value, KEY_ENTER_FIRST)
        local enterBreak = Navigation.key(value, KEY_ENTER_BREAK)
        local enterLong = Navigation.key(value, KEY_ENTER_LONG)
        if enterFirst and state then state.enterUntil, state.enterLong = nil, nil end
        if state and state.enterUntil and enterBreak then
            local activate = not state.enterLong and state.selected and view == "log"
            state.enterUntil, state.enterLong = nil, nil
            if activate then Navigation.show(widget, true) end
            return true
        end
        if enterLong then
            if state and state.enterUntil then state.enterLong, state.enterUntil = true, clock + 30 end
            return false -- ETHOS owns the long-press Reset Home menu.
        end
        if view == "log" then
            local right = Navigation.key(value, KEY_ROTARY_RIGHT) or Navigation.key(value, ROTARY_RIGHT)
                or Navigation.key(value, KEY_DOWN_FIRST) or Navigation.key(value, KEY_RIGHT_FIRST)
            local left = Navigation.key(value, KEY_ROTARY_LEFT) or Navigation.key(value, ROTARY_LEFT)
                or Navigation.key(value, KEY_UP_FIRST) or Navigation.key(value, KEY_LEFT_FIRST)
            if right or left then
                state = state or {model = modelIdentity, view = view, clock = clock}
                widget.navigation = state
                state.selected, state.enterUntil, state.enterLong = right, nil, nil
                DisplayControl.clear(widget); widget.refresh = true; lcd.invalidate()
                return true
            end
            if state and state.selected and enterFirst then
                state.enterUntil = clock + 30
                return true
            end
        end
        return false
    end
    local start = Navigation.key(value, TOUCH_START)
    if start and state then state.touchUntil, state.enterUntil, state.enterLong, state.rtnUntil = nil, nil, nil, nil end
    if state and state.touchUntil then
        if Navigation.key(value, TOUCH_END) then state.touchUntil = nil; return true end
        if Navigation.key(value, TOUCH_MOVE) then return true end
        if Navigation.key(value, TOUCH_LONG) then state.touchUntil = clock + 30; return true end
    end
    if start and view == "log" and finite(x) and finite(y) and type(lcd.getWindowSize) == "function" then
        local sizeOK, width, height = pcall(lcd.getWindowSize)
        if not validWidget(widget) then return false end
        if sizeOK and finite(width) and finite(height) and width > 0 and height > 0
            and x >= width * 640 / 800 and x <= width * 776 / 800
            and y >= height * 450 / 480 and y <= height * 478 / 480 then
            state = state or {model = modelIdentity, view = view, clock = clock}
            widget.navigation = state; state.touchUntil = clock + 30
            Navigation.show(widget, true)
            return true
        end
    end
    return false
end
local function event(widget, category, value, x, y)
    return Navigation.event(widget, category, value, x, y)
end

-- changed() invalidates the active poll as well as scheduling the next one.
local function validPoll(widget)
    return validWidget(widget) and widget.nextPoll ~= 0
end

-- Keep a checked pack across appearance and audio changes only. A changed
-- source or setup invalidates even a change followed by undo between polls.
local function sameSmartSetup(w, a)
    return a and not w.preview and w.batteryMethod == 4 and w.chemistry == a.chemistry
        and w.cellCount == a.cells and w.capacityMah == a.capacity and w.endDelay == a.delay
        and w.idleCurrentFloorDeciA == a.floor and w.voltageSource == a.voltageSource
        and w.currentSource == a.currentSource and w.consumptionSource == a.consumptionSource
        and w.armSource == a.armSource and w.airborneSource == a.airborneSource
        and w.throttleSource == a.throttleSource and w.throttleMinimum == a.minimum
        and w.throttleMaximum == a.maximum and w.rpmSource == a.rpmSource
end

local function changed(widget, resetAlarm, markDirty)
    if not validWidget(widget) then return end
    if not batteryConfigured(widget) or (widget.smartArgs and not sameSmartSetup(widget, widget.smartArgs))
        or (widget.batteryMethod == 4 and not widget.preview and not widget.smartArgs) then
        widget.packCheckState, widget.pendingBatteryMessage = nil, nil
        local d = widget.data
        d.percent, d.remaining, d.voltagePercent, d.cellVoltage, d.low = nil, nil, nil, nil, nil
        d.smart, d.smartStatus, d.estimated, d.packWait = nil, nil, nil, nil
        d.smartBand, d.smartAlert, d.smartAccepted = nil, nil, nil
        widget.smartArgs, widget.smartFuel = nil, nil
    end
    DisplayControl.clear(widget)
    widget.refresh = true
    widget.nextPoll = 0
    widget.metadata = nil
    if resetAlarm then widget.checkedSound = nil end
    if markDirty ~= false then pcall(model.dirty) end
end

local function themeColor(index, fallback)
    if index ~= nil then
        local ok, color = pcall(lcd.themeColor, index)
        if ok and finite(color) then return color end
    end
    return fallback
end

local function palette(widget)
    local background = COLORS.black
    local foreground = COLORS.white
    local secondary = COLORS.muted
    local accent = widget.accentColor
    if widget.backgroundMode == 1 then
        background = themeColor(THEME_PAGE_BGCOLOR or THEME_DEFAULT_BGCOLOR, COLORS.black)
        foreground = themeColor(THEME_PRIMARY_COLOR or THEME_DEFAULT_COLOR, COLORS.white)
        secondary = themeColor(THEME_SECONDARY_COLOR, foreground)
        accent = themeColor(THEME_HIGHLIGHT_COLOR or THEME_FOCUS_COLOR, accent)
    elseif widget.backgroundMode == 3 then
        background = widget.backgroundColor
        foreground = DeckCore.view.customForeground(background)
        secondary = foreground
    end
    local colors = widget.colors or {}
    colors.background, colors.foreground, colors.secondary = background, foreground, secondary
    colors.accent, colors.border, colors.track = accent, COLORS.border, COLORS.track
    widget.colors = colors
    return colors
end

local initializeConfig, bindConfig
local function create()
    local widget = {imageDirty = true, fontDirty = true, data = {}, scratch = {}, nextPoll = 0, refresh = true}
    for _, definition in ipairs(SETTING_DEFS) do widget[definition[1]] = definition[2] end
    widget.timerSource = getSource({category = CATEGORY_TIMER, member = 0})
    widget.builtinTx = getSource({category = CATEGORY_SYSTEM, member = SYSTEM_MAIN_VOLTAGE or MAIN_VOLTAGE})
    -- Bind to this model now; read() normally loads the files next. Any other
    -- first callback loads them for this same bound model (see ensureConfig).
    bindConfig(widget)
    SourcePersistence.track(widget)
    return widget
end

local function header(path, count)
    local ok, file = pcall(io.open, path, "rb")
    if not ok or not file then return nil end
    local readOK, bytes = pcall(io.read, file, count)
    pcall(io.close, file)
    if readOK and type(bytes) == "string" then return bytes end
end

local function modelKey()
    local ok, path = pcall(model.path)
    if ok and type(path) == "string" and path ~= "" and #path <= 256 then return path end
end

local function digest(value)
    local result, length = 5381, #value
    -- Four DJB2 steps at once, exactly representable below 2^52.
    -- This preserves existing filenames/checksums with far fewer VM instructions.
    local bulk = length - length % 4
    for index = 1, bulk, 4 do
        local a, b, c, d = value:byte(index, index + 3)
        result = (result * 1185921.0 + a * 35937.0 + b * 1089.0 + c * 33.0 + d) % 2147483647
    end
    for index = bulk + 1, length do result = (result * 33.0 + value:byte(index)) % 2147483647 end
    return math.floor(result)
end

local HEX_ENCODE, HEX_DECODE = {}, {}
for byte = 0, 255 do
    local character, encoded = string.char(byte), string.format("%02x", byte)
    HEX_ENCODE[character], HEX_DECODE[encoded] = encoded, character
end

local function identityHex(value)
    -- Table replacement runs inside Lua's string library, not a callback per byte.
    return (value:gsub(".", HEX_ENCODE))
end


-- Scalar settings belong to the model, not to a particular widget instance.
-- Native ETHOS storage retains only compact, strongly typed source references.
local CONFIG_LIMIT = 4096
local CONFIG_STATE

local function validStartLimits(w)
    local warn, critical = w.smartWarn, w.smartCritical
    return finite(warn) and finite(critical) and warn == round(warn) and critical == round(critical)
        and critical >= 1 and critical < warn and warn <= 100
end

local function validAlarmLimits(w)
    for _, name in ipairs({"batteryReserve", "rxLimitDeciV"}) do
        local value, def = w[name], SETTING_MAP[name]
        if not finite(value) or value ~= round(value) or value < def[3] or value > def[4] then return false end
    end
    return true
end

local function configRecord(key, bytes)
    local format = type(bytes) == "string" and bytes:match("^(VD%d+)|")
    -- VD9 adds Smart Fuel and unanswered setup fields to the VD8 layout.
    -- Older widgets reject the tag rather than clamping these values.
    local definitions = format == "VD11" and SETTING_DEFS or format == "VD10" and VD10_SETTING_DEFS
        or (format == "VD9" or format == "VD8") and VD9_SETTING_DEFS or format == "VD7" and VD7_SETTING_DEFS
        or format == "VD6" and DECK_SETTING_DEFS or PREVIOUS_SETTING_DEFS
    local record, problem = DeckCore.decodeSettings(key, bytes, CONFIG_LIMIT, digest, identityHex, HEX_DECODE,
        definitions == PREVIOUS_SETTING_DEFS and "VD5" or format, definitions)
    if record then
        local values = record.values
        for _, name in ipairs({"batteryMethod", "chemistry", "cellCount", "capacityMah"}) do
            local value, def = values[name], SETTING_MAP[name]
            if value ~= round(value) or value < def[3] or value > def[4] then return nil end
        end
        if values.capacityMah > 0 and values.capacityMah < 100 then return nil end
        if format == "VD11" or format == "VD10" then
            if not validStartLimits(values) or format == "VD11" and not validAlarmLimits(values) then return nil end
        elseif (values.batteryMethod == 4 or not batteryConfigured(values)) ~= (format == "VD9") then return nil end
        -- Up to VD10 the alert on estimates was off by default and hidden under
        -- Advanced. A stored "off" there says nothing about what the pilot wants.
        if format ~= "VD11" then values.alarmEstimate = true end
    end
    return record, problem
end

local function configLoad(key)
    if not key then return nil, nil, "Model path unavailable" end
    local base = "/scripts/vc3" .. tostring(digest(key))
    local a, b = header(base .. "a.cfg", CONFIG_LIMIT + 1), header(base .. "b.cfg", CONFIG_LIMIT + 1)
    local function generation(bytes)
        if not bytes or #bytes > CONFIG_LIMIT then return -1 end
        local format, identity, sequence = bytes:match("^(VD%d+)|(%x+)|(%d+)\n")
        if identity ~= identityHex(key) then return -1 end
        sequence = tonumber(sequence)
        return sequence and sequence <= 1000000000 and sequence or -1
    end
    -- Fully validate newest first; inspect the older copy only for recovery.
    if generation(b) > generation(a) then a, b = b, a end
    local latest, formatProblem = configRecord(key, a)
    if formatProblem then CONFIG_STATE = nil; return nil, base, formatProblem end
    if not latest then latest, formatProblem = configRecord(key, b) end
    if formatProblem then CONFIG_STATE = nil; return nil, base, formatProblem end
    if not latest and (a or b) then
        CONFIG_STATE = nil
        return nil, base, "Settings files invalid; restore backup"
    end
    CONFIG_STATE = {key = key, base = base, record = latest}
    return latest, base
end

-- New native widget instances may be edited/written without a read callback.
initializeConfig=function(widget, key)
    widget.configKey=key or modelKey()
    local record,base,problem=configLoad(widget.configKey)
    widget.configError,widget.configPath=problem,base
    widget.configPayload=record and record.payload or nil
    if record then
        for _,definition in ipairs(SETTING_DEFS) do
            local key,default=definition[1],definition[2]
            local value=record.values[key]
            if type(value)==type(default) then
                if finite(value) then widget[key]=definition[3] and round(clamp(value,definition[3],definition[4])) or value
                elseif type(value)=="string" then widget[key]=value:sub(1,256)
                else widget[key]=value end
            end
        end
    end
end

-- create() binds the model; the scalar files are parsed once, by read() or by
-- whichever callback comes first when ETHOS skips read for a new instance.
bindConfig = function(widget)
    widget.configKey, widget.configPending = modelKey(), true
end
local function ensureConfig(widget)
    if type(widget) ~= "table" or not widget.configPending then return end
    widget.configPending = nil
    initializeConfig(widget, widget.configKey)
end

-- Write the oldest layout that can hold this setup.
local function configTag(w)
    if not w.alarmEstimate or not w.rxAlarm or w.batteryReserve ~= SETTING_MAP.batteryReserve[2]
        or w.rxLimitDeciV ~= SETTING_MAP.rxLimitDeciV[2] then return "VD11" end
    if w.smartWarn ~= SETTING_MAP.smartWarn[2] or w.smartCritical ~= SETTING_MAP.smartCritical[2] then return "VD10" end
    return (w.batteryMethod == 4 or not batteryConfigured(w)) and "VD9" or "VD8"
end

local function configPayload(widget, tag)
    local lines = {}
    for index = 1, #(tag == "VD11" and SETTING_DEFS or tag == "VD10" and VD10_SETTING_DEFS or VD9_SETTING_DEFS) do
        local key = SETTING_DEFS[index][1]
        local value, kind = widget[key]
        if type(value) == "boolean" then kind, value = "b", value and "1" or "0"
        elseif finite(value) then kind, value = "n", string.format("%.0f", value)
        elseif type(value) == "string" and #value <= 256 then kind, value = "s", identityHex(value)
        else return nil end
        lines[#lines + 1] = key .. "=" .. kind .. ":" .. value .. "\n"
    end
    return "schema=n:1\n" .. table.concat(lines)
end

local function configSave(widget)
    local key = modelKey()
    if key ~= widget.configKey or not key then return false, "Model changed; reopen widget" end
    -- Refresh disk state in read(), never reparse both files on every save.
    -- External simulator-file changes are supported only while it is closed.
    if widget.configError and not CONFIG_STATE then return false, widget.configError end
    if not CONFIG_STATE or CONFIG_STATE.key ~= key then return false, "Reopen widget before saving" end
    local record, base = CONFIG_STATE.record, CONFIG_STATE.base
    if not validStartLimits(widget) then return false, "Check Smart Fuel thresholds" end
    if not validAlarmLimits(widget) then return false, "Check alarm limits" end
    local tag = configTag(widget)
    local payload = configPayload(widget, tag)
    if not payload then return false, "Invalid or oversized setting" end
    if record and record.payload == payload then widget.configPayload = payload; return true end
    if record and record.payload ~= widget.configPayload then return false, "Settings changed in another instance; reopen" end
    local sequence = (record and record.sequence or 0) + 1
    if sequence > 1000000000 then return false, "Settings generation limit reached" end
    local body = tag .. "|" .. identityHex(key) .. "|" .. sequence .. "\n" .. payload
    local bytes = body .. "CHECK=" .. tostring(digest(body)) .. "\n"
    if #bytes > CONFIG_LIMIT then return false, "Settings file too large" end
    local path = base .. (sequence % 2 == 1 and "a.cfg" or "b.cfg")
    local ok, handle = pcall(io.open, path, "w")
    if not ok or not handle then return false, "Cannot open settings file" end
    local written = pcall(io.write, handle, bytes)
    local closed = pcall(io.close, handle)
    if not written or not closed or header(path, CONFIG_LIMIT + 1) ~= bytes then
        return false, "Settings write failed; previous copy retained"
    end
    CONFIG_STATE.record = {sequence = sequence, payload = payload}
    widget.configPayload, widget.configPath = payload, path
    print("VoltDeck settings saved: " .. path)
    return true
end

local settingValues
local function settingRead(key)
    if settingValues then return settingValues[key] end
    return storage.read(key)
end

local function numberSetting(key, default, minimum, maximum)
    local definition = SETTING_MAP[key]
    if definition and definition[3] then minimum, maximum = definition[3], definition[4] end
    local value = settingRead(key)
    if finite(value) then return round(clamp(value, minimum, maximum)) end
    return default
end

SourcePersistence.prefix="vs"
-- SPDX-License-Identifier: MIT
-- Model-local, confirmation-only source recovery. No battery, counter or session data.
do
    local live=setmetatable({},{__mode="k"})
    local function single(w,key)
        if not key or key~=w.configKey or not live[w] then return false end
        for other in pairs(live) do
            if other~=w and not other.destroyed and other.configKey==key then return false end
        end
        return true
    end
    local function describe(s)
        local c,m,o,n,u=s:category(),s:member(),s:options(),s:name(),s:unit()
        if type(c)~="number" or c==CATEGORY_NONE or type(m)~="number" or type(n)~="string" or n=="" then return end
        if c==CATEGORY_TELEMETRY_SENSOR and type(u)~="number" then return end
        return string.format("%d,%d,%d,%d,%s",c,m,o or 0,u or -1,identityHex(n)),n
    end
    local function path(key)
        return string.format("/scripts/%s%08x",SourcePersistence.prefix,digest(key))
    end
    local function newest(key,reading)
        local id,base,best=identityHex(key),path(key)
        for _,suffix in ipairs({"a.cfg","b.cfg"}) do
            local bytes=header(base..suffix,8193)
            if bytes then
                local body,sum=bytes:match("^(.*|)(%d+)\n$")
                local who,seq,list
                if body and digest(body)==tonumber(sum) then
                    who,seq,list=body:match("^SB1|(%x+)|(%d+)|([%x,;%-]*)|$")
                end
                if reading and not who then return nil,"Invalid source backup" end
                if who and who~=id then return nil,"Model identity mismatch" end
                if seq and (not best or tonumber(seq)>best.seq) then
                    best={seq=tonumber(seq),list=list,slot=suffix}
                end
            end
        end
        return best
    end
    local function save(w,key)
        local items={}
        for i,k in ipairs(SOURCE_KEYS) do
            local s=SourcePersistence.value(w,k,w[k],key)
            if s then
                local ok,item=pcall(describe,s)
                -- Never turn an unavailable reference into an explicit deletion.
                if not ok or not item then return false end
                items[i]=item
            else items[i]="" end
        end
        local list=table.concat(items,";")
        local last,problem=newest(key)
        if problem then return false end
        if (last and last.list==list) or (not last and not list:find("%d")) then return true end
        local seq=last and last.seq+1 or 1
        local body="SB1|"..identityHex(key).."|"..seq.."|"..list.."|"
        local bytes=body..digest(body).."\n"
        if #bytes>8192 or modelKey()~=key or not single(w,key) then return false end
        local target=path(key)..(last and last.slot=="a.cfg" and "b.cfg" or "a.cfg")
        local file=io.open(target,"w")
        if not file then return false end
        local ok=pcall(io.write,file,bytes)
        local closed=pcall(io.close,file)
        return ok and closed and header(target,8193)==bytes
    end
    function SourcePersistence.track(w)
        live[w]=true
        w.sourceEmpty=true
        w.initialTimer=w.timerSource
    end
    function SourcePersistence.loaded(w,empty,supported)
        w.sourceEdited,w.sourceNext,w.sourceAttempts=nil,nil,0
        w.sourceEmpty,w.sourceLocked=empty,not supported
        w.sourcePending=supported and not empty or nil
    end
    function SourcePersistence.queue(w)
        if not w.sourceLocked and (not w.sourceEmpty or w.sourceEdited) then
            w.sourcePending,w.sourceEmpty,w.sourceAttempts,w.sourceNext=true,false,0,nil
        end
    end
    function SourcePersistence.copy(w,key,now)
        if not w.sourcePending or not single(w,key) then return end
        if w.sourceNext and now<w.sourceNext and now>=w.sourceNext-10 then return end
        local ok,done=pcall(save,w,key)
        if ok and done then w.sourcePending,w.sourceProblem=nil,nil
        else
            w.sourceProblem="Source backup not updated"
            w.sourceAttempts=(w.sourceAttempts or 0)+1
            if w.sourceAttempts>=3 then w.sourcePending=nil else w.sourceNext=now+5*w.sourceAttempts end
        end
    end
    local function recover(w,key)
        if not w.sourceEmpty or w.sourceEdited or w.sourceLocked or not single(w,key) then return end
        for _,k in ipairs(SOURCE_KEYS) do
            if w[k] and not (k=="timerSource" and w[k]==w.initialTimer) then return end
        end
        local backup=newest(key,true)
        if not backup then return end
        local fields,names,count,index={}, {},0,0
        for item in (backup.list..";"):gmatch("([^;]*);") do
            index=index+1
            local k=SOURCE_KEYS[index]
            if not k then return end
            if item~="" then
                if SourcePersistence.prefix=="gs" and k=="armSource" then return end
                local c,m,o=item:match("^(%-?%d+),(%-?%d+),(%-?%d+),")
                if not c then return end
                local ok,s=pcall(system.getSource,{category=tonumber(c),member=tonumber(m),options=tonumber(o)})
                if ok and s then
                    local valid,identity,name=pcall(describe,s)
                    if valid and identity==item then
                        fields[k]=s;count=count+1
                        if count<=3 then names[count]=name end
                    end
                end
            end
        end
        if index==#SOURCE_KEYS and count>0 then return fields,count,table.concat(names,", "),backup.list end
    end
    function SourcePersistence.offer(w,key,panel,current,note,apply)
        if not single(w,key) then note("Source copy needs one widget per model.");return end
        if w.sourceProblem then note(w.sourceProblem) end
        local fields,count,names,list=recover(w,key)
        if not fields or not current() then return end
        form.addButton(form.addLine("Source backup ("..count..")",panel),nil,{text="Review...",press=function()
            if not current() or w.sourceEdited then return end
            FormLifecycle.openDialog({title="Restore matching sources?",
                message="Restore "..count.." checked selections including "..names.."? Check all fields before flying.",
                buttons={{label="Cancel",action=function() return true end},
                    {label="Restore",action=function()
                        if not current() then return true end
                        local latest,n,_,check=recover(w,key)
                        if latest and n==count and check==list and current() then
                            for k in pairs(fields) do if not latest[k] then return true end end
                            w.sourceEdited=true
                            apply(latest)
                        end
                        return true
                    end}}})
        end})
    end
end

local function read(widget)
    if not validWidget(widget) then return end
    widget.smartArgs, widget.smartFuel, widget.pendingBatteryMessage = nil, nil, nil
    widget.configPending = nil -- read() performs the complete load below
    widget.navigation = nil
    DisplayControl.clear(widget)
    widget.configKey = modelKey()
    local record, base, problem = configLoad(widget.configKey)
    widget.configError, widget.configPath = problem, base
    widget.configPayload = record and record.payload or nil
    -- Current source schema only. Scalar settings use this major version's namespace.
    local first, native = storage.read("v"), {}
    if first == "VD4" then
        for index, key in ipairs(SOURCE_KEYS) do native[key] = storage.read(string.char(96 + index)) end
    elseif first ~= nil then
        widget.configError = "Unsupported source storage; reselect sources"
    end
    local restored, retained = SourcePersistence.decode(native, restoreSource)
    settingValues = record and record.values or {}
    widget.chemistry = numberSetting("chemistry", 0, 0, #TYPES)
    widget.cellCount = numberSetting("cellCount", 0, 0, 16)
    widget.capacityMah = numberSetting("capacityMah", 0, 0, 100000)
    widget.idleCurrentFloorDeciA = numberSetting("idleCurrentFloorDeciA", 3, 3, 15)
    widget.alertInterval = numberSetting("alertInterval", 10, 1, 600)
    widget.mahDisplay = numberSetting("mahDisplay", 1, 1, 2)
    widget.alarmEnabled = settingRead("alarmEnabled") ~= false
    local sound = settingRead("alarmSound")
    widget.alarmSound = type(sound) == "string" and sound or ""
    local folder = settingRead("audioFolder")
    widget.audioFolder = type(folder) == "string" and folder ~= "" and folder or "/audio"
    widget.backgroundMode = numberSetting("backgroundMode", 1, 1, 3)
    for _, key in ipairs({"backgroundColor", "accentColor"}) do
        local value = settingRead(key)
        if finite(value) then widget[key] = value end
    end
    widget.bottomDisplay = numberSetting("bottomDisplay", 2, 1, 2)
    widget.bottomMinimum = numberSetting("bottomMinimum", 0, -100000, 999999)
    widget.bottomMaximum = numberSetting("bottomMaximum", 100, -99999, 1000000)
    widget.bottomMaximum = math.max(widget.bottomMinimum + 1, widget.bottomMaximum)
    widget.bottomDecimals = numberSetting("bottomDecimals", -1, -1, 3)
    widget.redZone = numberSetting("redZone", 85, 10, 100)
    widget.signalMinimum = numberSetting("signalMinimum", 0, -150, 199)
    widget.signalMaximum = numberSetting("signalMaximum", 100, -149, 200)
    widget.signalMaximum = math.max(widget.signalMinimum + 1, widget.signalMaximum)
    widget.preview = settingRead("preview") == true
    for _, key in ipairs({"imageName", "bottomLabel", "fontPath"}) do
        local value = settingRead(key)
        widget[key] = type(value) == "string" and value or ""
    end
    widget.imageMode = numberSetting("imageMode", 1, 1, 3)
    widget.displayStyle = numberSetting("displayStyle", 1, 1, 2)
    widget.alarmEstimate = settingRead("alarmEstimate") ~= false
    widget.batteryReserve = numberSetting("batteryReserve", SETTING_MAP.batteryReserve[2])
    widget.rxAlarm = settingRead("rxAlarm") ~= false
    widget.rxLimitDeciV = numberSetting("rxLimitDeciV", SETTING_MAP.rxLimitDeciV[2])
    -- A surviving VD4 source block alone still uses the historical fallback.
    widget.batteryMethod = numberSetting("batteryMethod", first=="VD4" and 1 or SETTING_MAP.batteryMethod[2])
    widget.smartWarn = numberSetting("smartWarn", SETTING_MAP.smartWarn[2])
    widget.smartCritical = numberSetting("smartCritical", SETTING_MAP.smartCritical[2])
    for _, key in ipairs(SOURCE_KEYS) do
        local value = native[key]
        if key ~= "timerSource" or value ~= nil then widget[key] = restored[key] end
    end
    local options = {
        {"deckMode", 6, 1, 8}, {"customPosition", 3, 1, 3},
        {"rpmMode", 1, 1, 2}, {"motorKV", 0, 0, 10000},
        {"loadFactor", 100, 10, 100}, {"rpmScale", 1, 1, 2},
        {"rpmMaximum", 12000, 1000, 200000}, {"wattMaximum", 2000, 10, 100000},
        {"cellMaximum", 440, 200, 500}, {"flightMinimum", 60, 60, 3600},
        {"throttleThreshold", 50, 10, 100}, {"highThrottleSeconds", 5, 1, 120},
        {"endDelay", 10, 3, 120}, {"throttleMinimum", -1024, -2048, 2047},
        {"throttleMaximum", 1024, -2047, 2048}, {"rfWarnDB", 35, -149, 200},
        {"rfCriticalDB", 32, -150, 199}, {"rfWarnPercent", 95, 1, 100},
        {"rfCriticalPercent", 50, 0, 99},
    }
    for _, option in ipairs(options) do widget[option[1]] = numberSetting(option[1], option[2], option[3], option[4]) end
    local profileDefault = 1
    widget.rf1Profile = numberSetting("rf1Profile", profileDefault, 1, 3)
    widget.rf2Profile = numberSetting("rf2Profile", profileDefault, 1, 3)
    widget.rf2WarnDB = numberSetting("rf2WarnDB", widget.rfWarnDB, -149, 200)
    widget.rf2CriticalDB = numberSetting("rf2CriticalDB", widget.rfCriticalDB, -150, 199)
    widget.rf2WarnPercent = numberSetting("rf2WarnPercent", widget.rfWarnPercent, 1, 100)
    widget.rf2CriticalPercent = numberSetting("rf2CriticalPercent", widget.rfCriticalPercent, 0, 99)
    widget.logEnabled = settingRead("logEnabled") == true
    widget.autoLogEnabled = settingRead("autoLogEnabled") == true
    widget.autoLogDelay = numberSetting("autoLogDelay", 5, 0, 120)
    widget.autoLogSession, widget.autoLogSeen, widget.autoLogDue = nil, nil, nil
    if widget.throttleMaximum <= widget.throttleMinimum then widget.throttleMaximum = widget.throttleMinimum + 1 end
    if widget.rfCriticalDB > widget.rfWarnDB then widget.rfCriticalDB = widget.rfWarnDB end
    if widget.rfCriticalPercent > widget.rfWarnPercent then widget.rfCriticalPercent = widget.rfWarnPercent end
    widget.rf2CriticalDB = math.min(widget.rf2CriticalDB, widget.rf2WarnDB)
    widget.rf2CriticalPercent = math.min(widget.rf2CriticalPercent, widget.rf2WarnPercent)
    settingValues = nil
    widget.sourceFallback, widget.sourceReadModel = retained, widget.configKey
    widget.imageDirty, widget.fontDirty = true, true
    -- Loading refreshes runtime state; it must not itself request a model save.
    changed(widget, nil, false)
    SourcePersistence.loaded(widget,first==nil,first==nil or first=="VD4")
end
local function write(widget)
    if not validWidget(widget) then return end
    ensureConfig(widget)
    local ok, problem = configSave(widget)
    widget.configError = not ok and problem or nil
    if not ok then print("VoltDeck settings NOT saved: " .. problem) end
    -- Header and sources must be read/written in this exact order.
    local sourceModel = modelKey()
    storage.write("v", "VD4")
    for index, key in ipairs(SOURCE_KEYS) do storage.write(string.char(96 + index), SourcePersistence.value(widget, key, widget[key], sourceModel) or "") end
    if ok and sourceModel==widget.configKey then SourcePersistence.queue(widget) end
end





-- Source names and canonical units remain available without a live reading.


-- Visual profiles only; a frequency label cannot identify the radio protocol.
local function rfLimits(widget, unit, channel)
    local second = channel == 2
    local profile = second and widget.rf2Profile or widget.rf1Profile
    local warning, critical
    if unit == "%" then
        warning = second and widget.rf2WarnPercent or widget.rfWarnPercent
        critical = second and widget.rf2CriticalPercent or widget.rfCriticalPercent
        if profile ~= 3 then warning, critical = 95, 50 end
    else
        warning = second and widget.rf2WarnDB or widget.rfWarnDB
        critical = second and widget.rf2CriticalDB or widget.rfCriticalDB
        if profile == 1 then warning, critical = 35, 32
        elseif profile == 2 then warning, critical = 45, 42 end
    end
    return unit == "%" and 0 or widget.signalMinimum,
        unit == "%" and 100 or widget.signalMaximum, warning, critical,
        profile == 1 and "ACCESS/TD/TW" or profile == 2 and "ACCST" or "Custom"
end

-- ETHOS uses io.read(handle, byteCount), not the standard Lua file:read().
-- Only resource changes perform file I/O; no file is left open on an error.
local function integer(bytes, offset, count, little)
    if not bytes or offset + count - 1 > #bytes then return nil end
    local value = 0
    for index = 0, count - 1 do
        local position = little and offset + count - 1 - index or offset + index
        value = value * 256 + bytes:byte(position)
    end
    return value
end

local function imagePath(name)
    if type(name) ~= "string" then return "" end
    name = name:gsub("\\", "/")
    if name == "" or name:sub(-1) == "/" or name:find("..", 1, true) then return "" end
    name = name:gsub("^BITMAPS:/", "/bitmaps/")
    if not name:find("/", 1, true) and not name:find(":", 1, true) then
        name = "/bitmaps/models/" .. name
    end
    return name
end

local function imageSize(bytes)
    if not bytes then return nil, nil, "Image file unavailable" end
    if bytes:sub(1, 8) == "\137PNG\r\n\26\n" and bytes:sub(13, 16) == "IHDR" then
        local depth, kind = bytes:byte(25), bytes:byte(26)
        if depth ~= 8 or (kind ~= 2 and kind ~= 6) then
            return nil, nil, "Use 8-bit RGB/RGBA PNG"
        end
        return integer(bytes, 17, 4), integer(bytes, 21, 4)
    elseif bytes:sub(1, 2) == "BM" then
        local height = integer(bytes, 23, 4, true)
        -- Top-down BITMAPV4 files stalled this simulator's native decoder.
        if height and height >= 2147483648 then
            return nil, nil, "Top-down BMP not supported; use PNG"
        end
        return integer(bytes, 19, 4, true), height
    elseif bytes:sub(1, 2) == "\255\216" then
        -- Bounded JPEG SOF search. Refuse unusual headers instead of a blind allocation.
        local position = 3
        while position + 8 <= #bytes do
            if bytes:byte(position) ~= 255 then return nil, nil, "Invalid JPEG header" end
            local marker = bytes:byte(position + 1)
            if marker == 255 then position = position + 1
            elseif marker == 216 or marker == 1 or (marker >= 208 and marker <= 215) then
                position = position + 2
            else
                local length = integer(bytes, position + 2, 2)
                if not length or length < 2 then break end
                if marker >= 192 and marker <= 207 and marker ~= 196 and marker ~= 200 and marker ~= 204 then
                    return integer(bytes, position + 7, 2), integer(bytes, position + 5, 2)
                end
                if marker == 218 or marker == 217 then break end
                position = position + length + 2
            end
        end
        return nil, nil, "JPEG header too long; use PNG"
    end
    return nil, nil, "Unsupported image header"
end

local function collectResources()
    if type(collectgarbage) == "function" then pcall(collectgarbage, "collect") end
end

local function memory()
    local ok, result = pcall(system.getMemoryUsage)
    if ok and type(result) == "table" then return result end
    return {}
end

local function updateResources(widget)
    local requested = widget.imageName
    if widget.imageMode == 1 then
        local ok, name = pcall(model.bitmap)
        requested = ok and name or ""
    elseif widget.imageMode == 3 then requested = "" end
    local path = imagePath(requested)
    if widget.loadedImagePath ~= path then widget.imageDirty = true end
    -- A full collection walks the whole shared Lua heap, including other apps.
    -- Run it at most once here, and only when a bitmap or font is released or loaded.
    local collected = false
    if widget.imageDirty then
        DisplayControl.clear(widget)
        local released = widget.modelImage ~= nil
        widget.modelImage, widget.imageError, widget.imagePixels = nil, nil, 0
        widget.imageDirty, widget.loadedImagePath = false, path
        widget.refresh = true
        if released or (path ~= "" and not BITMAP_CACHE[path]) then collectResources(); collected = true end
        if path ~= "" then
            local width, height, problem = imageSize(header(path, 4096))
            if not width or not height or width < 1 or height < 1 then
                widget.imageError = problem or "Invalid image dimensions"
            elseif width > 800 or height > 480 or width * height > MAX_IMAGE_PIXELS then
                widget.imageError = "Max 160k pixels; try 290x191"
            else
                widget.imagePixels, widget.imageWidth, widget.imageHeight = width * height, width, height
                widget.modelImage = BITMAP_CACHE[path]
                if not widget.modelImage then
                    local available = memory().luaBitmapsRamAvailable
                    -- Allow for transparency/decoder overhead and leave a reserve.
                    if finite(available) and available < width * height * 4 + BITMAP_RESERVE then
                        widget.imageError = "Not enough bitmap memory"
                    else
                        local ok, bitmap = pcall(lcd.loadBitmap, path, false)
                        if ok and bitmap then
                            widget.modelImage, BITMAP_CACHE[path] = bitmap, bitmap
                        else widget.imageError = "Image could not be decoded" end
                    end
                end
            end
            if widget.imageError then print("VoltDeck: " .. widget.imageError .. " [" .. path .. "]") end
        end
    end
    if widget.fontDirty then
        DisplayControl.clear(widget)
        local released = widget.valueFont ~= nil
        widget.valueFont, widget.fontDirty = nil, false
        if not collected and (released or widget.fontPath ~= "") then collectResources() end
        if widget.fontPath ~= "" then
            local available = memory().luaRamAvailable
            if not finite(available) or available > 131072 then
                local ok, font = pcall(lcd.loadFont, widget.fontPath)
                if ok and finite(font) then widget.valueFont = font end
            end
        end
    end
end

local function voltagePercent(widget, voltage)
    if not voltage or voltage <= 0 or not batteryConfigured(widget) then return nil end
    local chemistry = TYPES[widget.chemistry]
    return clamp((voltage / widget.cellCount - chemistry.empty)
        * 100 / (chemistry.full - chemistry.empty), 0, 100)
end

local function normalizeAudioFolder(folder)
    folder = type(folder) == "string" and folder or ""
    folder = folder:gsub("\\", "/"):gsub("/+$", "")
    if folder == "" then return "/audio" end
    if folder:sub(1, 1) ~= "/" and not folder:match("^%a+:") then folder = "/" .. folder end
    return folder
end

local function audioPath(folder, filename)
    if type(filename) ~= "string" or filename == "" then return "" end
    filename = filename:gsub("\\", "/")
    local path = filename
    if filename:sub(1, 1) ~= "/" and not filename:match("^%a+:") then
        path = normalizeAudioFolder(folder) .. "/" .. filename
    end
    if not path:lower():match("%.wav$") then path = path .. ".wav" end
    return path
end

local function audioInfo(path)
    local bytes = header(path, 4096)
    if not bytes or bytes:sub(1, 4) ~= "RIFF" or bytes:sub(9, 12) ~= "WAVE" then return nil end
    local position, rate, valid = 13, nil, false
    while position + 7 <= #bytes do
        local kind = bytes:sub(position, position + 3)
        local length = integer(bytes, position + 4, 4, true)
        if not length then return nil end
        if kind == "fmt " and length >= 16 then
            valid = integer(bytes, position + 8, 2, true) == 1
                and integer(bytes, position + 10, 2, true) == 1
                and integer(bytes, position + 12, 4, true) == 32000
                and integer(bytes, position + 22, 2, true) == 16
            rate = integer(bytes, position + 16, 4, true)
        elseif kind == "data" then
            if valid and rate == 64000 and length > 0 then return length / rate end
            return nil
        end
        position = position + 8 + length + length % 2
    end
end


-- Computed values are read-only: never create or change the user's sensors/mixes.
local function switchOn(source)
    local category
    source, category = selectedSource(source)
    if not source then return false end
    -- Always on is unconditional, not a positive analog value.
    if CATEGORY_ALWAYS_ON ~= nil and category == CATEGORY_ALWAYS_ON then return true, true end
    local ok, value = pcall(DeckCore.readValue, source)
    if not ok then return false, nil end
    -- Generic state() is validity for some sources: valid does not imply ON.
    return value == true or (finite(value) and value > 0), value
end

local function armIsOff(source)
    local selected, category = selectedSource(source)
    if not selected or (CATEGORY_ALWAYS_ON ~= nil and category == CATEGORY_ALWAYS_ON) then return false end
    local ok, active, raw = pcall(DeckCore.readStateValue, selected)
    if not ok or (active == false and category == CATEGORY_TELEMETRY_SENSOR) then return false end
    return raw == false or (finite(raw) and raw <= 0)
end

local function clearPackCheckWindow(state, blocker)
    state.idleSince, state.minimum, state.maximum = nil, nil, nil
    state.ready, state.sample, state.window = false, nil, nil
    state.blocker, state.rejectedSpan = blocker, nil
end

local function samePackSetup(widget, state, key)
    return state and state.key == key and state.source == widget.consumptionSource
        and state.voltageSource == widget.voltageSource and state.currentSource == widget.currentSource
        and state.armSource == widget.armSource and state.capacity == widget.capacityMah
        and state.cells == widget.cellCount and state.chemistry == widget.chemistry
        and state.method == widget.batteryMethod and state.endDelay == widget.endDelay
        and state.idleCurrentFloorDeciA == widget.idleCurrentFloorDeciA
end
local function samePackCheck(widget, state, generation)
    return validPoll(widget) and widget.packCheckState == state and not widget.preview
        and samePackSetup(widget, state, state.key) and widget.configGeneration == generation
        and widget.batteryMethod == 1
        and (widget.batteryStates and widget.batteryStates.Pack) == state.pack
end

local function packCheckCurrent(widget)
    local floor = finite(widget.idleCurrentFloorDeciA)
        and round(clamp(widget.idleCurrentFloorDeciA, 3, 15)) / 10 or PACK_CHECK_MIN_CURRENT
    return math.min(PACK_CHECK_MAX_CURRENT, math.max(floor, 3 * widget.capacityMah / 20000))
end

local function packCheckCurrentExceeded(widget, current)
    -- Native telemetry can represent 0.6 A as 0.600000024 A. Allow only
    -- one microampere of numeric rounding at the calculated boundary.
    return current > packCheckCurrent(widget) + 0.000001
end

local function packReferenceBP(chemistry, cellMv)
    local curve = chemistry.checkCurve
    if not curve then return nil end
    if cellMv <= curve[1] then return 0 end
    for index = 2, #curve do
        if cellMv <= curve[index] then
            return round((PACK_OCV_SOC[index - 1] + (cellMv - curve[index - 1])
                * (PACK_OCV_SOC[index] - PACK_OCV_SOC[index - 1])
                / (curve[index] - curve[index - 1])) * 100)
        end
    end
    return 10000
end

local function packDecision(widget, voltage, used, maximumVoltage)
    local chemistry = TYPES[widget.chemistry]
    local cellMv = round(voltage * 1000 / widget.cellCount)
    local maximumCellMv = round((maximumVoltage or voltage) * 1000 / widget.cellCount)
    local counterBP = round(clamp((widget.capacityMah - used) / widget.capacityMah, 0, 1) * 10000)
    local referenceLowBP = packReferenceBP(chemistry, cellMv)
    local referenceHighBP = packReferenceBP(chemistry, maximumCellMv)
    local referenceBP = referenceLowBP
    -- Test both ends of the observed window; never select a favorable sample.
    if referenceLowBP and math.abs(counterBP - referenceHighBP) > math.abs(counterBP - referenceLowBP) then
        referenceBP = referenceHighBP
    end
    local deltaBP = referenceBP and counterBP - referenceBP or nil
    local band = "manual"
    if maximumCellMv > round(chemistry.full * 1000) + 150 then band = "cells"
    elseif deltaBP and math.abs(deltaBP) > PACK_CHECK_MANUAL_BP then band = "blocked"
    elseif deltaBP and math.abs(deltaBP) <= PACK_CHECK_AUTO_BP then band = "auto" end
    return {cellMv = cellMv, counterBP = counterBP, referenceBP = referenceBP,
        referenceLowBP = referenceLowBP, referenceHighBP = referenceHighBP,
        minimumMv = round(voltage * 1000), maximumMv = round((maximumVoltage or voltage) * 1000),
        deltaBP = deltaBP, band = band}
end

local function packDifference(decision)
    return decision.deltaBP and math.ceil(math.abs(decision.deltaBP) / 10) / 10 or nil
end

local function samePackDecision(a, b)
    return a and b and a.band == b.band and packDifference(a) == packDifference(b)
        and round(a.counterBP / 10) == round(b.counterBP / 10)
        and (a.referenceLowBP and round(a.referenceLowBP / 10))
            == (b.referenceLowBP and round(b.referenceLowBP / 10))
        and (a.referenceHighBP and round(a.referenceHighBP / 10))
            == (b.referenceHighBP and round(b.referenceHighBP / 10))
        and (a.deltaBP == nil or a.deltaBP >= 0) == (b.deltaBP == nil or b.deltaBP >= 0)
end

-- Module-level reader: the battery check runs in every poll.
local function readPackUnits(state)
    return state.voltageSource:unit(), state.currentSource:unit()
end
local function packUnitsValid(state)
    local ok, vu, cu = pcall(readPackUnits, state)
    if not ok then return false, "Cannot read pack voltage/current units." end
    if vu ~= UNIT_VOLT and vu ~= UNIT_MILLIVOLT then return false, "Pack voltage must use V or mV." end
    if cu ~= UNIT_AMPERE and cu ~= UNIT_MILLIAMPERE then return false, "Current must use A or mA." end
    return true
end

local function packCheckMessage(widget, state)
    if not state then return "Waiting for the first battery readings." end
    if state.blocker == "voltage" then return "Waiting for valid Pack voltage greater than 0 V." end
    if state.blocker == "units" then return state.unitProblem end
    if state.blocker == "model" then return "Waiting for a valid model identity." end
    if state.blocker == "consumption" then return "Waiting for valid consumed mAh, at least 0." end
    if state.blocker == "current" then return "Waiting for valid current, at least 0 A." end
    if state.blocker == "load" then
        return string.format("Current %.3f A exceeds %.3f A. A new 10 s check starts when current is within the limit.",
            state.current, packCheckCurrent(widget))
    end
    local remaining = state.idleSince and math.max(0, math.ceil(PACK_CHECK_SECONDS - (os.clock() - state.idleSince)))
        or PACK_CHECK_SECONDS
    local progress = string.format("Checking battery: %d s remaining. Current limit %.3f A; pack voltage span at most 0.20 V.",
        remaining, packCheckCurrent(widget))
    if state.rejectedSpan then
        return string.format("Pack voltage variation %.3f V exceeded 0.20 V. ", state.rejectedSpan / 1000) .. progress
    end
    return progress
end

local function packDecisionMessage(decision)
    local reference = string.format("%.1f%%", decision.referenceLowBP / 100)
    if decision.referenceLowBP ~= decision.referenceHighBP then
        reference = string.format("%.1f-%.1f%%", decision.referenceLowBP / 100, decision.referenceHighBP / 100)
    end
    local detail = string.format("Counter %.1f%%; voltage reference %s. Worst difference %.1f pp. ",
        decision.counterBP / 100, reference, packDifference(decision))
    if decision.counterBP > decision.referenceLowBP then
        return detail .. "Remaining charge may be overstated against the lowest voltage reference. Check actual charge, Cells / Chemistry and consumed mAh."
    elseif decision.counterBP < decision.referenceHighBP then
        return detail .. "The counter shows less remaining charge. Check consumed mAh, capacity and consumption calibration."
    end
    return detail .. "Check actual charge and consumed mAh."
end

-- Qualify one battery episode, then use its monotonic counter during flight.
-- No voltage/percentage comparison is made after qualification. A reset, long
-- telemetry gap or battery setup change starts a fresh low-load check.
local function checkBatteryCounter(widget, data, used, clock, key, newPack)
    local pack = widget.batteryStates and widget.batteryStates.Pack
    local state, generation = widget.packCheckState, widget.configGeneration
    local sameSetup = samePackSetup(widget, state, key)
    local expired = state and state.lossSince and data.voltage ~= nil
        and clock - state.lossSince >= widget.endDelay
    local clockChanged = state and state.lastClock and (clock < state.lastClock
        or clock - state.lastClock >= widget.endDelay)
    if not sameSetup or newPack or state.pack ~= pack or state.recheck or expired or clockChanged then
        state = {pack = pack, key = key, source = widget.consumptionSource,
            voltageSource = widget.voltageSource, currentSource = widget.currentSource,
            armSource = widget.armSource, capacity = widget.capacityMah,
            cells = widget.cellCount, chemistry = widget.chemistry,
            method = widget.batteryMethod, endDelay = widget.endDelay,
            idleCurrentFloorDeciA = widget.idleCurrentFloorDeciA}
        widget.packCheckState = state
    end
    if state.lastClock and clock - state.lastClock > 1 then clearPackCheckWindow(state) end
    state.lastClock = clock
    if widget.batteryMethod ~= 1 then clearPackCheckWindow(state); return used end
    state.current = data.current
    if data.voltage == nil then
        state.lossSince = state.lossSince or clock
        if clock - state.lossSince >= widget.endDelay then state.qualified = nil end
        clearPackCheckWindow(state, "voltage")
        data.packCheckPending = true
        return nil
    end
    state.lossSince = nil
    if pack and pack.uncertain and not state.requiresCounterAcceptance then
        state.qualified, state.requiresCounterAcceptance, state.problem = nil, true, nil
        clearPackCheckWindow(state)
    end
    local unitsOK, unitProblem = packUnitsValid(state)
    if not samePackCheck(widget, state, generation) then
        if validWidget(widget) then widget.nextPoll = 0 end
        return nil
    end
    if not unitsOK or not key or data.used == nil then
        clearPackCheckWindow(state, not unitsOK and "units" or not key and "model" or "consumption")
        state.unitProblem = unitProblem
        data.packCheckPending = true; return nil
    end
    if state.qualified then return used end
    data.packCheckPending = true
    if data.current == nil or data.current < 0 or packCheckCurrentExceeded(widget, data.current) then
        clearPackCheckWindow(state, data.current ~= nil and packCheckCurrentExceeded(widget, data.current) and "load" or "current")
        return nil
    end
    local packMv = round(data.voltage * 1000)
    local span = math.max(state.maximum or packMv, packMv) - math.min(state.minimum or packMv, packMv)
    if not state.idleSince or span > PACK_CHECK_STABILITY_MV then
        clearPackCheckWindow(state)
        state.idleSince, state.minimum, state.maximum, state.window = clock, packMv, packMv, {}
        state.rejectedSpan = span > PACK_CHECK_STABILITY_MV and span or nil
        state.problem = nil
    else
        state.minimum, state.maximum = math.min(state.minimum, packMv), math.max(state.maximum, packMv)
    end
    if clock - state.idleSince >= PACK_CHECK_SECONDS then
        local decision = packDecision(widget, state.minimum / 1000, data.used, state.maximum / 1000)
        state.ready, state.sample = true, decision
        if decision.band == "auto" and not state.requiresCounterAcceptance then
            state.qualified, state.problem, data.packCheckPending = true, nil, nil
            return used
        end
        state.problem = decision.band == "cells" and "cells"
            or (decision.referenceBP == nil and "profile" or "counter")
        data.packCheck, data.packCheckPending = state.problem, nil
    end
    return nil
end

local function throttlePercent(widget)
    local value = sample(widget.throttleSource, "control")
    if value == nil then return nil end
    return clamp((value - widget.throttleMinimum) * 100
        / math.max(1, widget.throttleMaximum - widget.throttleMinimum), 0, 100), value
end

-- Check the configured ground signals even when logging is off. Unresolved
-- saved sources are not equivalent to a deliberate choice of None.
local function freshControl(source, age)
    local selected, category = selectedSource(source)
    return selected and category ~= nil and (category ~= CATEGORY_TELEMETRY_SENSOR or SmartFuel.fresh(selected, age))
end
-- Keep an unreadable switch distinct from a positive command. Neither is
-- evidence that the model is on the ground and safe to check again.
local function smartSwitch(source, age, invalid, active)
    if not source then return end
    if not freshControl(source, age) then return invalid end
    local on, raw = switchOn(source)
    if on then return active end
    if raw ~= false and not finite(raw) then return invalid end
end
local function smartGround(w, a)
    local missing = w.sourceFallback
    if missing and (missing.armSource or missing.airborneSource or missing.throttleSource or missing.rpmSource) then
        return false, "CHECK SOURCES"
    end
    local blocker = smartSwitch(a.armSource, a.fresh, "CHECK ARM", "MOTOR ARMED")
        or smartSwitch(a.airborneSource, a.fresh, "CHECK AIRBORNE", "IN FLIGHT")
    if blocker then return false, blocker end
    if a.throttleSource then
        local throttle = throttlePercent(w)
        if not throttle or not freshControl(a.throttleSource, a.fresh) then return false, "CHECK THROTTLE" end
        if throttle > 5 then return false, "THROTTLE HIGH" end
    end
    if a.rpmSource then
        local rpm = sample(a.rpmSource, "rpm")
        if not rpm or rpm < 0 or not freshControl(a.rpmSource, a.fresh) then return false, "CHECK RPM" end
        if rpm > 0 then return false, "MOTOR RUNNING" end
    end
    return true
end

local function updateSmart(w, d, key, clock)
    local a = w.smartArgs
    if not sameSmartSetup(w, a) or a.model ~= key then
        a = {model = key, chemistry = w.chemistry, cells = w.cellCount, capacity = w.capacityMah,
            delay = w.endDelay, idle = packCheckCurrent(w), floor = w.idleCurrentFloorDeciA, fresh = 3,
            voltageSource = w.voltageSource, currentSource = w.currentSource, consumptionSource = w.consumptionSource,
            armSource = w.armSource, airborneSource = w.airborneSource, rpmSource = w.rpmSource,
            throttleSource = w.throttleSource, minimum = w.throttleMinimum, maximum = w.throttleMaximum}
        w.smartArgs, w.smartFuel = a, {}
    end
    a.valid = key ~= nil and key == w.configKey
    a.problem = not a.valid and "CHECK MODEL" or nil
    -- Reclassify the original start without replacing the locked session.
    a.warn, a.critical = w.smartWarn, w.smartCritical
    a.ground, a.idleStatus = smartGround(w, a)
    if not validPoll(w) or w.smartArgs ~= a then return end
    local s = SmartFuel.update(w.smartFuel, clock, a)
    if not validPoll(w) or w.smartArgs ~= a then return end
    -- Use the same pack presence rule for Smart Fuel and the flight log.
    d.voltage, d.current = s.voltage and s.voltage > 1 and s.voltage or nil, s.current
    d.used, d.remaining, d.percent = s.used, s.remaining, s.percent
    d.smart, d.estimated, d.smartStatus = true, true, s.status
    if s.ready then
        d.smartBand, d.smartAccepted, d.smartAlert = s.band, s.accepted, s.alert
    else
        d.packCheckPending = true
        d.packWait = s.reason == "setup" and "LiPo / LiHV ONLY" or s.status
    end
end

local function counterRecord(session, bytes)
    if not bytes then return nil end
    local identity, sequence, count, check = bytes:match("^VD2|(%x+)|(%d+)|(%d+)|(%d+)\n$")
    if not identity then return nil end
    local body = "VD2|" .. identity .. "|" .. sequence .. "|" .. count .. "|"
    if tonumber(check) ~= digest(body) then return nil end
    if identity ~= session.identity then session.storeBlocked = true; return nil end
    sequence, count = tonumber(sequence), tonumber(count)
    if not sequence or sequence > 1000000000 or not count or count > 999999 then return nil end
    return {sequence = sequence, count = count}
end

local function newSession(key)
    local session = {key = key, identity = identityHex(key), count = 0, sequence = 0,
        revision = 0, retryAt = 0, attempts = 0}
    session.basePath = "/scripts/vd" .. string.format("%08x", digest(key))
    local aBytes, bBytes = header(session.basePath .. "a.dat", 1024), header(session.basePath .. "b.dat", 1024)
    local a, b = counterRecord(session, aBytes), counterRecord(session, bBytes)
    local latest = a
    if b and (not a or b.sequence > a.sequence) then latest = b end
    if latest then session.count, session.sequence = latest.count, latest.sequence
    elseif aBytes or bBytes then session.storeBlocked = true end
    if session.storeBlocked then session.error = "Counter file invalid" end
    return session
end

-- Two alternating, checked slots retain the last valid count across an interrupted
-- write/reset. Only the tiny counter is persisted; all graphs and stats stay in RAM.
local function saveCounter(session)
    if session.storeBlocked then return false end
    local sequence = session.sequence + 1
    local body = "VD2|" .. session.identity .. "|" .. sequence .. "|" .. session.count .. "|"
    local bytes = body .. digest(body) .. "\n"
    local path = session.basePath .. (sequence % 2 == 1 and "a.dat" or "b.dat")
    local ok, handle = pcall(io.open, path, "w")
    if not ok or not handle then session.error = "Counter save failed"; return false end
    local wrote = pcall(io.write, handle, bytes)
    local closed = pcall(io.close, handle)
    if wrote and closed and header(path, 1024) == bytes then
        session.sequence, session.error, session.pending = sequence, nil, false
        return true
    end
    session.error = "Counter save failed"
    return false
end

local function minimum(a, b)
    if a == nil then return b end
    if b == nil then return a end
    return math.min(a, b)
end

local function graphSample(flight, clock, rf1, rf2)
    local history = flight.history
    history.low1, history.low2 = minimum(history.low1, rf1), minimum(history.low2, rf2)
    history.gap1, history.gap2 = history.gap1 or rf1 == nil, history.gap2 or rf2 == nil
    if clock < history.next then return false end
    if history.count == HISTORY_POINTS then
        -- Pairwise minimum compression keeps brief low-signal events, never averages
        -- them away. Gap flags prevent a line claiming reception across missing data.
        for index = 1, HISTORY_POINTS / 2 do
            local a, b = index * 2 - 1, index * 2
            history.rf1[index] = minimum(history.rf1[a], history.rf1[b])
            history.rf2[index] = minimum(history.rf2[a], history.rf2[b])
            history.missing1[index] = history.missing1[a] or history.missing1[b]
            history.missing2[index] = history.missing2[a] or history.missing2[b]
            history.times[index] = history.times[b]
        end
        for index = HISTORY_POINTS / 2 + 1, HISTORY_POINTS do
            history.rf1[index], history.rf2[index], history.times[index] = nil, nil, nil
            history.missing1[index], history.missing2[index] = nil, nil
        end
        history.count, history.interval = HISTORY_POINTS / 2, history.interval * 2
        history.compaction = (history.compaction or 0) + 1
    end
    local index = history.count + 1
    history.count = index
    history.rf1[index], history.rf2[index] = history.low1, history.low2
    history.missing1[index], history.missing2[index] = history.gap1, history.gap2
    history.times[index] = clock - flight.started
    history.low1, history.low2, history.gap1, history.gap2 = nil, nil, false, false
    history.next = clock + history.interval
    history.revision = (history.revision or 0) + 1
    return true
end

local function updateFlightDiagnostics(widget, data, key)
    local session = widget.flightSession
    local flight = session and session.current
    data.logDuration = flight and math.floor(flight.duration * 10) / 10 or 0
    data.logHighTime = flight and math.floor(flight.highTime * 10) / 10 or 0
    data.logCounted = flight and flight.counted or false
    data.logStoreError = session and session.error or nil
    if not widget.logEnabled then data.logReason = "LOG DISABLED"
    elseif widget.preview then data.logReason = "PREVIEW ENABLED"
    elseif not key then data.logReason = "MODEL ID UNAVAILABLE"
    elseif session and session.owner ~= widget then data.logReason = "ANOTHER WIDGET OWNS LOG"
    elseif data.logLossTime ~= nil then
        data.logReason = "PACK LOSS " .. string.format("%.1f / %d s", data.logLossTime, widget.endDelay)
    elseif session and not flight and session.last and data.voltage == nil then
        data.logReason = "PACK COMPLETE - LAST LOG KEPT"
    elseif not selectedSource(widget.armSource) then data.logReason = "SELECT ARM SOURCE"
    elseif not selectedSource(widget.throttleSource) then data.logReason = "SELECT THROTTLE SOURCE"
    elseif data.throttlePercent == nil then data.logReason = "INVALID THROTTLE"
    elseif flight and not data.armed then data.logReason = "SESSION PAUSED - ARM OFF"
    elseif flight and not data.airborne then data.logReason = "SESSION PAUSED - GATE OFF"
    elseif not data.armed then data.logReason = "ARM CONDITION OFF"
    elseif not data.airborne then data.logReason = "AIRBORNE GATE OFF"
    elseif data.voltage == nil then data.logReason = "NO VALID PACK VOLTAGE"
    elseif data.logCounted then data.logReason = "FLIGHT COUNTED"
    elseif data.logDuration < widget.flightMinimum then data.logReason = "WAITING FOR FLIGHT TIME"
    elseif data.logHighTime < widget.highThrottleSeconds then data.logReason = "WAITING FOR HIGH THROTTLE"
    else data.logReason = "READY" end
    if widget.diagnosticsVisible then
        data.throttleName = sourceDetails(widget.throttleSource, "Not selected", "")
        data.armName = sourceDetails(widget.armSource, "Not selected", "")
        data.gateName = sourceDetails(selectedSource(widget.airborneSource), "Not selected (passes)", "")
    end
end

local function updateFlight(widget, data, clock, key)
    if widget.logEnabled or widget.diagnosticsVisible then
        data.throttlePercent, data.throttleRaw = throttlePercent(widget)
        data.armed, data.armRaw = switchOn(widget.armSource)
        local gateSource = selectedSource(widget.airborneSource)
        data.gateOptional = gateSource == nil
        if gateSource then data.airborne, data.gateRaw = switchOn(gateSource)
        else data.airborne, data.gateRaw = true, nil end
    end
    if not validPoll(widget) then return end
    if not widget.logEnabled or widget.preview or not key then
        if FLIGHT_SESSION and FLIGHT_SESSION.owner == widget then
            -- Disabling logging pauses the pack session; it must not rearm its count.
            FLIGHT_SESSION.owner, FLIGHT_SESSION.lastClock = nil, nil
            if FLIGHT_SESSION.current then FLIGHT_SESSION.current.running = false end
        end
        widget.flightSession = nil
        return
    end
    if not FLIGHT_SESSION or FLIGHT_SESSION.key ~= key then
        local session = newSession(key)
        if not validPoll(widget) then return end
        FLIGHT_SESSION = session
    end
    if not validPoll(widget) then return end
    local session = FLIGHT_SESSION
    widget.flightSession = session
    -- Legacy ETHOS can replace a widget without calling its Lua destroy handler.
    -- An owner that no longer polls must not hold the shared flight log forever.
    -- A handoff pauses the old running interval; no unobserved gap is counted.
    if session.owner and session.owner ~= widget and finite(session.lastClock)
        and clock >= session.lastClock and clock - session.lastClock > 2 then
        session.owner, session.lastClock = nil, nil
        if session.current then session.current.running = false end
    end
    if session.owner and session.owner ~= widget then
        data.logCount, data.logState, data.logRevision = session.count, "Shared log", session.revision
        return
    end
    local dt = session.lastClock and clamp(clock - session.lastClock, 0, 1) or 0
    local armed, throttle, gate = data.armed, data.throttlePercent, data.airborne
    local ready = selectedSource(widget.armSource) ~= nil and throttle ~= nil and data.voltage ~= nil
    if not validPoll(widget) then return end
    if ready and armed and gate and not session.current then
        local source1 = selectedSource(widget.graph1Source) or selectedSource(widget.rssi1Source)
        local source2 = selectedSource(widget.graph2Source) or selectedSource(widget.rssi2Source)
        local name1, unit1 = rfDetails(source1, "RF1")
        local name2, unit2 = rfDetails(source2, "RF2")
        if not validPoll(widget) then return end
        session.current = {started = clock, duration = 0, highTime = 0, modelName = data.modelName,
            source1 = source1, source2 = source2, graphSourcesPinned = true,
            name1 = name1, name2 = name2, unit1 = unit1, unit2 = unit2, counted = false,
            history = {count = 0, interval = 1, next = clock + 1,
                rf1 = {}, rf2 = {}, times = {}, missing1 = {}, missing2 = {}}}
        -- Keep the last qualified record until this candidate actually qualifies.
        dt = 0
    end
    session.owner, session.lastClock = widget, clock
    local flight = session.current
    if flight then
        if data.voltage == nil then
            flight.lossSince = flight.lossSince or clock
        else flight.lossSince = nil end
        local running = armed and ready and gate
        if running then
            -- A resumed motor must not add the preceding paused polling interval.
            local progress = flight.running and dt or 0
            flight.duration = flight.duration + progress
            if throttle >= widget.throttleThreshold then flight.highTime = flight.highTime + progress end
            if data.voltage ~= nil then
                if not flight.minVoltage or data.voltage<flight.minVoltage then
                    flight.minVoltage,flight.minAt,flight.minAmps=data.voltage,flight.duration,data.current
                end
                flight.maxVoltage = math.max(flight.maxVoltage or data.voltage, data.voltage)
            end
            if data.current ~= nil then flight.maxCurrent = math.max(flight.maxCurrent or 0, data.current) end
            if data.rpm ~= nil then flight.maxRPM = math.max(flight.maxRPM or 0, data.rpm) end
            if data.rpmPotential ~= nil then flight.maxPotential = math.max(flight.maxPotential or 0, data.rpmPotential) end
            if data.watts ~= nil then flight.maxWatts = math.max(flight.maxWatts or 0, data.watts) end
            if not flight.counted and flight.duration >= widget.flightMinimum
                and flight.highTime >= widget.highThrottleSeconds then
                flight.counted = true
                session.last = nil
                session.count = math.min(999999, session.count + 1)
                session.pending, session.attempts, session.retryAt = true, 0, clock
            end
        end
        flight.running = running
        -- RF history spans the whole pack session, including motor inspection pauses.
        flight.minRF1, flight.minRF2 = minimum(flight.minRF1, data.graph1), minimum(flight.minRF2, data.graph2)
        if graphSample(flight, clock, data.graph1, data.graph2) then session.revision = session.revision + 1 end
        -- ARM and the optional gate only pause progress. Sustained pack-voltage
        -- absence is the session boundary; short telemetry losses resume this record.
        if flight.lossSince and clock - flight.lossSince >= widget.endDelay then
            flight.elapsed = clock - flight.started
            flight.running = false
            if flight.counted then
                session.last = flight
                session.completedSerial = (session.completedSerial or 0) + 1
                session.completedAt = clock
            end
            session.current = nil
            session.revision = session.revision + 1
        end
    end
    if session.pending and clock >= session.retryAt and session.attempts < 3 then
        session.attempts = session.attempts + 1
        saveCounter(session)
        session.retryAt = clock + 5
    end
    flight = session.current
    data.logCount = session.count
    data.logPaused = flight ~= nil and not flight.running
    data.logShowingLast = session.last ~= nil and (not flight or not flight.counted)
    data.logLossTime = flight and flight.lossSince
        and math.floor((clock - flight.lossSince) * 10) / 10 or nil
    data.logState = session.error or (not selectedSource(widget.armSource) and "Choose arm source")
        or (not selectedSource(widget.throttleSource) and "Choose throttle")
        or (flight and (flight.lossSince and "Pack loss wait"
            or (flight.counted and (flight.running and "FLIGHT" or "FLIGHT paused"))
            or (flight.running and "Qualifying" or "Qualify paused")))
        or (session.last and "Pack complete") or "Ready"
    data.logRevision = session.revision
end

-- Only a newly completed qualified pack session may schedule this one-shot view.
-- Keep no extra flight/history copy, and do not revisit old logs when enabling it.
local function cancelAutoLog(widget)
    widget.autoLogDue = nil
end

local function updateAutoLog(widget, data, clock, key)
    local session = widget.flightSession
    if session ~= widget.autoLogSession then
        widget.autoLogSession = session
        widget.autoLogSeen = session and (session.completedSerial or 0) or 0
        cancelAutoLog(widget)
    end
    if not session or session.key ~= key or not widget.logEnabled or widget.preview then
        cancelAutoLog(widget)
        return
    end
    local serial = session.completedSerial or 0
    if serial ~= widget.autoLogSeen then
        widget.autoLogSeen = serial
        if widget.autoLogEnabled and session.completedAt and session.last
            and data.voltage == nil then
            widget.autoLogDue = session.completedAt + widget.autoLogDelay
        end
    end
    if not widget.autoLogEnabled or data.voltage ~= nil or session.current or not session.last then
        cancelAutoLog(widget)
        return
    end
    if widget.autoLogDue and clock >= widget.autoLogDue then
        cancelAutoLog(widget)
        widget.logVisible, widget.diagnosticsVisible, widget.refresh = true, false, true
    end
end

local function alarm(widget, data, clock)
    local rx = DeckCore.alarmReady(widget, "RX", (data.rx1Low or data.rx2Low) and 0 or nil, 0, widget.rxAlarm, clock)
    local allowed = widget.alarmEnabled and data.low and (not data.estimated or widget.alarmEstimate)
    local state = DeckCore.alarmReady(widget, "Battery", data.percent, widget.batteryReserve, allowed, clock)
    -- The alarm that has waited longest goes first, at a tie the receiver.
    if rx and (not state or (rx.last or -1) <= (state.last or -1)) then
        for _ = 1, 2 do pcall(system.playTone, 1400, 150, 50) end
        if validWidget(widget) then DeckCore.alarmPlayed(widget, rx, clock, widget.alertInterval, 0) end
        return
    end
    if not state then return end
    local path = audioPath(widget.audioFolder, widget.alarmSound)
    if widget.checkedSound ~= path then
        local lookup = {}
        widget.checkedSound, widget.soundDuration = lookup, nil
        local duration = path ~= "" and audioInfo(path) or nil
        -- Preserve resets during file I/O, including a second lookup of this path.
        if not validWidget(widget) or widget.checkedSound ~= lookup then return end
        widget.checkedSound, widget.soundDuration = path, duration
        if path ~= "" and not widget.soundDuration then print("VoltDeck: invalid WAV; using tone [" .. path .. "]") end
    end
    local played = false
    if widget.soundDuration then played = pcall(system.playFile, path) end
    if not validWidget(widget) or widget.checkedSound ~= path then return end
    if not played then pcall(system.playTone, 1200, 250, 50) end
    if not validWidget(widget) or widget.checkedSound ~= path then return end
    DeckCore.alarmPlayed(widget, state, clock, widget.alertInterval, played and widget.soundDuration or 0)
    widget.lastAlert = clock
end

-- Keep the 180-point history; build a 48-bin trace outside paint, in small slices.
local function prepareFlightGraphs(widget, clock)
    local session = widget.flightSession
    local flight = session and ((session.current and session.current.counted and session.current)
        or session.last or session.current)
    local width, height = widget.graphWidth, widget.graphHeight
    if not widget.logVisible or not flight or not width or not height then
        widget.rfGraphs, widget.rfGraphWork = nil, nil
        return false
    end
    local history = flight.history
    local unit1 = flight.unit1 ~= "" and flight.unit1 or "dB"
    local unit2 = flight.unit2 ~= "" and flight.unit2 or "dB"
    unit1, unit2 = unit1 or "dB", unit2 or "dB"
    local signature = table.concat({width, height, widget.signalMinimum,
        widget.signalMaximum, widget.rfWarnDB, widget.rfCriticalDB,
        widget.rfWarnPercent, widget.rfCriticalPercent, widget.rf1Profile, widget.rf2Profile,
        widget.rf2WarnDB, widget.rf2CriticalDB, widget.rf2WarnPercent, widget.rf2CriticalPercent,
        unit1, unit2}, ":")
    local ready, work = widget.rfGraphs, widget.rfGraphWork
    if ready and (ready.flight ~= flight or ready.signature ~= signature) then
        widget.rfGraphs, ready = nil, nil
    end
    local compaction = history.compaction or 0
    if work and (work.flight ~= flight or work.signature ~= signature
        or work.compaction ~= compaction) then
        widget.rfGraphWork, work = nil, nil
    end
    local revision = history.revision or history.count
    local total = math.max(1, math.floor(flight.elapsed or (clock - flight.started)))
    if not work then
        if ready and ready.revision == revision and ready.total == total then return false end
        local sx, sy = width / 800, height / 480
        work = {flight = flight, signature = signature, compaction = compaction,
            revision = revision, total = total, width = width, height = height,
            count = math.min(history.count, HISTORY_POINTS), sampleIndex = 1,
            binIndex = 1, binScale = GRAPH_BINS / total, channels = {}}
        for channel = 1, 2 do
            local unit = channel == 1 and unit1 or unit2
            local low, high, warning, critical = rfLimits(widget, unit, channel)
            work.channels[channel] = {
                readings = channel == 1 and history.rf1 or history.rf2,
                missing = channel == 1 and history.missing1 or history.missing2,
                bins = {}, segments = {},
                minimum = low, maximum = high, warning = warning, critical = critical,
                x = (channel == 1 and 24 or 425) * sx, y = 220 * sy,
                w = 350 * sx, h = 165 * sy,
                dotX = math.min(sx, 1), dotY = math.min(sy, 1),
            }
        end
        widget.rfGraphWork = work
    end
    if work.sampleIndex <= work.count then
        local last = math.min(work.count, work.sampleIndex + GRAPH_SOURCE_STEPS - 1)
        for index = work.sampleIndex, last do
            local time = history.times[index] or 0
            local bin = math.max(1, math.min(GRAPH_BINS,
                math.floor(time * work.binScale) + 1))
            for channel = 1, 2 do
                local graph = work.channels[channel]
                local value, missing = graph.readings[index], graph.missing[index]
                local entry = graph.bins[bin]
                if not entry then entry = {}; graph.bins[bin] = entry end
                if value ~= nil and (entry.value == nil or value < entry.value) then
                    entry.value, entry.time = value, time
                end
                entry.gap = entry.gap or value == nil or missing
            end
        end
        work.sampleIndex = last + 1
        return false
    end
    local last = math.min(GRAPH_BINS, work.binIndex + GRAPH_BIN_STEPS - 1)
    for index = work.binIndex, last do
        for channel = 1, 2 do
            local graph = work.channels[channel]
            local entry = graph.bins[index]
            if entry then
                if entry.value ~= nil then
                    local px = round(graph.x + clamp(entry.time / work.total, 0, 1) * graph.w)
                    local py = round(graph.y + graph.h - clamp((entry.value - graph.minimum)
                        / math.max(1, graph.maximum - graph.minimum), 0, 1) * graph.h)
                    local tone = entry.value <= graph.critical and 3
                        or (entry.value <= graph.warning and 2 or 1)
                    local segments, offset = graph.segments, #graph.segments
                    if graph.previousX and not graph.previousGap and not entry.gap then
                        segments[offset + 1], segments[offset + 2] = graph.previousX, graph.previousY
                        segments[offset + 3], segments[offset + 4] = px, py
                        segments[offset + 6] = 1
                    else
                        segments[offset + 1], segments[offset + 2] =
                            round(px - graph.dotX), round(py - graph.dotY)
                        segments[offset + 3], segments[offset + 4] =
                            round(2 * graph.dotX), round(2 * graph.dotY)
                        segments[offset + 6] = 0
                    end
                    segments[offset + 5] = tone
                    graph.previousX, graph.previousY, graph.previousGap = px, py, entry.gap
                else
                    graph.previousX, graph.previousY, graph.previousGap = nil, nil, true
                end
            end
        end
    end
    work.binIndex = last + 1
    if work.binIndex <= GRAPH_BINS then return false end
    for channel = 1, 2 do
        local graph = work.channels[channel]
        graph.bins, graph.readings, graph.missing = nil, nil, nil
    end
    widget.rfGraphs, widget.rfGraphWork = work, nil
    return true
end

-- Unknown visibility counts as visible, so firmware without the API keeps its behaviour.
local function widgetVisible()
    if type(lcd.isVisible) ~= "function" then return true end
    local ok, visible = pcall(lcd.isVisible)
    return not ok or visible ~= false
end

local function wakeup(widget)
    if not validWidget(widget) then return end
    ensureConfig(widget)
    local clock = os.clock()
    DisplayControl.check(widget, clock)
    if not validWidget(widget) then return end
    if widget.displayControl and widget.displayControl.pending then DisplayControl.request(widget) end
    if not validWidget(widget) then return end
    if widget.focusRepaintAt and clock >= widget.focusRepaintAt then
        widget.focusRepaintAt = nil
        DisplayControl.request(widget)
        if not validWidget(widget) then return end
    end
    -- Telemetry, alarms, battery checks and the flight log keep running while
    -- another full-screen widget is shown. Only display work waits for view.
    local visible = widgetVisible()
    if not validWidget(widget) then return end
    if visible and widget.hiddenPoll then widget.hiddenPoll, widget.nextPoll, widget.refresh = nil, 0, true end
    if clock < widget.nextPoll then return end
    widget.nextPoll = clock + 0.25
    if not visible then widget.hiddenPoll = true end
    if visible or widget.imageDirty or widget.fontDirty then updateResources(widget) end
    if not validPoll(widget) then return end
    -- Read the active model on every poll, including after switching models.
    local nameOK, modelName = pcall(model.name)
    if not validPoll(widget) then return end
    local colors = (visible or not widget.colors) and palette(widget) or widget.colors
    if not validPoll(widget) then return end
    local data = widget.scratch
    for key in pairs(data) do data[key] = nil end
    data.modelName = nameOK and modelName or "VoltDeck"
    local key = modelKey()
    if not validPoll(widget) then return end
    if widget.sourcePending then SourcePersistence.copy(widget,key,clock) end
    if widget.peakModelKey ~= key then
        FormLifecycle.modelChanged(widget,key)
        DisplayControl.clear(widget)
        widget.peakModelKey, widget.peakRPM, widget.peakWatts = key, nil, nil
        widget.alertStates, widget.audioUntil, widget.metadata, widget.batteryStates = nil, nil, nil, nil
        widget.limitStates = nil
        widget.packCheckState = nil
        widget.smartArgs, widget.smartFuel, widget.pendingBatteryMessage = nil, nil, nil
    end
    local configured = batteryConfigured(widget)
    local smart = configured and widget.batteryMethod == 4 and not widget.preview
    local readings = {
        rssi1 = sample(widget.rssi1Source, "signal"), rssi2 = sample(widget.rssi2Source, "signal"),
        rx1 = sample(widget.rx1Source, "voltage"), rx2 = sample(widget.rx2Source, "voltage"),
        tx = sample(widget.txSource or widget.builtinTx, "voltage"),
        timer = sample(widget.timerSource, "timer"),
    }
    -- Smart Fuel samples these three sources together with units and age.
    if not smart then
        readings.voltage = sample(widget.voltageSource, "voltage")
        readings.current = sample(widget.currentSource, "current")
        readings.used = sample(widget.consumptionSource, "capacity")
        readings.percent = sample(widget.percentSource, "percent")
    end
    if not validPoll(widget) then return end
    for key, value in pairs(readings) do data[key] = value end
    data.themeBackground, data.themeForeground = colors.background, colors.foreground
    data.themeSecondary, data.themeAccent = colors.secondary, colors.accent
    data.rssi1Name, data.rssi1Unit = DeckCore.metadata(widget, "RF1", widget.rssi1Source, clock, "RF1", "", true)
    if not validPoll(widget) then return end
    data.rssi2Name, data.rssi2Unit = DeckCore.metadata(widget, "RF2", widget.rssi2Source, clock, "RF2", "", true)
    if not validPoll(widget) then return end
    local liveVoltage = data.voltage
    if widget.preview then
        data.voltage, data.current, data.used = 22.8, 18.2, 650
        data.rssi1, data.rssi2, data.rx1, data.tx = 86, 83, 7.4, 8.0
        data.timer, data.percent = 253, nil
    end
    if data.used ~= nil and data.used < 0 then data.used = nil end
    if data.voltage ~= nil and data.voltage <= 0 then data.voltage = nil end
    -- A live reading of 0 V is a dead or unplugged supply. A lost sensor is nil.
    if data.rx1 ~= nil and data.rx1 < 0 then data.rx1 = nil end
    if data.rx2 ~= nil and data.rx2 < 0 then data.rx2 = nil end
    if widget.rxAlarm and not widget.preview then
        local limit = widget.rxLimitDeciV / 10
        data.rx1Low = belowLimit(widget, "rx1", data.rx1, limit, 0.1, 2, clock) or nil
        data.rx2Low = belowLimit(widget, "rx2", data.rx2, limit, 0.1, 2, clock) or nil
    end
    local trustedUsed = data.used
    if not smart then widget.smartArgs, widget.smartFuel = nil, nil end
    if not configured then
        widget.packCheckState, widget.pendingBatteryMessage = nil, nil
        data.packCheckPending, data.packWait, trustedUsed = true, "SET UP BATTERY", nil
    elseif smart then
        widget.packCheckState, trustedUsed = nil, nil
        updateSmart(widget, data, key, clock)
        if not validPoll(widget) or not data.smart then return end
    elseif not widget.preview then
        local previousPack = widget.batteryStates and widget.batteryStates.Pack
        if previousPack and previousPack.lossSince and data.voltage ~= nil
            and clock - previousPack.lossSince >= widget.endDelay then previousPack.newPack = true end
        local newPack = previousPack and previousPack.newPack and data.voltage ~= nil
        trustedUsed, data.counterReset = DeckCore.batteryUsed(widget, "Pack", widget.consumptionSource,
            widget.voltageSource, data.voltage, data.used, widget.capacityMah, clock, key)
        if not validPoll(widget) then return end
        trustedUsed = checkBatteryCounter(widget, data, trustedUsed, clock, key, newPack)
        local check=widget.packCheckState
        if check and data.packCheckPending then
            local why=check.blocker
            data.packWait=check.rejectedSpan and check.idleSince and clock-check.idleSince<1 and "VOLTAGE CHANGED" or check.idleSince and ("CHECKING PACK "..math.max(0,math.ceil(PACK_CHECK_SECONDS-clock+check.idleSince)).." s")
                or why=="load" and "WAIT: HIGH CURRENT" or why=="voltage" and "NO PACK VOLTAGE"
                or why=="consumption" and "NO mAh SENSOR" or why=="units" and "CHECK UNITS"
                or why=="current" and "CHECK CURRENT" or "CHECK PACK"
        end
        if not validPoll(widget) then return end
    elseif widget.packCheckState then
        local state, pack = widget.packCheckState, widget.batteryStates and widget.batteryStates.Pack
        clearPackCheckWindow(state)
        if state.lastClock and (clock < state.lastClock or clock - state.lastClock >= widget.endDelay) then
            state.qualified, state.recheck = nil, true
        end
        state.lastClock = clock
        -- Demo values never qualify a pack; an observed live disconnect still
        -- marks a possible battery change, including reconnection during demo.
        if liveVoltage == nil or liveVoltage <= 0 then
            state.lossSince = state.lossSince or clock
        end
        if state.lossSince and clock - state.lossSince >= widget.endDelay then
            state.qualified = nil
            if pack then pack.newPack = true end
        end
        if liveVoltage ~= nil and liveVoltage > 0 then state.lossSince = nil end
    end
    if trustedUsed ~= nil then data.remaining = math.max(0, widget.capacityMah - trustedUsed) end
    data.voltagePercent = voltagePercent(widget, data.voltage)
    if not configured then
        data.percent = nil
    elseif widget.preview or widget.batteryMethod == 1 then
        data.percent = data.remaining and clamp(data.remaining / widget.capacityMah * 100, 0, 100) or nil
    elseif widget.batteryMethod == 2 then
        if data.percent ~= nil and (data.percent < 0 or data.percent > 100) then data.percent = nil end
    elseif widget.batteryMethod == 3 then
        data.percent, data.estimated = data.voltagePercent, true
    end
    if data.percent ~= nil then data.percent = round(data.percent) end
    -- A voltage estimate also falls while the motor pulls hard, so it must stay low.
    if data.percent ~= nil and widget.batteryMethod == 3 and not widget.preview then
        data.low = belowLimit(widget, "Battery", data.percent, widget.batteryReserve, 2, 5, clock)
    else data.low = data.percent ~= nil and data.percent <= widget.batteryReserve end
    data.rpm = sample(widget.rpmSource, "rpm")
    if not validPoll(widget) then return end
    if data.rpm ~= nil and data.rpm < 0 then data.rpm = nil end
    data.watts = data.voltage and data.current and data.current >= 0 and data.voltage * data.current or nil
    data.cellVoltage = configured and data.voltage and data.voltage / widget.cellCount or nil
    data.rpmPotential = data.voltage and widget.motorKV > 0 and data.voltage * widget.motorKV or nil
    data.rpmEstimate = data.rpmPotential and data.rpmPotential * widget.loadFactor / 100 or nil
    data.rpmDisplay = widget.rpmMode == 2 and data.rpmEstimate or data.rpm
    local ceiling = configured and widget.motorKV * widget.cellCount * TYPES[widget.chemistry].full or 0
    data.rpmCeiling = widget.rpmScale == 2 and ceiling > 0 and math.ceil(ceiling / 1000) * 1000 or widget.rpmMaximum
    if not widget.preview and data.rpmDisplay ~= nil then widget.peakRPM = math.max(widget.peakRPM or 0, data.rpmDisplay) end
    if not widget.preview and data.watts ~= nil then widget.peakWatts = math.max(widget.peakWatts or 0, data.watts) end
    data.peakRPM, data.peakWatts = widget.peakRPM, widget.peakWatts
    local currentFlight = widget.flightSession and widget.flightSession.current
    local graphSource1, graphSource2
    if currentFlight and currentFlight.graphSourcesPinned then
        graphSource1, graphSource2 = currentFlight.source1, currentFlight.source2
    else
        graphSource1 = selectedSource(widget.graph1Source) or selectedSource(widget.rssi1Source)
        graphSource2 = selectedSource(widget.graph2Source) or selectedSource(widget.rssi2Source)
    end
    data.graph1 = sample(graphSource1, "signal")
    data.graph2 = sample(graphSource2, "signal")
    if not validPoll(widget) then return end
    if widget.preview then
        data.rpm, data.rpmDisplay, data.watts = 8300, 8300, 414.96
        data.peakRPM, data.peakWatts = 8300, 414.96
    end
    updateFlight(widget, data, clock, key)
    if not validPoll(widget) then return end
    updateAutoLog(widget, data, clock, key)
    updateFlightDiagnostics(widget, data, key)
    if not validPoll(widget) then return end
    local graphDirty = visible and prepareFlightGraphs(widget, clock)
    if widget.bottomSource then
        data.bottomValue = sample(widget.bottomSource)
        if not validPoll(widget) then return end
        data.bottomName, data.bottomUnit, data.bottomDecimals =
            DeckCore.metadata(widget, "Bottom", widget.bottomSource, clock, "TELEMETRY", "")
        if not validPoll(widget) then return end
    else
        data.bottomValue, data.bottomName, data.bottomUnit = nil, "SELECT A DECK SOURCE", ""
        data.bottomDecimals = 0
    end
    if widget.bottomLabel ~= "" then data.bottomName = widget.bottomLabel end
    if widget.bottomDecimals >= 0 then data.bottomDecimals = widget.bottomDecimals end
    local dirty = widget.refresh or graphDirty
    if visible and not dirty then
        for key,value in pairs(data) do if widget.data[key]~=value then dirty=true;break end end
        if not dirty then for key in pairs(widget.data) do if data[key]==nil then dirty=true;break end end end
    end
    widget.scratch, widget.data, widget.refresh = widget.data, data, false
    if smart then SmartFuel.beep(widget, clock, widget.smartFuel)
    else SmartFuel.beep(widget, clock) end
    if not validPoll(widget) then return end
    alarm(widget, data, clock)
    if dirty and visible then DisplayControl.request(widget) end
    -- A battery result waits for this widget's own page, never over another widget.
    local pending = visible and widget.pendingBatteryMessage
    if pending then
        widget.pendingBatteryMessage = nil
        local currentKey = modelKey()
        if validPoll(widget) and not widget.preview and currentKey == pending.key
            and widget.configGeneration == pending.generation
            and widget.packCheckState == pending.check and widget.smartFuel == pending.smart then
            FormLifecycle.openDialog({title = "Battery not accepted", message = pending.message,
                buttons = {{label = "Close", action = function() return true end}}})
        end
    end
end

-- The reserve is shared by the battery colors and the audio alert: red at the
-- reserve, orange up to 5 and yellow up to 10 above it. Voltage gauges use 30.
local function batteryColor(percent, reserve)
    if percent == nil then return COLORS.muted end
    reserve = reserve or 30
    if percent <= reserve then return COLORS.red end
    if percent <= reserve + 5 then return COLORS.orange end
    if percent <= reserve + 10 then return COLORS.yellow end
    return COLORS.green
end

-- Only the main charge indicator carries a Smart Fuel start band. Voltage
-- gauges retain their own thresholds and the live reserve remains visible.
local function chargeColor(widget, data, good)
    local p, band, reserve = data.percent, data.smartBand, widget.batteryReserve
    if not p then return COLORS.muted end
    if band == "red" or p <= reserve then return COLORS.red end
    if band == "yellow" and not data.smartAccepted then return COLORS.yellow end
    if band or p > reserve + 10 then return good end
    return batteryColor(p, reserve)
end

local function voltageMetricColor(widget, kind, fallback)
    if kind ~= 4 and kind ~= 5 then return fallback end
    local cell = widget.data.cellVoltage
    if cell == nil or not batteryConfigured(widget) then return COLORS.muted end
    local chemistry = TYPES[widget.chemistry]
    -- Ignore only arithmetic noise from Pack / Cells at an exact boundary.
    local cellMv, fullMv, emptyMv = cell * 1000, chemistry.full * 1000, chemistry.empty * 1000
    -- Ignore arithmetic noise near a boundary; 0.01 mV is far below display resolution.
    local toleranceMv = 0.01
    if cellMv > fullMv + toleranceMv then return COLORS.red end
    if kind == 5 then return batteryColor(widget.data.voltagePercent and round(widget.data.voltagePercent)) end
    return batteryColor((cellMv - emptyMv - toleranceMv) * 100 / (fullMv - emptyMv))
end

-- Keep cold geometry rounding in this renderer; shared telemetry helpers are unchanged.
local renderFloor=math.floor
local function drawRoundedShape(shape,color)
    lcd.color(color)
    lcd.drawFilledRectangle(shape[1],shape[2],shape[3],shape[4])
    lcd.drawFilledRectangle(shape[5],shape[6],shape[7],shape[8])
    lcd.drawFilledRectangle(shape[9],shape[10],shape[11],shape[12])
    lcd.drawFilledCircle(shape[13],shape[14],shape.radius)
    lcd.drawFilledCircle(shape[15],shape[16],shape.radius)
    lcd.drawFilledCircle(shape[17],shape[18],shape.radius)
    lcd.drawFilledCircle(shape[19],shape[20],shape.radius)
end
DisplayFrame.roundedShape=drawRoundedShape

local function rect(x, y, w, h, color)
    if w <= 0 or h <= 0 then return end
    RenderLCD.color(color)
    RenderLCD.drawFilledRectangle(renderFloor((x)+0.5), renderFloor((y)+0.5), renderFloor((w)+0.5), renderFloor((h)+0.5))
end

local function rounded(x, y, w, h, radius, color)
    radius = math.max(0, renderFloor(math.min(radius, w / 2, h / 2)))
    if radius < 1 then rect(x, y, w, h, color); return end
    local x0,x1,x2,x3=renderFloor((x)+0.5),renderFloor((x+radius)+0.5),renderFloor((x+w-radius)+0.5),renderFloor((x+w-radius-1)+0.5)
    local y0,y1,y2=renderFloor((y)+0.5),renderFloor((y+radius)+0.5),renderFloor((y+h-radius-1)+0.5)
    local iw,ih,hh=math.max(0,renderFloor((w-2*radius)+0.5)),math.max(0,renderFloor((h-2*radius)+0.5)),renderFloor((h)+0.5)
    local frame=DisplayFrame.active
    if frame then
        local commands,index=frame.commands,#frame.commands+1
        if index<=1536 then
            -- Integer geometry is captured once and never modified after publication.
            local shape={x1,y0,iw,hh,x0,y1,radius,ih,x2,y1,radius,ih,x1,y1,x3,y1,x1,y2,x3,y2,radius=radius}
            commands[index]={"roundedShape",shape,n=1,color=color}
        else frame.overflow=true end
        frame.color=color
    end
    lcd.color(color)
    lcd.drawFilledRectangle(x1,y0,iw,hh)
    lcd.drawFilledRectangle(x0,y1,radius,ih)
    lcd.drawFilledRectangle(x2,y1,radius,ih)
    lcd.drawFilledCircle(x1,y1,radius)
    lcd.drawFilledCircle(x3,y1,radius)
    lcd.drawFilledCircle(x1,y2,radius)
    lcd.drawFilledCircle(x3,y2,radius)
end


-- Fixed RF-bar geometry retains the original rounded primitive coverage.
local function preparedSignalShape(x,y,w,h,radius)
    radius=math.max(0,math.floor(math.min(radius,w/2,h/2)))
    if radius<1 then return{rectangle={round(x),round(y),round(w),round(h)}}end
    local x0,x1,x2,x3=round(x),round(x+radius),round(x+w-radius),round(x+w-radius-1)
    local y0,y1,y2=round(y),round(y+radius),round(y+h-radius-1)
    return{x1,y0,math.max(0,round(w-2*radius)),round(h),x0,y1,radius,math.max(0,round(h-2*radius)),
        x2,y1,radius,math.max(0,round(h-2*radius)),x1,y1,x3,y1,x1,y2,x3,y2,radius=radius}
end
local function drawPreparedSignalBar(shape,color)
    if shape.rectangle then
        local r=shape.rectangle;RenderLCD.color(color);RenderLCD.drawFilledRectangle(r[1],r[2],r[3],r[4]);return
    end
    local frame=DisplayFrame.active
    if frame then
        local commands,index=frame.commands,#frame.commands+1
        if index<=1536 then commands[index]={"signalBar",shape,n=1,color=color}
        else frame.overflow=true end
        frame.color=color
    end
    lcd.color(color)
    lcd.drawFilledRectangle(shape[1],shape[2],shape[3],shape[4])
    lcd.drawFilledRectangle(shape[5],shape[6],shape[7],shape[8])
    lcd.drawFilledRectangle(shape[9],shape[10],shape[11],shape[12])
    lcd.drawFilledCircle(shape[13],shape[14],shape.radius)
    lcd.drawFilledCircle(shape[15],shape[16],shape.radius)
    lcd.drawFilledCircle(shape[17],shape[18],shape.radius)
    lcd.drawFilledCircle(shape[19],shape[20],shape.radius)
end
DisplayFrame.signalBar=drawPreparedSignalBar

local function text(x, y, value, width, height, color, align, customFont, small)
    local font, fitted, tw, th = DeckCore.fitText(value, width, height, customFont, small)
    RenderLCD.font(font); RenderLCD.color(color)
    RenderLCD.drawText(round(x), round(math.max(0, math.min(y, SURFACE_HEIGHT - th))), fitted, align or LEFT)
    return tw, th
end

-- Unsupported widget areas draw a small notice, never an instrument frame.
-- A real full-screen match is independent of focus and preserves its old path.
function DisplayControl.fullScreenNotice(widget, width, height, appName)
    local state = widget.displayControl
    local known = state and finite(state.lcdWidth) and finite(state.lcdHeight)
        and state.lcdWidth > 0 and state.lcdHeight > 0
    if known and width == state.lcdWidth and height == state.lcdHeight then return false end
    DisplayControl.clear(widget)
    if not known then
        -- Invalid partial cache pairs must not prevent the existing lookup retry.
        if state then state.lcdWidth, state.lcdHeight = nil, nil end
        local clock = os.clock()
        if finite(clock) then widget.focusRepaintAt = clock + 1 end
    end
    local previousLCD, previousFrame = RenderLCD, DisplayFrame.active
    RenderLCD, DisplayFrame.active = lcd, nil
    local ok, problem = pcall(function()
        local colors = palette(widget)
        lcd.color(colors.background)
        lcd.drawFilledRectangle(0, 0, width, height)
        local padding = math.min(16, width * 0.04, height * 0.06)
        local availableWidth = math.max(0.01, width - 2 * padding)
        local availableHeight = math.max(0, height - 2 * padding)
        local _, _, _, minimum = DeckCore.fitText("0", availableWidth, 1, nil, true)
        if not finite(minimum) or minimum <= 0 then return end
        local gap = 4
        local count = math.min(3, math.floor((availableHeight + gap) / (minimum + gap)))
        if count < 1 then return end
        local title = known and "Full screen required" or "Screen size unavailable"
        local hint = known and "Use a full-screen widget area" or "Retrying automatically"
        local rows = count == 1 and {title} or count == 2 and {appName, title} or {appName, title, hint}
        local rowHeight = (availableHeight - (count - 1) * gap) / count
        for index = 1, count do
            local font, fitted, tw, th = DeckCore.fitText(rows[index], availableWidth, rowHeight, nil, index == 3)
            if fitted ~= "" and th <= rowHeight then
                local x = math.max(0, (width - tw) / 2)
                local y = padding + (index - 1) * (rowHeight + gap) + (rowHeight - th) / 2
                y = math.max(0, math.min(y, height - th))
                lcd.font(font)
                lcd.color(index == 3 and colors.secondary or colors.foreground)
                lcd.drawText(math.floor(x + 0.5), math.floor(y + 0.5), fitted, LEFT)
            end
        end
    end)
    RenderLCD, DisplayFrame.active = previousLCD, previousFrame
    if previousFrame then
        if previousFrame.font ~= nil then lcd.font(previousFrame.font) end
        if previousFrame.color ~= nil then lcd.color(previousFrame.color) end
    end
    if not ok then error(problem, 0) end
    return true
end

local function valueText(value, decimals, missing)
    if value == nil then return missing or "--" end
    return string.format("%." .. tostring(decimals or 0) .. "f", value)
end
local function rxWarning(data)
    return data.rx1Low and "LOW RX VOLTAGE"
        or data.rx2Low and "LOW RX2 VOLTAGE " .. valueText(data.rx2, 1) .. " V" or nil
end

local function timerText(value)
    if value == nil then return "--:--" end
    local seconds = math.floor(math.abs(value))
    local minutes = math.floor(seconds / 60)
    local result
    if minutes <= 99 then
        result = string.format("%02d:%02d", minutes, seconds % 60)
    else
        result = string.format("%dh%02d", math.floor(minutes / 60), minutes % 60)
    end
    return value < 0 and "-" .. result or result
end

local function drawSignal(widget, colors, x, y, value, unit, label, channel, sx, sy)
    text(x, y, label, 148 * sx, 14 * sy, colors.secondary, LEFT, nil, true)
    local low, high, warning, critical = rfLimits(widget, unit, channel)
    local ratio = value and clamp((value - low) / math.max(1, high - low), 0, 1) or 0
    local active = value and math.ceil(ratio * 5) or 0
    local tone = value == nil and colors.secondary or value <= critical and COLORS.red
        or value <= warning and COLORS.yellow or colors.accent
    local geometry=widget.signalGeometry
    if not geometry then geometry={};widget.signalGeometry=geometry end
    local bars=geometry[channel]
    if not bars or bars.x~=x or bars.y~=y or bars.sx~=sx or bars.sy~=sy then
        bars={x=x,y=y,sx=sx,sy=sy}
        for bar=1,5 do
            local height=(5+bar*3)*sy
            bars[bar]=preparedSignalShape(x+(104+(bar-1)*7)*sx,y+35*sy-height,4*sx,height,1*sx)
        end
        geometry[channel]=bars
    end
    for bar=1,5 do drawPreparedSignalBar(bars[bar],bar<=active and tone or colors.track)end
    text(x, y + 14 * sy, valueText(value, 0) .. (unit or ""), 99 * sx, 23 * sy, tone)
end

local function metricValues(widget, kind)
    local data = widget.data
    if kind == 1 then return data.bottomValue, data.bottomName or "CUSTOM TELEMETRY",
        data.bottomUnit or "", widget.bottomMinimum, widget.bottomMaximum, data.bottomDecimals or 0 end
    if kind == 2 then return data.rpmDisplay,
        widget.rpmMode == 2 and "RPM ESTIMATE" or "MOTOR RPM", "rpm",
        0, data.rpmCeiling or widget.rpmMaximum, 0, data.peakRPM end
    if kind == 3 then return data.watts, "PACK POWER", "W", 0, widget.wattMaximum, 0, data.peakWatts end
    if kind == 4 then
        local chemistry = TYPES[widget.chemistry]
        if not batteryConfigured(widget) then return nil, "CELL VOLTAGE (AVG)", "V", 0, 1, 2 end
        return data.cellVoltage, "CELL VOLTAGE (AVG)", "V", chemistry.cellMinimum, chemistry.full, 2
    end
    return data.voltagePercent, "VOLTAGE ESTIMATE", "%", 0, 100, 0
end
local DECK_METRICS = {{1}, {2}, {3}, {4}, {5}, {2, 3}, {2, 3, 4}, {}}
local function resolvedDeckKinds(widget, preserveAll)
    if not validWidget(widget) then return {} end
    local mode = widget.deckMode
    if mode == 8 then return {} end
    if mode == 1 then return {1} end
    local kinds = {}
    for index, kind in ipairs(DECK_METRICS[mode] or DECK_METRICS[6]) do kinds[index] = kind end
    local custom = selectedSource(widget.bottomSource)
    if not validWidget(widget) then return {} end
    if custom then
        if #kinds == 3 and not preserveAll then table.remove(kinds) end
        table.insert(kinds, clamp(widget.customPosition or 3, 1, #kinds + 1), 1)
    end
    return kinds
end

local function drawMeter(widget, colors, sx, sy, kind)
    local reading, label, unit, minimumValue, maximumValue, decimals = metricValues(widget, kind)
    local valueColor = voltageMetricColor(widget, kind, colors.foreground)
    local x, y, w = 24 * sx, 347 * sy, 290 * sx
    text(x, y, string.upper(label or "TELEMETRY"), w, 18 * sy,
        colors.secondary, LEFT, nil, true)
    local value = valueText(reading, decimals or 0)
    local unit = unit or ""
    if widget.bottomDisplay == 1 then
        local tw, th = text(x, y + 28 * sy, value, w - 60 * sx, 56 * sy,
            valueColor, LEFT, widget.valueFont)
        text(x + tw + 8 * sx, y + 28 * sy + math.max(0, th - 22 * sy),
            unit, math.max(30 * sx, w - tw - 8 * sx), 24 * sy, colors.secondary, LEFT, nil, true)
        return
    end
    text(x + w, y + 20 * sy, value .. (unit ~= "" and " " .. unit or ""),
        w, 39 * sy, valueColor, RIGHT, widget.valueFont)
    local ratio = reading and clamp((reading - minimumValue)
        / math.max(0.01, maximumValue - minimumValue), 0, 1) or 0
    local count, gap = 28, 3 * sx
    local width = (w - (count - 1) * gap) / count
    for index = 1, count do
        local position = (index - 1) / (count - 1)
        local segmentX = x + (index - 1) * (width + gap)
        local segmentY = 440 * sy - 30 * sy * position ^ 0.8
        local color = colors.track
        if reading ~= nil and index <= math.ceil(ratio * count) then
            local zone = index / count * 100
            if kind == 4 or kind == 5 then color = valueColor
            elseif zone >= widget.redZone then color = COLORS.red
            elseif zone >= widget.redZone - 10 then color = COLORS.orange
            elseif zone >= widget.redZone - 20 then color = COLORS.yellow
            else color = colors.accent end
        end
        RenderLCD.color(color)
        local slant, height = 2 * sx, 16 * sy
        RenderLCD.drawFilledTriangle(round(segmentX + slant), round(segmentY),
            round(segmentX + width), round(segmentY),
            round(segmentX), round(segmentY + height))
        RenderLCD.drawFilledTriangle(round(segmentX + width), round(segmentY),
            round(segmentX + width - slant), round(segmentY + height),
            round(segmentX), round(segmentY + height))
    end
    for index = 0, 4 do
        local amount = minimumValue + (maximumValue - minimumValue) * index / 4
        local label = math.abs(amount) >= 1000 and string.format("%.1fk", amount / 1000)
            or string.format(kind == 4 and "%.2f" or (maximumValue - minimumValue < 10 and "%.1f" or "%.0f"), amount)
        local align = index == 0 and LEFT or (index == 4 and RIGHT or CENTERED)
        text(x + w * index / 4, 462 * sy, label, 65 * sx, 14 * sy,
            colors.secondary, align, nil, true)
    end
end


local function drawBottom(widget, colors, sx, sy)
    local kinds = resolvedDeckKinds(widget)
    local count = #kinds
    if count == 0 then return end
    if count == 1 then
        drawMeter(widget, colors, sx, sy, kinds[1])
        local _, _, _, _, _, _, peak = metricValues(widget, kinds[1])
        if peak then text(24 * sx, (widget.bottomDisplay == 2 and 398 or 444) * sy,
            "MAX " .. valueText(peak, 0), 140 * sx, 13 * sy, colors.accent, LEFT, nil, true) end
        return
    end
    local height = 126 / count
    for index, kind in ipairs(kinds) do
        local value, label, unit, minimumValue, maximumValue, decimals, peak = metricValues(widget, kind)
        local valueColor = voltageMetricColor(widget, kind, colors.foreground)
        if kind==3 and widget.displayStyle==2 and peak then
            label,value,peak="POWER MAX / "..valueText(maximumValue,0).." W",peak,nil
        end
        local x, y, width = 24 * sx, (347 + (index - 1) * height) * sy, 290 * sx
        text(x, y, label, 182 * sx, 14 * sy, colors.secondary, LEFT, nil, true)
        if peak then text(x + width, y, "MAX " .. valueText(peak, 0), 104 * sx,
            14 * sy, colors.accent, RIGHT, nil, true) end
        text(x + width, y + 15 * sy, valueText(value, decimals) .. " " .. unit,
            width, (count == 3 and 22 or 28) * sy, valueColor, RIGHT, widget.valueFont)
        if widget.bottomDisplay == 2 then
            local ratio = value and clamp((value - minimumValue) / math.max(0.01, maximumValue - minimumValue), 0, 1) or 0
            local gap, segments = 2 * sx, 24
            local segmentWidth = (width - gap * (segments - 1)) / segments
            for segment = 1, segments do
                local tone = colors.track
                if value ~= nil and segment <= math.ceil(ratio * segments) then
                    if kind == 4 or kind == 5 then tone = valueColor
                    else tone = segment / segments * 100 >= widget.redZone and COLORS.red or colors.accent end
                end
                rect(x + (segment - 1) * (segmentWidth + gap), y + (height - 7) * sy,
                    segmentWidth, 4 * sy, tone)
            end
            if peak then
                local marker = clamp((peak - minimumValue) / math.max(0.01, maximumValue - minimumValue), 0, 1)
                rect(x + marker * (width - 2 * sx), y + (height - 8) * sy, 2 * sx, 6 * sy, colors.foreground)
            end
        end
    end
end

local function drawFlightGraph(widget, colors, flight, channel, x, y, width, height, sx, sy)
    local unit = channel == 1 and flight.unit1 or flight.unit2
    unit = unit ~= "" and unit or "dB"
    unit = unit or "dB"
    local minimumValue, maximumValue, warning, critical, profile = rfLimits(widget, unit, channel)
    local low = channel == 1 and flight.minRF1 or flight.minRF2
    local name = (channel == 1 and flight.name1 or flight.name2) or "RF" .. channel
    text(x, y - 24 * sy, name .. "  MIN " .. valueText(low, 0) .. unit,
        width, 19 * sy, colors.secondary, LEFT, nil, true)
    rect(x, y, width, height, colors.track)
    if unit ~= "dB" and unit ~= "%" then
        text(x + width / 2, y + height / 2, "Select RSSI (dB) or VFR (%)",
            width - 16 * sx, 18 * sy, colors.secondary, CENTERED, nil, true)
        return
    end
    local range = math.max(1, maximumValue - minimumValue)
    RenderLCD.color(COLORS.yellow)
    local warningY = round(y + height - clamp((warning - minimumValue) / range, 0, 1) * height)
    RenderLCD.drawLine(round(x), warningY, round(x + width), warningY)
    RenderLCD.color(COLORS.red)
    local criticalY = round(y + height - clamp((critical - minimumValue) / range, 0, 1) * height)
    RenderLCD.drawLine(round(x), criticalY, round(x + width), criticalY)
    local ready = widget.rfGraphs
    if ready and (ready.flight ~= flight or ready.width ~= widget.graphWidth
        or ready.height ~= widget.graphHeight) then ready = nil end
    if ready then
        local segments = ready.channels[channel].segments
        local tones = {colors.accent, COLORS.yellow, COLORS.red}
        local previousTone
        -- At most 48 primitives per channel: no history scan or per-point geometry.
        for index = 1, #segments, 6 do
            local tone = tones[segments[index + 4]]
            if tone ~= previousTone then RenderLCD.color(tone); previousTone = tone end
            if segments[index + 5] == 1 then
                RenderLCD.drawLine(segments[index], segments[index + 1],
                    segments[index + 2], segments[index + 3])
            else
                RenderLCD.drawFilledRectangle(segments[index], segments[index + 1],
                    segments[index + 2], segments[index + 3])
            end
        end
    else
        text(x + width / 2, y + height / 2, "Preparing RF trace...",
            width - 16 * sx, 18 * sy, colors.secondary, CENTERED, nil, true)
    end
    local total = ready and ready.total
        or math.max(1, math.floor(flight.elapsed or (os.clock() - flight.started)))
    text(x, y + height + 6 * sy, "0s", 40 * sx, 14 * sy, colors.secondary, LEFT, nil, true)
    text(x + width, y + height + 6 * sy, timerText(total), 80 * sx, 14 * sy,
        colors.secondary, RIGHT, nil, true)
    local limits = unit == "%" and "VFR early " .. warning .. "% / low " .. critical .. "%"
        or profile .. " low " .. warning .. " / crit " .. critical .. " dB"
    text(x, y + height + 23 * sy, limits, width, 14 * sy, colors.secondary, LEFT, nil, true)
end

function Navigation.draw(widget, colors, sx, sy)
    local state = widget.navigation
    local selected = state and state.selected and state.view == "log"
        and state.model == (widget.runtimeModel or widget.peakModelKey)
    rect(640 * sx, 450 * sy, 136 * sx, 28 * sy, selected and colors.accent or colors.border)
    rect(641 * sx, 451 * sy, 134 * sx, 26 * sy, colors.track)
    text(708 * sx, 456 * sy, "Diagnostics", 124 * sx, 16 * sy,
        selected and colors.accent or colors.secondary, CENTERED, nil, true)
end

local function paintFlight(widget, colors, sx, sy)
    local session = widget.flightSession
    local flight = session and ((session.current and session.current.counted and session.current)
        or session.last or session.current)
    text(24 * sx, 16 * sy, widget.data.logShowingLast and "LAST FLIGHT LOG" or "FLIGHT LOG",
        320 * sx, 28 * sy, colors.foreground)
    text(24 * sx, 49 * sy, widget.data.modelName or "VoltDeck", 550 * sx, 23 * sy,
        colors.secondary, LEFT, nil, true)
    text(776 * sx, 14 * sy, "FLIGHTS " .. tostring(session and session.count or 0),
        280 * sx, 35 * sy, colors.accent, RIGHT)
    text(776 * sx, 54 * sy, widget.data.logState or "Enable log in settings", 270 * sx,
        17 * sy, colors.secondary, RIGHT, nil, true)
    if not flight then
        text(400 * sx, 190 * sy, "No qualifying flight yet", 710 * sx, 33 * sy,
            colors.foreground, CENTERED)
        text(400 * sx, 239 * sy, "Arm + valid telemetry + time/throttle gates", 710 * sx,
            20 * sy, colors.secondary, CENTERED, nil, true)
        text(400 * sx, 282 * sy, "Bench filtering is not proof of airborne flight.", 710 * sx,
            20 * sy, colors.secondary, CENTERED, nil, true)
    else
        local labels = {"RPM MAX (MEASURED)", "CURRENT MAX", "PACK LOW / HIGH"}
        local values = {valueText(flight.maxRPM, 0), valueText(flight.maxCurrent, 1) .. " A",
            valueText(flight.minVoltage, 1) .. " / " .. valueText(flight.maxVoltage, 1) .. " V"}
        for index = 1, 3 do
            local x = (24 + (index - 1) * 254) * sx
            text(x, 95 * sy, labels[index], 235 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
            text(x, 119 * sy, values[index], 235 * sx, 32 * sy, colors.foreground)
        end
        text(24 * sx, 161 * sy, (widget.data.logShowingLast and "LAST FLIGHT " or "FLIGHT ")
        .. timerText(flight.duration)
            .. "   POWER MAX " .. valueText(flight.maxWatts, 0) .. " W"
            .. (flight.minAt and "   PACK LOW @ "..timerText(flight.minAt).." / "..valueText(flight.minAmps,1).." A" or ""),
            752 * sx, 19 * sy, colors.foreground, LEFT, nil, true)
        drawFlightGraph(widget, colors, flight, 1, 24 * sx, 220 * sy, 350 * sx, 165 * sy, sx, sy)
        drawFlightGraph(widget, colors, flight, 2, 425 * sx, 220 * sy, 350 * sx, 165 * sy, sx, sy)
        text(24 * sx, 430 * sy, "KV POTENTIAL MAX " .. valueText(flight.maxPotential, 0)
            .. " rpm (not measured)", 752 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
        text(24 * sx, 449 * sy, "RF: 48 minimum bins/channel; gaps = missing data. Visual limits only.",
            600 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
    end
    text(24 * sx, 463 * sy, "RTN: Dashboard", 580 * sx, 14 * sy,
        colors.accent, LEFT, nil, true)
    Navigation.draw(widget, colors, sx, sy)
end

local function paintDiagnostics(widget, colors, sx, sy)
    local data = widget.data
    text(24 * sx, 16 * sy, "FLIGHT DIAGNOSTICS", 550 * sx, 28 * sy, colors.foreground)
    text(24 * sx, 51 * sy, data.modelName or "VoltDeck", 520 * sx, 20 * sy, colors.secondary, LEFT, nil, true)
    text(776 * sx, 19 * sy, VERSION, 200 * sx, 19 * sy, colors.secondary, RIGHT, nil, true)
    local tone = data.logCounted and COLORS.green or COLORS.yellow
    if data.logPaused then tone = COLORS.yellow end
    if data.throttlePercent == nil or data.voltage == nil or not widget.logEnabled or widget.preview
        or ((not data.armed or not data.airborne) and not data.logPaused) then tone = COLORS.red end
    rect(24 * sx, 83 * sy, 752 * sx, 47 * sy, colors.track)
    text(40 * sx, 94 * sy, data.logReason or "Waiting for sources", 720 * sx, 25 * sy, tone, LEFT, nil, true)
    local labels = {"THROTTLE API RAW", "THROTTLE 0-100%", "CALIBRATION RAW"}
    local values = {valueText(data.throttleRaw, 1), valueText(data.throttlePercent, 1) .. "%",
        tostring(widget.throttleMinimum) .. " / " .. tostring(widget.throttleMaximum)}
    local notes = {data.throttleName or "Not selected",
        "High gate >= " .. tostring(widget.throttleThreshold) .. "%", "Low / high endpoints"}
    for index = 1, 3 do
        local x = (24 + (index - 1) * 254) * sx
        text(x, 150 * sy, labels[index], 235 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
        text(x, 177 * sy, values[index], 235 * sx, 36 * sy, colors.foreground)
        text(x, 220 * sy, notes[index], 235 * sx, 16 * sy, colors.secondary, LEFT, nil, true)
    end
    rect(24 * sx, 249 * sy, 752 * sx, math.max(1, sy), colors.track)
    local gates = {
        {"ARM", data.armed, data.armName or "Not selected",
            type(data.armRaw) == "boolean" and tostring(data.armRaw) or valueText(data.armRaw, 0)},
        {"AIRBORNE GATE", data.airborne, data.gateName or "Not selected",
            data.gateOptional and "Optional" or (type(data.gateRaw) == "boolean" and tostring(data.gateRaw)
                or valueText(data.gateRaw, 0))},
        {"PACK VOLTAGE", data.voltage ~= nil, "Positive voltage required", valueText(data.voltage, 1) .. " V"},
    }
    for index, gate in ipairs(gates) do
        local x = (24 + (index - 1) * 254) * sx
        text(x, 267 * sy, gate[1], 235 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
        text(x, 294 * sy, (gate[2] and "PASS  " or "BLOCK  ") .. gate[4], 235 * sx, 27 * sy,
            gate[2] and COLORS.green or COLORS.red, LEFT, nil, true)
        text(x, 329 * sy, gate[3], 235 * sx, 15 * sy, colors.secondary, LEFT, nil, true)
    end
    text(24 * sx, 369 * sy, "QUALIFYING TIME", 350 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
    text(425 * sx, 369 * sy, "HIGH THROTTLE TIME", 350 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
    text(24 * sx, 393 * sy, valueText(data.logDuration, 1) .. " / " .. widget.flightMinimum .. " s",
        350 * sx, 28 * sy, colors.foreground)
    text(425 * sx, 393 * sy, valueText(data.logHighTime, 1) .. " / " .. widget.highThrottleSeconds .. " s",
        350 * sx, 28 * sy, colors.foreground)
    text(24 * sx, 436 * sy, data.logStoreError or ("COUNTER " .. tostring(data.logCount or 0)
        .. "   " .. (widget.preview and "Preview: no logging" or "Live diagnostic, not an airborne detector")),
        752 * sx, 16 * sy, data.logStoreError and COLORS.red or colors.secondary, LEFT, nil, true)
    text(24 * sx, 463 * sy, "RTN: Dashboard",
        752 * sx, 14 * sy, colors.accent, LEFT, nil, true)
end

local function keepFocus(widget, width, height)
    DisplayControl.paint(widget, width, height)
end

-- Digital is an opt-in presentation of the already-qualified data snapshot.
-- Lower deck keeps its original renderer and full configuration contract.
local DigitalPower = {}
function DigitalPower.reading(widget, colors, sx, sy, x, y, width, large, label, value, decimals, unit)
    text(x * sx, y * sy, label, width * sx, 18 * sy, colors.secondary, LEFT, nil, true)
    local unitWidth = unit == "mAh" and 64 or 42
    local tw, th = text(x * sx, (y + 25) * sy, valueText(value, decimals),
        (width - unitWidth) * sx, (large and 62 or 48) * sy,
        colors.foreground, LEFT, widget.valueFont)
    text(x * sx + tw + 6 * sx, (y + 25) * sy + math.max(0, th - 24 * sy),
        unit, unitWidth * sx - 6 * sx, 26 * sy, colors.secondary, LEFT, nil, true)
end

function DigitalPower.draw(widget, colors, sx, sy)
    local data, hidden = widget.data, widget.imageMode == 3
    -- Only an explicit Hidden choice releases this area. A missing bitmap keeps
    -- the photo geometry stable, including during loss of model telemetry.
    if not hidden then
        if widget.modelImage then
            local iw, ih = widget.imageWidth or 290, widget.imageHeight or 191
            local fit = math.min(290 * sx / iw, 191 * sy / ih)
            RenderLCD.drawBitmap(round(24 * sx + (290 * sx - iw * fit) / 2),
                round(131 * sy + (191 * sy - ih * fit) / 2), widget.modelImage,
                round(iw * fit), round(ih * fit))
        else
            text(169 * sx, 203 * sy, "MODEL IMAGE", 264 * sx, 22 * sy,
                colors.secondary, CENTERED, nil, true)
            text(169 * sx, 237 * sy, widget.imageError or "Choose model image in Ethos", 264 * sx, 19 * sy,
                colors.secondary, CENTERED, nil, true)
            rect(135 * sx, 178 * sy, 68 * sx, 2 * sy, colors.accent)
        end
    end
    local x, width, gap = hidden and 24 or 349, hidden and 752 or 427, 20
    local column = (width - gap) / 2
    DigitalPower.reading(widget, colors, sx, sy, x, 127, column, hidden,
        "PACK POWER (INPUT)", data.watts, 0, "W")
    DigitalPower.reading(widget, colors, sx, sy, x + column + gap, 127, column, hidden,
        "CURRENT", data.current, 1, "A")
    rect(x * sx, 223 * sy, width * sx, math.max(1, sy), colors.track)
    DigitalPower.reading(widget, colors, sx, sy, x, 235, column, hidden,
        "PACK VOLTAGE", data.voltage, 1, "V")
    local mah = data.used
    if widget.mahDisplay == 2 then mah = data.remaining end
    DigitalPower.reading(widget, colors, sx, sy, x + column + gap, 235, column, hidden,
        widget.mahDisplay == 2 and (data.smart and "LEFT / SMART EST" or "REMAINING CAPACITY") or "CONSUMED", mah, 0, "mAh")
    if widget.preview then
        text(24 * sx, 324 * sy, "PREVIEW", 285 * sx, 17 * sy, colors.accent, LEFT, nil, true)
    elseif data.voltage == nil and data.used == nil then
        text(24 * sx, 324 * sy, "Select telemetry sensors", 285 * sx, 17 * sy,
            colors.secondary, LEFT, nil, true)
    end

    -- Compact reserve shares the original right-hand status area; the complete
    -- left-hand Lower deck, including its original meter geometry, stays intact.
    local color, rxLow = chargeColor(widget, data, COLORS.green), rxWarning(data)
    text(349 * sx, 347 * sy, data.smart and "SMART EST" or data.estimated and "VOLTAGE ESTIMATE" or "BATTERY REMAINING",
        280 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
    text(776 * sx, 340 * sy, valueText(data.percent, 0) .. "%", 145 * sx, 31 * sy,
        color, RIGHT, widget.valueFont)
    local count, gap = 20, 3 * sx
    local width = (427 * sx - (count - 1) * gap) / count
    for index = 1, count do
        local fill = data.percent and clamp(data.percent / 5 - (index - 1), 0, 1) or 0
        local x = 349 * sx + (index - 1) * (width + gap)
        rect(x, 376 * sy, width, 15 * sy, colors.track)
        if data.percent ~= nil and fill > 0 then rect(x, 376 * sy, width * fill, 15 * sy, color) end
    end
    if rxLow then
        text(349 * sx, 409 * sy, rxLow, 427 * sx, 18 * sy, COLORS.red, LEFT, nil, true)
    elseif data.counterReset and widget.batteryMethod == 1 and not widget.preview then
        text(349 * sx, 409 * sy, "COUNTER RESET: CHECK PACK", 427 * sx, 18 * sy, COLORS.red, LEFT, nil, true)
    elseif data.packCheck and not widget.preview then
        text(349 * sx, 409 * sy, data.packCheck == "cells" and "CHECK CELLS/TYPE" or "CHECK PACK/COUNTER",
            427 * sx, 18 * sy, COLORS.red, LEFT, nil, true)
    elseif data.packCheckPending and not widget.preview then
        text(349 * sx, 409 * sy, data.packWait or "CHECKING PACK", 427 * sx, 18 * sy, colors.secondary, LEFT, nil, true)
    elseif data.smartAlert and not widget.preview then
        text(349 * sx, 409 * sy, data.smartStatus, 427 * sx, 18 * sy, color, LEFT, nil, true)
    elseif data.low and not widget.preview then
        rounded(349 * sx, 414 * sy, 5 * sx, 5 * sy, 2 * math.min(sx, sy), COLORS.orange)
        text(361 * sx, 409 * sy, "LOW BATTERY", 415 * sx, 18 * sy, COLORS.orange, LEFT, nil, true)
    elseif widget.rx2Source then
        text(349 * sx, 409 * sy, "RX2  " .. valueText(data.rx2, 1) .. " V",
            427 * sx, 19 * sy, colors.secondary, LEFT, nil, true)
    end
    if widget.logEnabled then
        text(349 * sx, 447 * sy, "FLIGHTS " .. tostring(data.logCount or 0) .. " | " .. (data.logState or "Ready"),
            427 * sx, 18 * sy, colors.accent, LEFT, nil, true)
    end
    drawBottom(widget, colors, sx, sy)
end

-- A/Flyt applies only to Deck with an explicitly hidden image. Photo Deck and
-- Digital retain their original geometry and three-slot Lower deck behavior.
-- SPDX-License-Identifier: MIT
-- Full-screen Deck coordinates. All drawing is routed through the held-frame API.
do
    local V={bg=lcd.RGB(8,15,22),ink=lcd.RGB(242,247,255),sub=lcd.RGB(176,194,210),
        line=lcd.RGB(48,65,81),rail=lcd.RGB(32,50,63),good=lcd.RGB(66,228,161),
        blue=lcd.RGB(98,203,255),amber=lcd.RGB(255,189,75)}
    DeckCore.view=V
    V.__index=V
    function V.customForeground(bg)
        -- ETHOS 26.2 returns RGB565 without opacity. Opaque black supplies just
        -- the opacity bits, keeping the native text colour for filled shapes.
        if lcd.getContrastingColor then
            local ok, color = pcall(lcd.getContrastingColor, bg)
            if ok and finite(color) then return color | COLORS.black end
        end
        -- ETHOS 1.6.8 has no contrast API. Compare RGB565 luma at mid-grey.
        local r, g, b = (bg >> 11) & 31, (bg >> 5) & 63, bg & 31
        return 299*r/31 + 587*g/63 + 114*b/31 >= 500 and COLORS.black or COLORS.white
    end
    function V:box(x,y,width,height,tone)
        if width>0 and height>0 then rect(x*self.sx,y*self.sy,math.max(1,width*self.sx),math.max(1,height*self.sy),tone) end
    end
    function V:label(x,y,width,label,tone,align,h)
        text(x*self.sx,y*self.sy,label,width*self.sx,(h or 21)*self.sy,tone or self.muted,align or LEFT,nil,true)
    end
    function V:num(x,y,width,height,value,unit,tone)
        local sx,sy=self.sx,self.sy
        local uw=0
        local uh=math.min(38,math.max(19,height*.54))
        if unit and unit~="" then
            local _,_,size=DeckCore.fitText(unit,width*.43*sx,uh*sy,nil,uh<22)
            uw=size+4*sx
        end
        local tw,th=text(x*sx,y*sy,value,width*sx-uw,height*sy,tone or self.fg,LEFT,self.w.valueFont)
        if uw>0 then text((x+4)*sx+tw,y*sy+math.max(0,th-uh*sy-2*sy),unit,uw,uh*sy,
            tone or self.muted,LEFT,nil,uh<22) end
    end
    function V:bar(x,y,width,height,ratio,mark,color)
        self:box(x,y,width,height,self.track)
        if ratio then self:box(x,y,width*clamp(ratio,0,1),height,color or self.tint) end
        if mark then self:box(x+clamp(width*mark-1.5,0,width-3),y-4,3,height+8,self.fg) end
    end
    function V:gauge(i,total,label,value,unit,ratio,mark,note,tone,fill,numeric)
        local double=total>4
        local n=double and math.ceil(total/2) or total
        local col=(i-1)%n
        local x,width=24+col*786/n,786/n-34
        if col>0 and i<=n then self:box(x-17,361,1,103,self.rule) end
        if double then
            local y=i<=n and 347 or 411
            self:label(x,y,width*.55,label)
            self:label(x+width,y,width*.44,note:gsub("WARN ","W "):gsub("CRIT ","C "):gsub("0 %- ",""):gsub(" rpm",""),tone,RIGHT)
            self:num(x,y+18,width,33,value,unit,tone)
            if not numeric then self:bar(x,y+52,width,5,ratio,mark,fill) end
        else
            self:label(x,358,width,label)
            self:num(x,384,width,45,value,unit,tone)
            if not numeric then self:bar(x,431,width,8,ratio,mark,fill) end
            self:label(x,446,width,note,tone)
        end
    end
    function V.begin(w,p,sx,sy,app,desc,gas)
        local d=w.data
        local dark=w.backgroundMode==2 or w.backgroundMode==1 and p.background==COLORS.black
        local c=setmetatable({w=w,sx=sx,sy=sy,hidden=w.imageMode==3,
            fg=dark and V.ink or p.foreground,muted=dark and V.sub or p.secondary,
            rule=dark and V.line or p.border,track=dark and V.rail or p.track,
            tint=dark and (w.backgroundMode==2 and w.accentColor~=COLORS.accent and w.accentColor or (gas and V.amber or V.blue)) or p.accent},V)
        c:box(0,0,800,480,dark and V.bg or p.background)
        c:box(24,18,5,51,c.tint)
        c:label(40,14,286,w.preview and app.." / SYNTHETIC PREVIEW" or c.hidden and app.." / "..string.upper(desc) or app,w.preview and COLORS.yellow or c.tint)
        text(40*sx,39*sy,d.modelName or app,286*sx,33*sy,c.fg,LEFT,w.valueFont)
        local count=gas and w.rfCount or 2
        for i=1,count do
            local y=count==3 and 2+(i-1)*26 or count==1 and 31 or 15+(i-1)*28
            local key="rssi"..i
            local v,unit=d[key],d[key.."Unit"] or "dB"
            local _,_,warn,crit=rfLimits(w,unit,i)
            c:label(340,y+3,82,d[key.."Name"] or "RF"..i)
            text(479*sx,y*sy,valueText(v,0)..unit,59*sx,26*sy,
                v and (v<=crit and COLORS.red or v<=warn and COLORS.yellow) or c.fg,RIGHT)
        end
        c:label(503,18,36,gas and "IGN" or "RX")
        text(624*sx,15*sy,gas and (d.ignition==nil and "--" or d.ignition and "ON" or "OFF") or valueText(d.rx1,1).." V",
            85*sx,26*sy,gas and d.ignition~=nil and (d.ignition and c.good or COLORS.red)
                or d.rx1Low and COLORS.red or c.fg,RIGHT)
        c:label(503,46,36,"TX")
        text(624*sx,43*sy,valueText(d.tx,1).." V",85*sx,26*sy,c.fg,RIGHT)
        c:box(641,18,1,51,c.rule)
        text(776*sx,17*sy,timerText(d.timer),127*sx,44*sy,c.fg,RIGHT,w.valueFont)
        c:label(776,52,127,"FLIGHT TIME",nil,RIGHT)
        c:box(24,87,752,1,c.rule)
        c:box(24,344,752,1,c.rule)
        if not c.hidden then
            c:box(287,106,1,220,c.rule)
            if w.modelImage then
                local iw,ih=w.imageWidth or 290,w.imageHeight or 191
                local fit=math.min(244*sx/iw,181*sy/ih)
                RenderLCD.drawBitmap(round(146*sx-iw*fit/2),round(201*sy-ih*fit/2),w.modelImage,round(iw*fit),round(ih*fit))
            else
                c:label(146,176,244,"MODEL IMAGE",c.tint,CENTERED)
                c:label(146,207,244,w.imageError or "Choose model image in ETHOS",nil,CENTERED)
            end
            c:label(146,306,244,desc,nil,CENTERED)
        end
        return c
    end
end
function DeckCore.view.volt(w,p,sx,sy)
    local d=w.data
    local desc=batteryDescription(w," / ")
    local c=DeckCore.view.begin(w,p,sx,sy,"VOLTDECK",desc,false)
    local hidden=c.hidden
    local x=hidden and 24 or 312
    local left=w.mahDisplay==2
    local mah=d.used
    if left then mah=d.remaining end
    c:label(x,hidden and 127 or 103,172,"PACK")
    c:num(x,hidden and 149 or 125,174,46,valueText(d.voltage,1),"V")
    c:label(x,hidden and 239 or 183,172,"CURRENT")
    c:num(x,hidden and 261 or 205,174,46,valueText(d.current,1),"A")
    c:label(hidden and 204 or x,hidden and 127 or 263,190,left and (d.smart and "LEFT / SMART EST" or "CAPACITY LEFT") or "CONSUMED")
    c:num(hidden and 204 or x,hidden and 149 or 285,194,46,valueText(mah,0),"mAh")
    if hidden then
        c:label(204,239,176,"RESERVE")
        c:num(204,261,176,46,tostring(w.batteryReserve),"%")
    end
    local tone,rxLow=chargeColor(w,d,c.good),rxWarning(d)
    local bx,bw=hidden and 656 or 698,hidden and 104 or 78
    local bg=w.backgroundMode==2 and c.bg or p.background
    c:box(bx+bw/2-16,115,32,7,c.muted)
    rounded(bx*sx,125*sy,bw*sx,190*sy,9*math.min(sx,sy),c.muted)
    rounded((bx+2)*sx,127*sy,(bw-4)*sx,186*sy,7*math.min(sx,sy),bg)
    for i=1,10 do c:box(bx+7,312-i*18,bw-14,14,d.percent and i<=math.max(1,round(d.percent/10)) and d.percent>0 and tone or c.track) end
    local right=hidden and 551 or 630
    c:label(right,hidden and 146 or 154,148,"CHARGE",nil,RIGHT)
    text((right-34)*sx,191*sy,valueText(d.percent,0),(hidden and 141 or 105)*sx,58*sy,tone,RIGHT,w.valueFont)
    text(right*sx,202*sy,"%",34*sx,44*sy,tone,RIGHT)
    c:label(right,hidden and 266 or 254,160,d.smart and "SMART EST" or d.estimated and "VOLT ESTIMATE" or w.batteryMethod==2 and "% SENSOR" or "mAh SENSOR",nil,RIGHT)
    local status=rxLow or d.counterReset and w.batteryMethod==1 and "COUNTER RESET: CHECK PACK"
        or d.packCheck and (d.packCheck=="cells" and "CHECK CELLS/TYPE" or "CHECK PACK/COUNTER")
        or d.packWait or d.smartAlert and d.smartStatus or d.low and "LOW BATTERY" or d.percent==nil and "NO DATA"
    if w.preview then status="PREVIEW / ALERTS OFF" end
    if status then c:label(bx-10,hidden and 293 or 280,hidden and 250 or 192,status,
        w.preview and c.tint or rxLow and COLORS.red or d.smartAlert and tone or COLORS.orange,RIGHT) end
    if w.rx2Source or w.logEnabled then
        local info=w.rx2Source and "RX2 "..valueText(d.rx2,1).." V " or ""
        if w.logEnabled then info=info.."FLIGHTS "..tostring(d.logCount or 0).." / "..(d.logState or "Ready") end
        c:label(bx-10,316,hidden and 600 or 179,info,d.rx2Low and COLORS.red or c.tint,RIGHT)
    end
    local kinds=resolvedDeckKinds(w,hidden)
    for i,kind in ipairs(kinds) do
        local v,name,u,lo,hi,dec,peak=metricValues(w,kind)
        local fill=voltageMetricColor(w,kind,c.tint)
        local scale=math.max(hi-lo,.01)
        local note=peak and ("MAX "..valueText(peak,0)..(kind==3 and " W" or "")) or kind==4 and "PACK / "..(w.cellCount>0 and w.cellCount or "--")
            or valueText(lo,0).." - "..valueText(hi,0).." "..u
        c:gauge(i,#kinds,kind==4 and "CELL AVG" or name,valueText(v,dec),u,v and (v-lo)/scale,
            peak and (peak-lo)/scale,note,(kind==4 or kind==5) and fill or nil,fill,w.bottomDisplay==1)
    end
end

local function render(widget, w, h)
    SURFACE_HEIGHT = h
    widget.graphWidth, widget.graphHeight = w, h
    local sx, sy = w / 800, h / 480
    local colors, data = palette(widget), widget.data
    rect(0, 0, w, h, colors.background)
    if widget.diagnosticsVisible then paintDiagnostics(widget, colors, sx, sy); return end
    if widget.logVisible then paintFlight(widget, colors, sx, sy); return end
    if widget.displayStyle~=2 then DeckCore.view.volt(widget,colors,sx,sy);return end
    text(24 * sx, 9 * sy, "MODEL", 286 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
    text(24 * sx, 30 * sy, data.modelName or "VoltDeck", 292 * sx, 39 * sy,
        colors.foreground, LEFT, widget.valueFont)
    local pack = batteryDescription(widget, "  /  ")
    text(24 * sx, 78 * sy, pack, 294 * sx, 17 * sy, colors.secondary, LEFT, nil, true)
    drawSignal(widget, colors, 343 * sx, 12 * sy, data.rssi1, data.rssi1Unit,
        data.rssi1Name or "RF1", 1, sx, sy)
    drawSignal(widget, colors, 343 * sx, 56 * sy, data.rssi2, data.rssi2Unit,
        data.rssi2Name or "RF2", 2, sx, sy)
    text(503 * sx, 18 * sy, "RX", 29 * sx, 18 * sy, colors.secondary, LEFT, nil, true)
    text(535 * sx, 17 * sy, valueText(data.rx1, 1) .. "V", 73 * sx, 26 * sy,
        data.rx1Low and COLORS.red or colors.foreground)
    text(503 * sx, 61 * sy, "TX", 29 * sx, 18 * sy, colors.secondary, LEFT, nil, true)
    text(535 * sx, 60 * sy, valueText(data.tx, 1) .. "V", 73 * sx, 26 * sy, colors.foreground)
    text(776 * sx, 23 * sy, timerText(data.timer), 151 * sx, 46 * sy,
        colors.foreground, RIGHT, widget.valueFont)
    text(776 * sx, 78 * sy, "FLIGHT TIME", 151 * sx, 16 * sy, colors.secondary, RIGHT, nil, true)
    rect(24 * sx, 108 * sy, 752 * sx, math.max(1, sy), colors.track)

    DigitalPower.draw(widget, colors, sx, sy)
end

local function paint(widget)
    if not validWidget(widget) then return end
    ensureConfig(widget)
    local width, height = lcd.getWindowSize()
    if not finite(width) or not finite(height) or width <= 0 or height <= 0 then
        DisplayControl.clear(widget); return
    end
    DisplayControl.check(widget, os.clock())
    if not validWidget(widget) then return end
    keepFocus(widget, width, height)
    if not validWidget(widget) then return end
    if DisplayControl.fullScreenNotice(widget, width, height, "VoltDeck") then return end
    local state, key = widget.displayControl, DisplayFrame.key(widget, width, height)
    if state.frame and state.frame.signature ~= key then DisplayControl.clear(widget) end
    local held, epoch = state.holdUntil ~= nil, state.epoch or 0
    local frame = held and state.frame or nil
    -- Even a nested live paint must isolate itself from an outer capture.
    local previousLCD, previousFrame = RenderLCD, DisplayFrame.active
    RenderLCD, DisplayFrame.active = lcd, nil
    local ok, problem
    if frame then
        ok, problem = pcall(DisplayFrame.replay, frame)
    else
        if held then
            frame = {commands = {}, count = 0, textBytes = 0, signature = key, epoch = epoch}
            RenderLCD, DisplayFrame.active = DisplayFrame.proxy, frame
        end
        ok, problem = pcall(render, widget, width, height)
        if ok and held then DisplayFrame.finish(frame) end
    end
    RenderLCD, DisplayFrame.active = previousLCD, previousFrame
    if not ok then DisplayControl.clear(widget); error(problem, 0) end
    if held and frame and validWidget(widget) and widget.displayControl == state
        and state.holdUntil and (state.epoch or 0) == epoch then
        if frame.overflow or DisplayFrame.key(widget, width, height) ~= key then
            DisplayControl.clear(widget)
        else state.frame = frame end
    end
end


local function numberField(widget, label, key, minimum, maximum, suffix, step, onChanged, active)
    local generation = widget.configGeneration
    local formModel=FormLifecycle.buildModel(widget,modelKey)
    FormLifecycle.attach(widget,function() widget=nil;onChanged=nil;end)
    if not validWidget(widget) then return end
    local definition = SETTING_MAP[key]
    if definition and definition[3] then minimum, maximum = definition[3], definition[4] end
    local line = form.addLine(label, widget.configPanel)
    if not FormLifecycle.current(widget,generation,formModel,modelKey,validWidget) then return end
    local field = form.addNumberField(line, nil, minimum, maximum,
        function() return widget and widget[key] or 0 end,
        function(value) if not FormLifecycle.current(widget,generation,formModel,modelKey,validWidget)
                or (active and not active()) then return end
            local previous = widget[key]
            if key == "smartWarn" or key == "smartCritical" then
                if not finite(value) then return end
                value = round(clamp(value, minimum, maximum))
                if key == "smartWarn" then widget.smartCritical = math.min(value - 1, widget.smartCritical)
                else widget.smartWarn = math.max(value + 1, widget.smartWarn) end
            end
            -- A 50 mAh step goes directly between blank and the 100 mAh minimum.
            if key == "capacityMah" and value > 0 and value < 100 then value = previous == 0 and 100 or 0 end
            widget[key] = value
            if key == "idleCurrentFloorDeciA" and previous ~= value then
                widget.packCheckState, widget.pendingBatteryMessage = nil, nil
            end
            if key == "bottomMinimum" then widget.bottomMaximum = math.max(value + 1, widget.bottomMaximum) end
            if key == "bottomMaximum" then widget.bottomMinimum = math.min(value - 1, widget.bottomMinimum) end
            if key == "signalMinimum" then widget.signalMaximum = math.max(value + 1, widget.signalMaximum) end
            if key == "signalMaximum" then widget.signalMinimum = math.min(value - 1, widget.signalMinimum) end
            if key == "throttleMinimum" then widget.throttleMaximum = math.max(value + 1, widget.throttleMaximum) end
            if key == "throttleMaximum" then widget.throttleMinimum = math.min(value - 1, widget.throttleMinimum) end
            if key == "rfWarnDB" then widget.rfCriticalDB = math.min(widget.rfCriticalDB, value) end
            if key == "rfCriticalDB" then widget.rfWarnDB = math.max(widget.rfWarnDB, value) end
            if key == "rfWarnPercent" then widget.rfCriticalPercent = math.min(widget.rfCriticalPercent, value) end
            if key == "rfCriticalPercent" then widget.rfWarnPercent = math.max(widget.rfWarnPercent, value) end
            if key == "rf2WarnDB" then widget.rf2CriticalDB = math.min(widget.rf2CriticalDB, value) end
            if key == "rf2CriticalDB" then widget.rf2WarnDB = math.max(widget.rf2WarnDB, value) end
            if key == "rf2WarnPercent" then widget.rf2CriticalPercent = math.min(widget.rf2CriticalPercent, value) end
            if key == "rf2CriticalPercent" then widget.rf2WarnPercent = math.max(widget.rf2WarnPercent, value) end
            if key == "rfWarnDB" or key == "rfCriticalDB" or key == "rfWarnPercent"
                or key == "rfCriticalPercent" then widget.rf1Profile = 3 end
            if key == "rf2WarnDB" or key == "rf2CriticalDB" or key == "rf2WarnPercent"
                or key == "rf2CriticalPercent" then widget.rf2Profile = 3 end
            changed(widget)
            if onChanged and validWidget(widget) and widget.configGeneration == generation then onChanged() end
        end)
    if not FormLifecycle.current(widget,generation,formModel,modelKey,validWidget) then return end
    if key == "capacityMah" and type(field.text) == "function" then
        field:text(function(v) return v == 0 and "--" or tostring(v) .. " mAh" end)
    elseif suffix then field:suffix(suffix) end
    if step then field:step(step) end
    if key:find("Deci[AV]$") and type(field.decimals) == "function" then field:decimals(1) end
    return field
end

local function choiceField(widget, label, key, choices, onChanged, active)
    local generation = widget.configGeneration
    local formModel=FormLifecycle.buildModel(widget,modelKey)
    FormLifecycle.attach(widget,function() widget=nil;onChanged=nil;end)
    if not validWidget(widget) then return end
    local line = form.addLine(label, widget.configPanel)
    if not FormLifecycle.current(widget,generation,formModel,modelKey,validWidget) then return end
    return form.addChoiceField(line, nil, choices,
        function() return widget and widget[key] or 1 end,
        function(value) if not FormLifecycle.current(widget,generation,formModel,modelKey,validWidget)
                or (active and not active()) then return end; widget[key] = value
            if key == "rpmMode" then widget.peakRPM = nil end
            changed(widget)
            if onChanged and validWidget(widget) and widget.configGeneration == generation then onChanged() end
        end)
end

local function colorField(widget, label, key, active)
    local generation = widget.configGeneration
    local formModel=FormLifecycle.buildModel(widget,modelKey)
    FormLifecycle.attach(widget,function() widget=nil;end)
    if not validWidget(widget) then return end
    local line = form.addLine(label, widget.configPanel)
    if not FormLifecycle.current(widget,generation,formModel,modelKey,validWidget) then return end
    return form.addColorField(line, nil,
        function() return widget and widget[key] or 0 end,
        function(value) if not FormLifecycle.current(widget,generation,formModel,modelKey,validWidget)
                or (active and not active()) then return end; widget[key] = value; changed(widget) end)
end

local function batterySetup(widget)
    return {generation = widget.configGeneration, states = widget.batteryStates,
        smart = widget.smartFuel, args = widget.smartArgs,
        warn = widget.smartWarn, critical = widget.smartCritical,
        pack = widget.batteryStates and widget.batteryStates.Pack, check = widget.packCheckState,
        lossSince = widget.batteryStates and widget.batteryStates.Pack and widget.batteryStates.Pack.lossSince,
        newPack = widget.batteryStates and widget.batteryStates.Pack and widget.batteryStates.Pack.newPack,
        source = widget.consumptionSource, voltageSource = widget.voltageSource,
        currentSource = widget.currentSource, armSource = widget.armSource,
        capacity = widget.capacityMah, cells = widget.cellCount, chemistry = widget.chemistry,
        method = widget.batteryMethod, endDelay = widget.endDelay,
        idleCurrentFloorDeciA = widget.idleCurrentFloorDeciA,
        decision = widget.packCheckState and widget.packCheckState.sample,
        window = widget.packCheckState and widget.packCheckState.window}
end
local function sameBatterySetup(widget, setup)
    return validWidget(widget) and not widget.preview and widget.configGeneration == setup.generation
        and widget.smartFuel == setup.smart and widget.smartArgs == setup.args
        and (setup.method ~= 4 or widget.smartWarn == setup.warn and widget.smartCritical == setup.critical)
        and widget.batteryStates == setup.states and widget.packCheckState == setup.check
        and (widget.batteryStates and widget.batteryStates.Pack) == setup.pack
        and (not setup.pack or (setup.pack.lossSince == setup.lossSince and setup.pack.newPack == setup.newPack))
        and widget.consumptionSource == setup.source and widget.voltageSource == setup.voltageSource
        and widget.currentSource == setup.currentSource and widget.armSource == setup.armSource
        and widget.capacityMah == setup.capacity and widget.cellCount == setup.cells
        and widget.chemistry == setup.chemistry and widget.batteryMethod == setup.method
        and widget.endDelay == setup.endDelay and widget.idleCurrentFloorDeciA == setup.idleCurrentFloorDeciA
end
local function acceptOtherCounter(widget, setup, key)
    local off = armIsOff(setup.armSource)
    local voltage = sample(setup.voltageSource, "voltage")
    local used = sample(setup.source, "capacity")
    local voltageSelected = selectedSource(setup.voltageSource)
    local unitOK, voltageUnit = pcall(function() return voltageSelected and voltageSelected:unit() end)
    local currentKey = modelKey()
    if not sameBatterySetup(widget, setup) or currentKey ~= key then
        return false, "Setup changed; reopen the menu.", true
    end
    if not setup.pack or not setup.pack.uncertain then return false, "No consumption-counter reset to accept." end
    if not off then return false, "Select a valid ARM source and disarm before confirming." end
    if used == nil or used < 0 or (voltageSelected and (voltage == nil or voltage <= 0)) then
        return false, "Wait for valid pack voltage and consumed mAh."
    end
    if unitOK and (voltageUnit == UNIT_VOLT or voltageUnit == UNIT_MILLIVOLT)
        and voltage ~= nil and round(voltage * 1000 / setup.cells) > round(TYPES[setup.chemistry].full * 1000) + 150 then
        return false, "Check Cells and Chemistry first."
    end
    -- Other methods retain their optional remaining-mAh counter reset guard;
    -- their main percentage still comes from the selected method.
    setup.pack.high, setup.pack.uncertain, setup.pack.lossSince, setup.pack.newPack = used, nil, nil, nil
    widget.nextPoll, widget.refresh = 0, true
    return true
end
local function acceptBatteryCounter(widget, setup, expectedKey)
    if not validWidget(widget) or widget.preview then return false, "Exit preview first." end
    setup = setup or batterySetup(widget)
    local key = modelKey()
    if not sameBatterySetup(widget, setup) or (expectedKey and key ~= expectedKey) then
        return false, "Setup changed; reopen the menu.", true
    end
    if not batteryConfigured(widget) then return false, "Choose Chemistry, Capacity and Cells first." end
    if setup.method == 4 then
        local a = setup.args
        if not setup.ticket or not sameSmartSetup(widget, a) or not a.armSource
            or key ~= a.model or key ~= widget.configKey then return false, nil, true end
        a.warn, a.critical = setup.warn, setup.critical
        a.ground, a.idleStatus = smartGround(widget, a)
        if modelKey() ~= key or not sameBatterySetup(widget, setup) then return false, nil, true end
        if setup.smart.ready and not a.ground then return false, "Disarm and stop the motor to accept this pack." end
        local ok, problem = SmartFuel.confirm(setup.smart, setup.ticket, os.clock(), a)
        if modelKey() ~= key or not sameBatterySetup(widget, setup) then
            if ok and validWidget(widget) and widget.smartFuel == setup.smart then
                widget.smartArgs, widget.smartFuel = nil, nil
            end
            return false, nil, true
        end
        widget.nextPoll, widget.refresh = 0, true
        return ok, problem
    end
    if setup.method ~= 1 then return acceptOtherCounter(widget, setup, key) end
    local voltage = sample(setup.voltageSource, "voltage")
    local current = sample(setup.currentSource, "current")
    local used = sample(setup.source, "capacity")
    local unitsOK, unitProblem
    if setup.check then unitsOK, unitProblem = packUnitsValid(setup.check) end
    local currentKey = modelKey()
    if not sameBatterySetup(widget, setup) or currentKey ~= key then
        return false, "Setup changed; reopen the menu.", true
    end
    local state, clock = setup.check, os.clock()
    if setup.method ~= 1 or not setup.pack or not state then
        return false, "Wait for a consumed-mAh battery check and reopen the menu."
    end
    if not unitsOK or used == nil or used < 0 or voltage == nil or voltage <= 0 or current == nil or current < 0 then
        clearPackCheckWindow(state, not unitsOK and "units" or (voltage == nil or voltage <= 0) and "voltage"
            or (used == nil or used < 0) and "consumption" or "current")
        state.unitProblem = unitProblem
        return false, packCheckMessage(widget, state)
    end
    if packCheckCurrentExceeded(widget, current) then
        clearPackCheckWindow(state, "load")
        state.current = current
        return false, packCheckMessage(widget, state)
    end
    local liveMv = round(voltage * 1000)
    local minimumMv, maximumMv = math.min(state.minimum or liveMv, liveMv), math.max(state.maximum or liveMv, liveMv)
    local decision = packDecision(widget, minimumMv / 1000, used, maximumMv / 1000)
    if decision.band == "cells" then return false, "Check Cells and Chemistry first." end
    if decision.band == "blocked" then
        return false, packDecisionMessage(decision) .. " Difference exceeds 20 pp; this check cannot be accepted."
    end
    if state.qualified then return false, "Battery already checked." end
    if not state.ready or state.window ~= setup.window or not state.lastClock
        or clock < state.lastClock or clock - state.lastClock > 1
        or maximumMv - minimumMv > PACK_CHECK_STABILITY_MV then
        local span = maximumMv - minimumMv
        clearPackCheckWindow(state)
        state.rejectedSpan = span > PACK_CHECK_STABILITY_MV and span or nil
        return false, packCheckMessage(widget, state) .. " Reopen the menu after the check."
    end
    if not samePackDecision(setup.decision, decision) then
        clearPackCheckWindow(state)
        return false, "Readings changed; wait for a new check and reopen the menu."
    end
    -- Explicit acceptance applies to this verified battery episode only.
    setup.pack.high, setup.pack.uncertain, setup.pack.lossSince, setup.pack.newPack = used, nil, nil, nil
    state.qualified, state.problem, state.requiresCounterAcceptance = true, nil, nil
    widget.nextPoll, widget.refresh = 0, true
    return true
end
local function confirmBatteryCounter(widget)
    if not validWidget(widget) then return end
    local setup = batterySetup(widget)
    local key = modelKey()
    if not sameBatterySetup(widget, setup) then return end
    local state, decision, title, message = setup.check, setup.decision
    if not batteryConfigured(widget) then
        title, message = "Set up battery", "Choose Chemistry, Capacity and Cells in Configure > Battery."
    elseif setup.method == 4 then
        if not sameSmartSetup(widget, setup.args) or key ~= setup.args.model or key ~= widget.configKey then
            title, message = "Smart Fuel", "Waiting for the first battery readings."
        elseif setup.chemistry > 2 then
            title, message = "Smart Fuel", "Smart Fuel requires LiPo or LiHV."
        elseif setup.smart.reason == "idle" then
            title = "Smart Fuel"
            message = (setup.smart.status or "WAIT FOR IDLE") .. string.format(
                ". Keep ARM and Airborne off, throttle at idle, motor stopped and current at or below %.3f A.", setup.args.idle)
        else
            message, setup.ticket = SmartFuel.review(setup.smart)
            if setup.ticket and not setup.armSource then
                message, setup.ticket = message .. " Select Arm switch and disarm to confirm.", nil
            end
            if not setup.ticket then title = "Smart Fuel" end
        end
    elseif setup.method ~= 1 and setup.pack and setup.pack.uncertain then
        message = "Check actual charge and consumed mAh before accepting this counter reset. ARM must be OFF. Acceptance affects the optional remaining-mAh reading; battery percentage still follows Remaining from."
    elseif setup.method ~= 1 then
        title, message = "Consumption counter", "No consumption-counter reset to accept. Battery percentage follows the selected Remaining from method."
    elseif state and state.qualified then
        title, message = "Battery already checked", "The current battery counter is accepted. A new battery episode will be checked again."
    elseif decision and decision.band == "cells" then
        title, message = "Check battery settings", "Pack voltage exceeds the selected Cells / Chemistry. Correct the setup first."
    elseif decision and decision.band == "blocked" then
        title, message = "Check pack/counter", packDecisionMessage(decision) .. " Difference exceeds 20 pp; this check cannot be accepted."
    elseif not state or not state.ready or not decision then
        title, message = "Checking battery", packCheckMessage(widget, state)
    elseif not decision.referenceBP then
        message = string.format("LiFe voltage cannot reliably check charge. Counter %.1f%%. Confirm only after checking actual battery charge, capacity and consumed mAh. Acceptance does not restore missing consumption.", decision.counterBP / 100)
    else
        message = packDecisionMessage(decision) .. " Acceptance does not restore missing consumption."
        if state.requiresCounterAcceptance then message = "Consumption counter decreased. " .. message end
    end
    if title then
        FormLifecycle.openDialog({title = title, message = message,
            buttons = {{label = "Close", action = function() return true end}}})
        return
    end
    FormLifecycle.openDialog({title = "Accept battery?", message = message,
        buttons = {{label = "Cancel", action = function() return true end},
            {label = "Confirm", action = function()
                if not sameBatterySetup(widget, setup) then return true end
                local ok, problem, stale = acceptBatteryCounter(widget, setup, key)
                if not ok and not stale then
                    widget.pendingBatteryMessage = {message = problem, key = key,
                        generation = setup.generation, check = setup.check, smart = setup.smart}
                    widget.nextPoll, widget.refresh = 0, true
                end
                lcd.invalidate(); return true
            end}}})
end



local function configureFields(widget)
    if not validWidget(widget) then return end
    widget.navigation = nil
    DisplayControl.clear(widget)
    widget.configGeneration = (widget.configGeneration or 0) + 1
    widget.nextPoll = 0
    local generation, bindings, formModel = widget.configGeneration, {}, modelKey()
    FormLifecycle.begin(widget,formModel,function()
        for index=1,#bindings do bindings[index]=nil end
        widget=nil
    end)
    local function currentForm()
        return FormLifecycle.current(widget,generation,formModel,modelKey,validWidget)
    end
    local function bind(field, active)
        if currentForm() and field and active then bindings[#bindings + 1] = {field = field, active = active} end
        return field
    end
    local function refreshFields()
        -- One check for the whole form. One for each field used most of the
        -- instructions that ETHOS allows in a press.
        if not currentForm() then return end
        for _, binding in ipairs(bindings) do
            local field = binding.field
            if binding.text then
                if field and type(field.value) == "function" then field:value(binding.text()) end
            elseif type(field.enable) == "function" then field:enable(binding.active()) end
        end
    end
    local function number(label, key, minimum, maximum, suffix, step, active)
        if not currentForm() then return end
        return bind(numberField(widget, label, key, minimum, maximum, suffix, step, refreshFields, active), active)
    end
    local function choice(label, key, choices, active)
        if not currentForm() then return end
        return bind(choiceField(widget, label, key, choices, refreshFields, active), active)
    end
    local function color(label, key, active)
        if not currentForm() then return end
        return bind(colorField(widget, label, key, active), active)
    end
    local function hasKind(wanted)
        -- Each caller has checked the form.
        if not widget then return false end
        for _, kind in ipairs(resolvedDeckKinds(widget)) do if kind == wanted then return true end end
        return false
    end
    local function hasRPM() return hasKind(2) end
    local function hasWatts() return hasKind(3) end
    local function custom() return hasKind(1) end
    local function customPosition() return widget.deckMode ~= 1 and widget.deckMode ~= 8 and custom() end
    local function meter() return widget.deckMode ~= 8 and widget.bottomDisplay == 2 end
    local function redZone() return meter() and (custom() or hasRPM() or hasWatts()) end
    local function logging() return widget.logEnabled end
    local function alerting() return widget.alarmEnabled end
    cancelAutoLog(widget)
    widget.configPanel = nil
    if not currentForm() then return end
    local function group(label)
        if not currentForm() then return end
        local panel = form.addExpansionPanel(label)
        if not currentForm() then return end
        widget.configPanel = panel
        panel:open(false)
    end
    local function note(message)
        if not currentForm() then return end
        return FormLifecycle.text(widget.configPanel, message)
    end
    note("VoltDeck "..VERSION)
    local function boolean(label, key, alarmReset, active)
        if not currentForm() then return end
        local line = form.addLine(label, widget.configPanel)
        if not currentForm() then return end
        local field = form.addBooleanField(line, nil, function() if currentForm() then return widget[key] end;return false end,
            function(value) if not currentForm() or (active and not active()) then return end; widget[key] = value
                if key == "autoLogEnabled" or key == "logEnabled" or key == "preview" then cancelAutoLog(widget) end
                changed(widget, alarmReset)
                if currentForm() then refreshFields() end
            end)
        return bind(field, active)
    end
    local function sourceField(label, key, alarmReset, active)
        if not currentForm() then return end
        local line = form.addLine(label, widget.configPanel)
        if not currentForm() then return end
        local field = form.addSourceField(line, nil, function() if currentForm() then return widget[key] end;return nil end,
            function(value)
                if not currentForm() or (active and not active()) then return end
                local source = selectedSource(value)
                if not currentForm() or (active and not active()) then return end
                SourcePersistence.selected(widget, key); widget.sourceEdited=true
                widget[key] = source; changed(widget, alarmReset)
                if currentForm() then refreshFields() end
            end)
        return bind(field, active)
    end
    local function stringField(label, key, dirty, alarmReset, active)
        if not currentForm() then return end
        local line = form.addLine(label, widget.configPanel)
        if not currentForm() then return end
        local field = form.addTextField(line, nil, function() if currentForm() then return widget[key] end;return "" end,
            function(value)
                if not currentForm() or (active and not active()) then return end
                widget[key] = key == "audioFolder" and normalizeAudioFolder(value) or value or ""
                if dirty then widget[dirty] = true end
                changed(widget, alarmReset)
            end)
        return bind(field, active)
    end
    local function fileField(label, folder, filter, getter, setter, active)
        if not currentForm() then return end
        local line = form.addLine(label, widget.configPanel)
        if not currentForm() then return end
        local field = form.addFileField(line, nil, folder, filter, function() if currentForm() then return getter() end;return "" end, function(value)
            if not currentForm() or (active and not active()) then return end
            setter(value)
        end)
        return bind(field, active)
    end

    if widget.configError and widget.configError~="Model changed; reopen widget" then note(widget.configError) end
    local sourceNotice = SourcePersistence.notice(widget)
    if sourceNotice then note(sourceNotice) end
    -- Tuning fields are built only on request. Each field adds native callbacks,
    -- and ETHOS 26.1.2 keeps those after Configure closes.
    local advanced = widget.showAdvanced == true
    if not currentForm() then return end
    local line = form.addLine("Advanced settings", widget.configPanel)
    if not currentForm() then return end
    form.addBooleanField(line, nil, function() if currentForm() then return widget.showAdvanced == true end;return false end,
        function(value) if currentForm() then widget.showAdvanced = value == true end end)
    note("Change applies when Configure reopens.")

    local function counter() return widget.batteryMethod == 1 or widget.batteryMethod == 4 end
    group("Sensor setup")
    if type(system.getSources)=="function" then
        SourcePersistence.offer(widget,formModel,widget.configPanel,currentForm,note,function(selections)
            for key,source in pairs(selections) do widget[key]=source end
            cancelAutoLog(widget)
            changed(widget,true)
            refreshFields()
        end)
    end
    local sensor, finish = SensorSetup.open(widget, widget.configPanel, currentForm, function(key)
        return SourcePersistence.value(widget,key,widget[key],formModel)
    end, function(changes)
        widget.sourceEdited=true
        for key,source in pairs(changes) do widget[key]=source or nil end
        -- ETHOS can reuse a sensor handle after rediscovery. Recheck the
        -- pack even when the new handle compares equal to the old one.
        if changes.voltageSource~=nil or changes.currentSource~=nil or changes.consumptionSource~=nil
            or (widget.batteryMethod==4 and changes.rpmSource~=nil) then
            widget.smartArgs, widget.smartFuel = nil, nil
            widget.packCheckState, widget.pendingBatteryMessage = nil, nil
        end
        cancelAutoLog(widget)
        changed(widget,true)
        refreshFields()
    end, {bind=bind, advanced=advanced, hint="ETHOS Telemetry: create Consumption from pack current.",
        active=function(key)
            if key=="percentSource" then return widget.batteryMethod==2 end
            return logging()
        end,
        need=function(key)
            if key=="voltageSource" or key=="percentSource" then return true
            elseif key=="currentSource" then return counter() or hasWatts() or nil
            elseif key=="consumptionSource" then return counter() or nil
            elseif key=="rx1Source" then return widget.rxAlarm or nil -- the alert needs it
            elseif key=="rpmSource" then
                if widget.rpmMode==2 and not widget.logEnabled then return false end
                return widget.rpmMode==1 and hasRPM() or nil
            elseif key=="bottomSource" then
                if widget.deckMode==8 then return false end
                return widget.deckMode==1 or nil
            end
        end})
    sensor("voltageSource", "Pack voltage", "pack")
    sensor("currentSource", "Current", "current")
    sensor("consumptionSource", "Consumed mAh", "used")
    sensor("percentSource", "Battery %", "percent", "active")
    sensor("rpmSource", "RPM", "rpm")
    sensor("rx1Source", "RX1 voltage", "rx1")
    sensor("rx2Source", "RX2 voltage", "rx2")
    sensor("rssi1Source", "RF1 (RSSI / VFR)", "rf")
    sensor("rssi2Source", "RF2 (RSSI / VFR)", "rf", "own")
    sensor("txSource", "TX voltage", "custom")
    sensor("bottomSource", "Custom value", "custom", "copy")
    sensor("timerSource", "Flight timer", "custom")
    if advanced then
        sensor("graph1Source", "Log RF1", "rf", "active own copy")
        sensor("graph2Source", "Log RF2", "rf", "active own copy")
    end
    finish()
    group("Appearance")
    choice("Display style", "displayStyle", {{"Deck", 1}, {"Digital", 2}})
    bindings[#bindings + 1] = {field = note(widget.displayStyle == 2 and "Instrument focus: Power" or ""),
        text = function() return widget.displayStyle == 2 and "Instrument focus: Power" or "" end}
    choice("Background", "backgroundMode", {{"Radio theme", 1}, {"Black", 2}, {"Custom", 3}})
    color("Background color", "backgroundColor", function() return widget.backgroundMode == 3 end)
    color("Accent color", "accentColor", function() return widget.backgroundMode ~= 1 end)
    if advanced then stringField("Font file", "fontPath", "fontDirty") end
    choice("Image source", "imageMode", {{"Selected model", 1}, {"Image file", 2}, {"Hidden", 3}})
    fileField("Image file", "/bitmaps/models", "image+ext",
        function() return widget.imageName:gsub("^/bitmaps/models/", "") end,
        function(value) widget.imageName = value or ""; widget.imageDirty = true; changed(widget) end,
        function() return widget.imageMode == 2 end)

    group("Battery")
    choice("Remaining from", "batteryMethod",
        {{"Consumed mAh", 1}, {"Percent sensor", 2}, {"Voltage estimate", 3}, {"Smart Fuel", 4}})
    if advanced then number("Idle current floor", "idleCurrentFloorDeciA", 3, 15, "A", 1,
        function() return widget.batteryMethod == 1 or widget.batteryMethod == 4 end) end
    choice("Chemistry", "chemistry", {{"--", 0}, {"LiPo", 1}, {"LiHV", 2}, {"Li-ion", 3}, {"LiFe", 4}})
    number("Capacity", "capacityMah", 0, 100000, "mAh", 50)
    local cells = {{"--", 0}}
    for n = 1, 16 do cells[#cells + 1] = {n .. "S", n} end
    choice("Cells", "cellCount", cells)
    choice("mAh display", "mahDisplay", {{"Consumed", 1}, {"Remaining", 2}})
    if advanced then
        local function smart() return widget.batteryMethod == 4 end
        number("Smart warning", "smartWarn", 2, 100, "%", 1, smart)
        number("Smart critical", "smartCritical", 1, 99, "%", 1, smart)
    end

    group("Alerts")
    boolean("Low battery alert", "alarmEnabled", true)
    boolean("Alert on estimate", "alarmEstimate", true, function()
        return alerting() and (widget.batteryMethod == 3 or widget.batteryMethod == 4)
    end)
    number("Battery reserve", "batteryReserve", 1, 90, "%", 1)
    boolean("Low RX voltage alert", "rxAlarm", true)
    number("RX voltage limit", "rxLimitDeciV", 30, 100, "V", 1, function() return widget.rxAlarm end)
    if advanced then
        number("Repeat interval", "alertInterval", 1, 600, "s", 1, function() return alerting() or widget.rxAlarm end)
        stringField("Audio folder", "audioFolder", nil, true, alerting)
        local pickerFolder = normalizeAudioFolder(widget.audioFolder)
        fileField("Battery WAV", pickerFolder, "audio+ext", function()
            local prefix = pickerFolder .. "/"
            return widget.alarmSound:sub(1, #prefix) == prefix and widget.alarmSound:sub(#prefix + 1) or widget.alarmSound
        end, function(value) widget.alarmSound = audioPath(pickerFolder, value)
            widget.checkedSound = nil
            changed(widget, true)
        end, alerting)
    end

    if advanced then
    group("RF limits")
    local rfProfiles = {{"ACCESS / TD / TW", 1}, {"ACCST", 2}, {"Custom", 3}}
    choice("RF1 profile", "rf1Profile", rfProfiles)
    choice("RF2 profile", "rf2Profile", rfProfiles)
    number("RSSI scale min", "signalMinimum", -150, 199, "dB", 1)
    number("RSSI scale max", "signalMaximum", -149, 200, "dB", 1)
    number("RF1 low RSSI", "rfWarnDB", -149, 200, "dB", 1, function() return widget.rf1Profile == 3 end)
    number("RF1 critical RSSI", "rfCriticalDB", -150, 199, "dB", 1, function() return widget.rf1Profile == 3 end)
    number("RF1 early VFR", "rfWarnPercent", 1, 100, "%", 1, function() return widget.rf1Profile == 3 end)
    number("RF1 low VFR", "rfCriticalPercent", 0, 99, "%", 1, function() return widget.rf1Profile == 3 end)
    number("RF2 low RSSI", "rf2WarnDB", -149, 200, "dB", 1, function() return widget.rf2Profile == 3 end)
    number("RF2 critical RSSI", "rf2CriticalDB", -150, 199, "dB", 1, function() return widget.rf2Profile == 3 end)
    number("RF2 early VFR", "rf2WarnPercent", 1, 100, "%", 1, function() return widget.rf2Profile == 3 end)
    number("RF2 low VFR", "rf2CriticalPercent", 0, 99, "%", 1, function() return widget.rf2Profile == 3 end)
    end

    group("Lower deck")
    choice("Show", "deckMode", {{"Only Custom", 1}, {"RPM", 2}, {"Watts", 3},
        {"Cell volts", 4}, {"Voltage estimate", 5}, {"RPM + Watts", 6}, {"RPM + W + cell", 7}, {"Hidden", 8}})
    choice("Meter style", "bottomDisplay", {{"Numeric", 1}, {"Retro LCD", 2}}, function() return widget.deckMode ~= 8 end)
    note("Choose the custom value in Sensor setup.")
    number("Custom position", "customPosition", 1, 3, nil, 1, customPosition)
    stringField("Custom label", "bottomLabel", nil, nil, custom)
    if advanced then
        number("Custom min", "bottomMinimum", -100000, 999999, nil, 1, function() return custom() and meter() end)
        number("Custom max", "bottomMaximum", -99999, 1000000, nil, 100, function() return custom() and meter() end)
        number("Decimals (-1 auto)", "bottomDecimals", -1, 3, nil, 1, custom)
        number("Red zone", "redZone", 10, 100, "%", 1, redZone)
        number("Watt max", "wattMaximum", 10, 100000, "W", 100, function() return hasWatts() and meter() end)
    end

    group("Motor / RPM")
    choice("RPM value", "rpmMode", {{"Measured RPM", 1}, {"KV x volts (est.)", 2}}, hasRPM)
    number("Motor KV", "motorKV", 0, 10000, "rpm/V", 10, function() return logging() or (hasRPM() and (widget.rpmMode == 2 or (meter() and widget.rpmScale == 2))) end)
    if advanced then
        number("Estimate factor", "loadFactor", 10, 100, "%", 1, function() return hasRPM() and widget.rpmMode == 2 end)
        choice("RPM scale", "rpmScale", {{"Manual", 1}, {"Full-pack KV", 2}}, function() return hasRPM() and meter() end)
        number("RPM max", "rpmMaximum", 1000, 200000, "rpm", 1000, function() return hasRPM() and meter() and (widget.rpmScale == 1 or widget.motorKV <= 0) end)
    end

    group("Flight log")
    boolean("Enable log", "logEnabled")
    sourceField("Arm switch", "armSource")
    sourceField("Throttle source", "throttleSource")
    sourceField("Airborne gate", "airborneSource")
    if advanced then
        number("Throttle low (raw)", "throttleMinimum", -2048, 2047, nil, 1)
        number("Throttle high (raw)", "throttleMaximum", -2047, 2048, nil, 1)
        number("Flight minimum", "flightMinimum", 60, 3600, "s", 10, logging)
        number("Throttle gate", "throttleThreshold", 10, 100, "%", 5, logging)
        number("High throttle time", "highThrottleSeconds", 1, 120, "s", 1, logging)
        -- Keep the checked settings key/order compatible with earlier builds.
        number("Pack loss delay", "endDelay", 3, 120, "s", 1)
    end
    boolean("Auto-open log", "autoLogEnabled", nil, logging)
    if advanced then
        number("Extra log delay", "autoLogDelay", 0, 120, "s", 1, function() return logging() and widget.autoLogEnabled end)
    end
    if not currentForm() then return end
    line = form.addLine("Reset flight count", widget.configPanel)
    if not currentForm() then return end
    bind(form.addButton(line, nil, {text = "Reset...", press = function()
        if not currentForm() or not logging() then return end
        local session, armSource = widget.flightSession, widget.armSource
        local armed = switchOn(armSource)
        if not currentForm() or not logging() or widget.flightSession ~= session or widget.armSource ~= armSource then return end
        if not session or session.current or armed then
            FormLifecycle.openDialog({title = "Flight counter", message = "Enable log, disarm and disconnect pack before reset.",
                buttons = {{label = "OK", action = function() return true end}}})
            return
        end
        local key = session.key
        FormLifecycle.openDialog({title = "Reset flight count?", message = widget.data.modelName or "Current model",
            buttons = {{label = "Cancel", action = function() return true end},
                {label = "Reset", action = function()
                    if not currentForm() or not logging() or widget.flightSession ~= session then return true end
                    local armSource = widget.armSource
                    local armed, currentKey = switchOn(armSource), modelKey()
                    if not currentForm() or not logging() or widget.flightSession ~= session or widget.armSource ~= armSource
                        or currentKey ~= key or armed or session.current then return true end
                    session.count, session.last = 0, nil
                    session.pending, session.attempts, session.retryAt = true, 0, 0
                    session.revision = session.revision + 1
                    widget.refresh = true
                    return true
                end}}})
    end}), logging)

    group("Preview")
    boolean("Synthetic preview", "preview")
    if currentForm() then refreshFields(); widget.configPanel = nil end
end

local function configure(widget)
    if validWidget(widget) then ensureConfig(widget) end
    return FormLifecycle.configure(widget,configureFields,validWidget)
end
local function destroy(widget)
    if not validWidget(widget) then return end
    FormLifecycle.release(widget)
    widget.navigation = nil
    widget.displayControl = nil
    widget.signalGeometry = nil
    widget.sourceFallback, widget.sourceReadModel = nil, nil
    widget.destroyed = true
    widget.autoLogSession, widget.autoLogSeen, widget.autoLogDue = nil, nil, nil
    local heldResources = widget.modelImage ~= nil or widget.valueFont ~= nil
    widget.modelImage, widget.valueFont, widget.flightSession = nil, nil, nil
    widget.checkedSound, widget.soundDuration = nil, nil
    widget.rfGraphs, widget.rfGraphWork = nil, nil
    widget.metadata, widget.batteryStates, widget.alertStates, widget.limitStates = nil, nil, nil, nil
    widget.smartArgs, widget.smartFuel = nil, nil
    widget.packCheckState = nil
    widget.pendingBatteryMessage = nil
    widget.focusRepaintAt = nil
    if FLIGHT_SESSION and FLIGHT_SESSION.owner == widget then
        FLIGHT_SESSION.owner, FLIGHT_SESSION.lastClock = nil, nil
        if FLIGHT_SESSION.current then FLIGHT_SESSION.current.running = false end
    end
    -- Release native bitmap/font memory promptly; nothing to release needs no full GC.
    if heldResources then collectResources() end
end

local function menu(widget)
    if not validWidget(widget) then return {} end
    ensureConfig(widget)
    widget.navigation = nil
    DisplayControl.hold(widget, os.clock())
    local rows = {
        {(widget.logVisible or widget.diagnosticsVisible) and "Dashboard" or "Flight log", function()
            if not validWidget(widget) then return end
            cancelAutoLog(widget)
            if widget.diagnosticsVisible then widget.logVisible = false
            else widget.logVisible = not widget.logVisible end
            widget.diagnosticsVisible, widget.refresh = false, true
            lcd.invalidate()
        end},
        {"Reset live peaks", function()
            if not validWidget(widget) then return end
            widget.peakRPM, widget.peakWatts = nil, nil; changed(widget) end},
        {"Accept battery...", function()
            confirmBatteryCounter(widget) end},
    }
    for _, row in ipairs(rows) do
        local action = row[2]
        row[2] = function(...)
            if not validWidget(widget) then return end
            DisplayControl.clear(widget)
            return action(...)
        end
    end
    return FormLifecycle.relay(rows, true)
end

-- The small loader calls this only after the last VoltDeck widget is destroyed,
-- normally at a model switch. The flight count is already on the SD card; flight
-- details and graphs exist only in RAM and are not kept for a model that is no
-- longer active. Finish an unsaved count first, then drop the RAM log. Keep this
-- file loaded only while that count still cannot be saved, so it is never lost.
local function keepLoaded()
    local session = FLIGHT_SESSION
    if session and session.pending == true then saveCounter(session) end
    if session and session.pending == true then return true end
    FLIGHT_SESSION = nil
    return false
end
-- Shared with the loader. Callbacks that ETHOS still holds reach these tables,
-- so the loader reuses this copy instead of compiling a second one.
local LOADER = {keepLoaded = keepLoaded}
FormLifecycle.loader, DeckCore.loader = LOADER, LOADER

-- ETHOS calls init() without arguments. The small loader passes its own
-- register function so this complete file can also be loaded on demand.
local function init(register)
    local spec = {
        key = "vdeck", name = "VoltDeck", create = create, paint = paint,
        wakeup = wakeup, configure = configure, read = read, write = write,
        menu = menu, destroy = destroy, event = event,
        persistent = true, title = false,
    }
    if type(register) == "function" then register(spec, LOADER) else system.registerWidget(spec) end
end

return {init = init}
