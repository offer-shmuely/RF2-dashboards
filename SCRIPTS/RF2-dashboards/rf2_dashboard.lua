---- #########################################################################
---- #                                                                       #
---- # License: Creative Commons Attribution-NoDerivatives 4.0 (CC BY-ND)    #
---- # https://creativecommons.org/licenses/by-nd/4.0/                       #
---- #                                                                       #
---- # You are free to use and modify this software for personal use.        #
---- # You may share this software in its original, unmodified form,         #
---- # as long as appropriate credit is given to the original author.        #
---- #                                                                       #
---- # Redistribution of modified versions is NOT permitted.                 #
---- #                                                                       #
---- # Copyright (c) 2023-2026 Offer Shmuely. All rights reserved.           #
---- #                                                                       #
---- #########################################################################

local app_name = "RF2-dashboards"
local app_ver = "2.2.24"

local baseDir = "/SCRIPTS/RF2-dashboards"
local inSimu = string.sub(select(2, getVersion()), -4) == "simu"
local lvgl2 = { RGB=lcd.RGB }
local timerNumber = 1

-- constants
local VCEL_LOW_THRESHOLD = 3.7
local CAPA_LOW_PERCENT = 10
local CAPA_MEDIUM_PERCENT = 30


local err_img = bitmap.open(baseDir .. "/img/no_connection_wr.png")

local m_log = loadScript(baseDir .. "/lib_log.lua", "btd")(app_name, baseDir)

local dashboard_styles = {
    [1] = "dashboard_fancy.lua",
    [2] = "dashboard_modern.lua",
    [3] = "dashboard_nitro.lua",
    [4] = "dashboard_post_1.lua",
    [5] = "dashboard_post_2.lua",
}
local default_dashboard_style = dashboard_styles[1]
local dashboard_file_name = default_dashboard_style
local curr_dashboard = nil
local curr_dashboard_file = nil

local dashboard_post_styles = {
    [1] = "dashboard_debug.lua", -- placeholder, same as flight dashboard
    [2] = "dashboard_post_1.lua",
    [3] = "dashboard_post_2.lua",
}
local dashboard_post_styles_do_not_change = dashboard_post_styles[1]
local dashboard_post_styles_default = dashboard_post_styles[2]
local dashboard_post_file_name = dashboard_post_styles_default

local function m_clock()
    return getTime() / 100
end

local rf2_curr_model_static_data = {
    msp_api_version = nil,
    craft_id = nil,
    craft_name = nil,
    cell_count = 4,
    battery_capacity = nil,
    -- rescue_on = nil,
    total_flights = nil,
    stat_total_time = nil,

}

--------------------------------------------------------------
local function log(fmt, ...)
    m_log.info(fmt, ...)
    return
end
--------------------------------------------------------------

local function read_curr_model_static_data()
    -- update rf2_curr_model_static_data

    rf2_curr_model_static_data.craft_name       = rf2fc ~= nil and rf2fc.msp.cache.mspName or "-- Heli not Found --"
    rf2_curr_model_static_data.cell_count       = rf2fc ~= nil and rf2fc.msp.cache.mspBatteryConfig.batteryCellCount or -1
    rf2_curr_model_static_data.battery_capacity = rf2fc ~= nil and rf2fc.msp.cache.mspBatteryConfig.batteryCapacity or -1
    rf2_curr_model_static_data.total_flights    = rf2fc ~= nil and rf2fc.msp.cache.mspFlightStats.stats_total_flights.value or -1

    rf2_curr_model_static_data.stats_total_time = rf2fc ~= nil and rf2fc.msp.cache.mspFlightStats.stats_total_time_s.value or -1
    rf2_curr_model_static_data.msp_api_version  = rf2fc ~= nil and rf2fc.msp.cache.mspApiVersion or nil
    rf2_curr_model_static_data.craft_id         = nil -- mcu id, command=160, not implemented yet
end


-- local function tableToString(tbl)
--     if (tbl == nil) then return "---" end
--     local result = {}
--     for key, value in pairs(tbl) do
--         table.insert(result, string.format("%s: %s", tostring(key), tostring(value)))
--     end
--     return table.concat(result, ", ")
-- end

-----------------------------------------------------------------------------------------------------------------

local function getDxByStick(stk)
    local v = tonumber(getValue(stk)) or 0
    if math.abs(v) < 5 then return 0 end
    local d = math.ceil(v / 400)
    return d
end
local function dbgLayout(wgt)
    wgt.dbg_layout_enabled = true

    local dw = getDxByStick("ail")
    wgt.dbgx = wgt.dbgx + dw
    wgt.dbgx = math.max(0, math.min(480, wgt.dbgx))

    local dh = getDxByStick("ele")
    wgt.dbgy = wgt.dbgy - dh
    wgt.dbgy = math.max(0, math.min(272, wgt.dbgy))
    -- log("%sx%s", wgt.dbgx, wgt.dbgy)
end
local function dbg_pos(wgt)
    log("dbg_pos: %sx%s", wgt.dbgx, wgt.dbgy)
    return wgt.dbgx, wgt.dbgy
end
local function dbg_x(wgt)
    log("dbg_pos: %sx%s", wgt.dbgx, wgt.dbgy)
    return wgt.dbgx
end

local function formatTime(wgt, t1)
    local dd_raw = t1.value
    local isNegative = false
    if dd_raw < 0 then
        isNegative = true
        dd_raw = math.abs(dd_raw)
    end

    local dd = math.floor(dd_raw / 86400)
    dd_raw = dd_raw - dd * 86400
    local hh = math.floor(dd_raw / 3600)
    dd_raw = dd_raw - hh * 3600
    local mm = math.floor(dd_raw / 60)
    dd_raw = dd_raw - mm * 60
    local ss = math.floor(dd_raw)

    local time_str
    if dd == 0 and hh == 0 then
        -- less than 1 hour, 59:59
        time_str = string.format("%02d:%02d", mm, ss)
    elseif dd == 0 then
        -- less than 24 hours, 23:59:59
        time_str = string.format("%02d:%02d:%02d", hh, mm, ss)
    else
        -- more than 24 hours
        if wgt.options.use_days == 0 then
            -- 25:59:59
            time_str = string.format("%02d:%02d:%02d", dd * 24 + hh, mm, ss)
        else
            -- 5d 23:59:59
            time_str = string.format("%dd %02d:%02d:%02d", dd, hh, mm, ss)
        end
    end
    if isNegative then
        time_str = '-' .. time_str
    end
    return time_str, isNegative
end

local SENSORS_CHK_FILE = "dashboard_sensors_check.lua"

local function build_ui(wgt, file_name)
    if wgt.show_diag then
        file_name = SENSORS_CHK_FILE
        if curr_dashboard_file == SENSORS_CHK_FILE then return end -- keep test results on flight-state rebuilds
    end
    curr_dashboard_file = file_name
    curr_dashboard = assert(loadScript(baseDir .. "/dashboards/" .. file_name, "btd")(m_log.info, app_name, baseDir, wgt.tools, wgt.statusbar, inSimu))
    if curr_dashboard == nil then
        log("failed to load dashboard file: %s", file_name)
        return
    end
    curr_dashboard.build_ui(wgt)
end

-------------------------------------------------------------------
local function close()
    lvgl.confirm({
        title = "Exit",
        message = "exit config?",
        confirm = (function() lvgl.exitFullScreen() end)
    })
end

-------------------------------------------------------------------

local is_dbg_craft_change = false
local dbgReplImgTime = 0
local dbgImgTp = 0
local function updateCraftName(wgt)
    if is_dbg_craft_change == true then
        if (m_clock() - dbgReplImgTime > 5) then
            log("updateCraftName - interval")
            dbgImgTp = dbgImgTp + 1
            if dbgImgTp % 2 == 0 then
                wgt.values.craft_name = "sab601"
            else
                wgt.values.craft_name = "sab580"
            end
            log("updateCraftName - CraftName: %s", wgt.values.craft_name)
            dbgReplImgTime = m_clock()
        end
    else
        wgt.values.craft_name = rf2_curr_model_static_data.craft_name
    end
end

local function calcImageKey(wgt)
    local modelCraftName = model.getInfo().bitmap
    local key = wgt.values.craft_name .. "|" .. modelCraftName
    -- log("updateImage - imageKey: %s", key)
    return key
end

local function updateImage(wgt)
    local newKey = calcImageKey(wgt)
    if wgt.values.img_last_key == newKey then
        -- log("updateImage - image key not changed")
        return
    end

    log("updateImage - craft name changed --> craft_name: %s, img_craft_image_name: %s", wgt.values.craft_name, wgt.values.img_craft_image_name)
    wgt.values.img_last_key = newKey

    local filename = "/IMAGES/" .. wgt.values.craft_name .. ".png"
    log("updateImage - checking image: %s", filename)
    if wgt.tools.isFileExist(filename) == true then
        log("updateImage - found image for model: %s", filename)
        wgt.values.img_craft_image_name = filename
        return
    end
    local filename = "/IMAGES/" .. wgt.values.craft_name .. ".jpg"
    log("updateImage - checking image: %s", filename)
    if wgt.tools.isFileExist(filename) == true then
        log("updateImage - found image for model: %s", filename)
        wgt.values.img_craft_image_name = filename
        return
    end

    local filename = "/IMAGES/" .. model.getInfo().bitmap
    log("updateImage - checking image: %s", filename)
    if wgt.tools.isFileExist(filename) == true then
        log("updateImage - found image for craft: %s", filename)
        wgt.values.img_craft_image_name = filename
        return
    end

    wgt.values.img_craft_image_name = baseDir .. "/img/rf2_logo.png"
end

local function updateTimeCount(wgt)
    local t1 = model.getTimer(timerNumber - 1)
    local time_str, isNegative = formatTime(wgt, t1)
    wgt.values.timer_str = time_str
end

local function updateHeadspeed(wgt)
    wgt.values.rpm = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.rpm)
    wgt.values.rpm_max = wgt.tlmEngine.valueMax(wgt.tlmEngine.sensorTable.rpm)
    wgt.values.rpm_percent = (wgt.values.rpm_max > 0) and math.min(100, math.floor(100 * (wgt.values.rpm / wgt.values.rpm_max))) or 0
end

local function updateProfiles(wgt)
    -- current PID profile
    local val = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.pid_profile)
    wgt.values.profile_id = val
    wgt.values.profile_id_str = string.format("%s", wgt.values.profile_id)

    -- current rate profile
    local val = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.rate_profile)
    wgt.values.rate_id = val
    wgt.values.rate_id_str = string.format("%s", wgt.values.rate_id)

    -- battery profile
    local val = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.battery_profile)
    wgt.values.battery_id = val
    wgt.values.battery_id_str = string.format("%s", wgt.values.battery_id)
end

local function updateCell(wgt)
    local vbat              = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.batt_voltage)
    local vbat_min          = wgt.tlmEngine.valueMin(wgt.tlmEngine.sensorTable.batt_voltage)

    local cell_count        = rf2_curr_model_static_data.cell_count or 1

    local vcel              = cell_count > 0 and (vbat / cell_count) or 0
    local vcel_min          = cell_count > 0 and (vbat_min / cell_count) or 0

    local batPercent        = wgt.tools.getCellPercent(vcel)
    -- log("vbat: %s, vcel: %s, BatPercent: %s", vbat, vcel, batPercent)

    wgt.values.vbat         = vbat
    wgt.values.vcel         = vcel
    wgt.values.vcel_min     = vcel_min
    wgt.values.cell_percent = batPercent
    wgt.values.volt         = (wgt.options.showTotalVoltage == 1) and vbat or vcel
    wgt.values.cellColor    = (vcel < VCEL_LOW_THRESHOLD) and RED or lvgl2.RGB(0x00963A) --GREEN
end

local function updateCurr(wgt)
    local curr_top              = wgt.options.currTop
    local val                   = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.current)
    local val_max               = wgt.tlmEngine.valueMax(wgt.tlmEngine.sensorTable.current)
    -- log("telemetery8: updateCurr:  curr: %s, curr_max: %s", curr, curr_max)

    wgt.values.curr             = val
    wgt.values.curr_max         = val_max
    wgt.values.curr_percent     = math.min(100, math.floor(100 * (val / curr_top)))
    wgt.values.curr_max_percent = math.min(100, math.floor(100 * (val_max / curr_top)))
end

local function updateCapa(wgt)
    -- capacity
    local val            = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.capa)

    wgt.values.capaTotal = (rf2_curr_model_static_data.battery_capacity or 0) * (100 - wgt.options.reserve_capa) // 100
    wgt.values.capaUsed  = val

    if wgt.values.capaTotal == nil or wgt.values.capaTotal == 0 then
        wgt.values.capaTotal = -1
        wgt.values.capaUsed = 0
    end

    wgt.values.capaRemain = wgt.values.capaTotal - wgt.values.capaUsed
    wgt.values.capaPercent = (wgt.values.capaTotal > 0) and math.floor(100 * wgt.values.capaRemain // wgt.values.capaTotal) or 0
    local p = wgt.values.capaPercent
    if (p < CAPA_LOW_PERCENT) then
        wgt.values.capaColor = RED
    elseif (p < CAPA_MEDIUM_PERCENT) then
        wgt.values.capaColor = ORANGE
    else
        wgt.values.capaColor = lvgl2.RGB(0x00963A) --GREEN
    end
end

local function updateRxBattery(wgt)
    local v = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.rx_battery)
    local cells = wgt.tools.calcCellCount(v)
    local vcel = v / cells

    local color = (vcel < VCEL_LOW_THRESHOLD) and RED or lvgl2.RGB(0x00963A) --GREEN
    if color ~= wgt.values.rx_batt_color then
        log("rx_batt color change: v=%s cells=%s vcel=%s red=%s", v, cells, vcel, color == RED)
    end

    wgt.values.rx_batt         = v
    wgt.values.rx_batt_min     = wgt.tlmEngine.valueMin(wgt.tlmEngine.sensorTable.rx_battery)
    wgt.values.rx_batt_percent = wgt.tools.getCellPercent(vcel)
    wgt.values.rx_batt_color   = color
end

local function updateTxVoltage(wgt)
    local v = getValue("tx-voltage") or 0
    local warnV = getGeneralSettings().battWarn or 0
    wgt.values.tx_volt = v
    if warnV > 0 and v < warnV then
        wgt.values.tx_volt_color = RED
    elseif warnV > 0 and v < warnV + 0.3 then
        wgt.values.tx_volt_color = ORANGE
    else
        wgt.values.tx_volt_color = wgt.options.textColor
    end
end

local function updateBecVoltage(wgt)
    wgt.values.vbec     = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.vbec)
    wgt.values.vbec_min = wgt.tlmEngine.valueMin(wgt.tlmEngine.sensorTable.vbec)

    wgt.values.vbec_cell_count = wgt.tools.calcCellCount(wgt.values.vbec)
    local vcel = wgt.values.vbec_cell_count > 0 and (wgt.values.vbec / wgt.values.vbec_cell_count) or 0
    wgt.values.vbec_percent = wgt.tools.getCellPercent(vcel)
    -- log("updateRxVoltage:  vbec: %s, vbec_min: %s, %s%% (cell:%s)", wgt.values.vbec, wgt.values.vbec_min, wgt.values.vbec_percent, wgt.values.vbec_cell_count)
end

local function updateModelStats(wgt)
    -- get GV9 (index = 0) from Flight mode 0 (FM0)
    local flight_count_from_flight_widget = model.getGlobalVariable(8, 0)
    local flight_count_from_firmware_2_4 = rf2_curr_model_static_data.total_flights
    local num_flights
    if (flight_count_from_firmware_2_4 == nil or flight_count_from_firmware_2_4 == 0)
        and flight_count_from_flight_widget ~= nil
        and flight_count_from_flight_widget >= 0
    then
        num_flights = flight_count_from_flight_widget
    else
        num_flights = flight_count_from_firmware_2_4
    end

    wgt.values.model_total_flights = num_flights
end

local function updateFlightStage(wgt)
    wgt.values.flight_stage     = wgt.task_flight_stage.getFlightStage()
    wgt.values.flight_stage_str = wgt.task_flight_stage.getFlightStageStr()
end

local function updateArm(wgt)
    wgt.values.is_arm                 = wgt.tlmEngine.armingToolsIsArmed()
    wgt.values.is_arm_requested       = wgt.tlmEngine.armingToolsIsArmRequested()
    wgt.values.arm_fail               = (wgt.values.is_arm_requested == true and wgt.values.is_arm == false)
    wgt.values.arm_disable_flags_list = {}
    wgt.values.arm_disable_flags_txt  = ""

    if wgt.values.arm_fail == true then
        local flagList = wgt.tlmEngine.armingToolsArmDisabledFlags()
        if flagList == nil then
            return
        end

        wgt.values.arm_disable_flags_list = flagList
        -- log("disableFlags len: %s", #flagList)
        if (#flagList > 0) then
            for i in pairs(flagList) do
                -- log("disableFlags: %s", i)
                -- log("disableFlags: %s", flagList[i])
                wgt.values.arm_disable_flags_txt = wgt.values.arm_disable_flags_txt .. "* " .. flagList[i] .. ".\n"
            end
        end
    end
end

local function updateThr(wgt)
    wgt.values.thr     = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.throttle_percent)
    wgt.values.thr_max = wgt.tlmEngine.valueMax(wgt.tlmEngine.sensorTable.throttle_percent)
end

local function updateTemperature(wgt)
    local tempTop               = wgt.options.tempTop
    wgt.values.EscT             = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.temp_esc)
    wgt.values.EscT_max         = wgt.tlmEngine.valueMax(wgt.tlmEngine.sensorTable.temp_esc)

    wgt.values.EscT_percent     = math.min(100, math.floor(100 * (wgt.values.EscT / tempTop)))
    wgt.values.EscT_max_percent = math.min(100, math.floor(100 * (wgt.values.EscT_max / tempTop)))
end

local function updateELRS(wgt)
    wgt.values.link_rqly         = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.link_rqly)
    wgt.values.link_rqly_min     = wgt.tlmEngine.valueMin(wgt.tlmEngine.sensorTable.link_rqly)
    wgt.values.link_tx_power     = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.link_tx_power)
    wgt.values.link_tx_power_max = wgt.tlmEngine.valueMax(wgt.tlmEngine.sensorTable.link_tx_power)
end

local function updateOnNoConnection(wgt)
    wgt.values.arm_disable_flags_txt = ""
    wgt.values.arm_fail = false
    wgt.not_connected_error = "no connection to RF2 FC"
end

---------------------------------------------------------------------------------------

local function onFlightStateChanged(wgt, oldState, newState)
    log("onFlightStateChanged: %s", newState)

    if newState == wgt.task_flight_stage.FLIGHT_STATE.PRE_FLIGHT then
        build_ui(wgt, dashboard_file_name)
        wgt.tlmEngine.is_post_flight = false
    elseif newState == wgt.task_flight_stage.FLIGHT_STATE.ON_AIR_PENDING then
        wgt.tlmEngine.resetSensorsMinMax()
        wgt.tlmEngine.is_post_flight = false
    elseif newState == wgt.task_flight_stage.FLIGHT_STATE.ON_AIR then
        build_ui(wgt, dashboard_file_name)
        wgt.tlmEngine.is_post_flight = false
    elseif newState == wgt.task_flight_stage.FLIGHT_STATE.POST_FLIGHT then
        build_ui(wgt, dashboard_post_file_name)
        wgt.tlmEngine.is_post_flight = true
    end
end

local function update(wgt, options)
    log("update")
    -- the firmware passes 0 for an option not saved in the model, use orange in that case
    if wgt.options.textColor == 0 then
        wgt.options.textColor = ORANGE
    end
    wgt.app_ver = app_ver
    wgt.dbg_layout_enabled = false
    wgt.dbgx = 100
    wgt.dbgy = 100

    wgt.values = {
        craft_name = "-----",
        timer_str = "--:--",
        rpm = -1,
        rpm_max = -1,
        rpm_percent = -1,
        profile_id = -1,
        profile_id_str = "--",
        rate_id = -1,
        rate_id_str = "--",
        battery_id = -1,
        battery_id_str = "--",

        vbat = -1,
        vcel = -1,
        vcel_min = -1,
        cell_percent = -1,
        volt = -1,
        vbec = -1,
        vbec_min = -1,
        vbec_percent = -1,
        tx_volt = -1,
        tx_volt_color = WHITE,
        rx_batt = -1,
        rx_batt_min = -1,
        rx_batt_percent = -1,
        -- vbec_min_percent = -1,
        curr = 0,
        curr_max = 0,
        curr_percent = 0,
        curr_max_percent = 0,
        capaTotal = -1,
        capaUsed = -1,
        capaPercent = -1,

        EscT = 0,
        EscT_max = 0,
        EscT_percent = 0,
        EscT_max_percent = 0,

        link_rqly = 0,
        link_rqly_min = 0,

        -- governor_str = "-------",
        is_arm = false,
        arm_fail = false,
        arm_disable_flags_list = nil,
        arm_disable_flags_txt = "",
        flight_stage = -1,
        flight_stage_str = "---",

        img_last_key = "---",
        img_craft_image_name = "---",

        thr = 0,
        thr_max = 0,

        -- model stats
        model_total_flights = nil,
        model_total_time = nil,
        model_total_time_str = "---",

    }

    wgt.isNeedTopbar = (wgt.zone.w == LCD_W and wgt.zone.h == LCD_H)
    wgt.selfTopbarHeight = wgt.isNeedTopbar and 45 or 0

    dashboard_file_name = dashboard_styles[wgt.options.guiStyle] or default_dashboard_style
    dashboard_post_file_name = dashboard_post_styles[wgt.options.guiStylePost] or dashboard_post_styles_default

    -- if user requested no post dashboard (same as flight dashboard)
    -- if wgt.options.guiStylePost == #dashboard_post_styles then
    if wgt.options.guiStylePost == 1 then
        dashboard_post_file_name = dashboard_file_name
    end


    wgt.is_fullscreen = lvgl.isFullScreen()
    wgt.show_diag = false
    wgt.ui_request = nil
    -- UI switch is deferred to refresh(), not done inside a button callback
    wgt.open_diag = function()
        wgt.show_diag = true
        wgt.ui_request = SENSORS_CHK_FILE
    end
    wgt.close_diag = function()
        wgt.show_diag = false
        wgt.ui_request = (wgt.tlmEngine.is_post_flight and dashboard_post_file_name) or dashboard_file_name
    end

    -- wgt.options = options
    -- wgt.zone = wgt_new.zone
    wgt.is_connected = false
    updateOnNoConnection(wgt)

    wgt.tools      = assert(loadScript(baseDir .. "/lib_widget_tools.lua", "btd"))(m_log, app_name)
    wgt.statusbar  = assert(loadScript(baseDir .. "/parts/statusbar.lua", "btd"))(m_log.info, app_name, wgt.tools)
    wgt.statusarea = assert(loadScript(baseDir .. "/parts/statusarea.lua", "btd"))(m_log.info, app_name, wgt.tools)
    wgt.tlmEngine = assert(loadScript(baseDir .. "/telemetry_engine.lua", "btd"))(m_log.info, app_name, inSimu)
    log("x-telemetery tlmTask: %s", wgt.tlmEngine)
    wgt.tlmEngine.init(wgt)

    wgt.periodicResetTlmAfterConnection = wgt.tools.periodicInit()

    wgt.task_capa_audio = loadScript(baseDir .. "/tasks/task_capa_audio.lua", "btd")(baseDir, log, app_name)
    wgt.task_capa_audio.init()

    wgt.task_flight_stage = loadScript(baseDir .. "/tasks/task_flight_stage.lua", "btd")(wgt, baseDir, log, app_name, onFlightStateChanged)
    wgt.task_flight_stage.init()

    log("is_fullscreen: %s", lvgl.isFullScreen())
    log("is_app_mode: %s", lvgl.isAppMode())

    log("update: gui style: %s", dashboard_file_name)
    build_ui(wgt, dashboard_file_name)
    return wgt
end

local function create(zone, options)
    local wgt = { zone = zone, options = options }
    return update(wgt, options)
end

local function background(wgt)
    local prev_is_connected = wgt.is_connected
    wgt.is_connected = wgt.tlmEngine.value(wgt.tlmEngine.sensorTable.is_connected)

    if prev_is_connected == false and wgt.is_connected == true and wgt.task_flight_stage.isOnPreFlight() then
        log("background: connection re-established")
        wgt.tlmEngine.resetSensorsMinMax()
        wgt.tools.periodicStart(wgt.periodicResetTlmAfterConnection, 4000)
    end

    -- reset tlm also 4 seconds after connection
    if wgt.is_connected == true and wgt.tools.periodicHasPassed(wgt.periodicResetTlmAfterConnection) then
        wgt.tools.periodicStop(wgt.periodicResetTlmAfterConnection)
        log("background: reset telem on 4 sec after connection...")
        wgt.tlmEngine.resetSensorsMinMax()
    end

    if wgt.task_flight_stage.isPostFlight() == false then
        wgt.tlmEngine.updatePostFlightValues()
    end

    updateTimeCount(wgt)
    updateHeadspeed(wgt)
    updateProfiles(wgt)
    updateCell(wgt)
    updateCurr(wgt)
    updateCapa(wgt)
    updateBecVoltage(wgt)
    updateRxBattery(wgt)
    updateTxVoltage(wgt)
    updateThr(wgt)
    updateTemperature(wgt)
    updateImage(wgt)
    updateELRS(wgt)
    updateFlightStage(wgt)
    updateArm(wgt)

    wgt.task_capa_audio.run(wgt, curr_dashboard)
    wgt.task_flight_stage.run(wgt)

    if wgt.is_connected == false then
        updateOnNoConnection(wgt)
        return
    end


    ----  model static data  ----------------------------------------------------------------------------
    read_curr_model_static_data()

    updateCraftName(wgt)
    -- updateGovernor(wgt)
    updateModelStats(wgt)
end

local function refresh(wgt, event, touchState)
    if (wgt == nil) then return end

    if wgt.ui_request ~= nil then
        local file = wgt.ui_request
        wgt.ui_request = nil
        build_ui(wgt, file)
    end

    background(wgt)

    if curr_dashboard and curr_dashboard.refresh ~= nil then
        curr_dashboard.refresh(wgt, event, touchState)
    end
    --    dbgLayout(wgt)
end

return { create=create, update=update, refresh=refresh, background=background }
