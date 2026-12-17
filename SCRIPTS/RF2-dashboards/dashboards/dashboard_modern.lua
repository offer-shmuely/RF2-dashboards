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

local arg = {...}
local log = arg[1]
local app_name = arg[2]
local baseDir = arg[3]
local tools = arg[4]
local statusbar = arg[5]
local inSimu = arg[6]

-- better font size names
local FS={FONT_38=XXLSIZE,FONT_24=XLSIZE, FONT_16=DBLSIZE,FONT_12=MIDSIZE,FONT_8=0,FONT_6=SMLSIZE}
local lvSCALE = lvgl.LCD_SCALE or 1
local is800 = (LCD_W==800)

local lvgl2 = { RGB=lcd.RGB }

local lib_blackbox_horz = assert(loadScript(baseDir .. "/parts/blackbox_horz.lua", "btd"))()

local M = {
    name = "modern",
    is_need_capa_audio = true,
}

local function lvglHPercent(p)
    return math.floor(p * LCD_W/100)
end
local function lvglHFactor(p)
    return math.floor(p * LCD_W / 480)
end

local function lvglVFactor(p)
    return math.floor(p * LCD_H / 272)
end

M.build_ui = function(wgt)
    if (wgt == nil) then log("refresh(nil)") return end
    if (wgt.options == nil) then log("refresh(wgt.options=nil)") return end
    local txtColor = wgt.options.textColor
    local titleGreyColor = LIGHTGREY

    lvgl.clear()

    -- global
    lvgl.rectangle({x=0, y=0, w=LCD_W, h=LCD_H, color=lvgl2.RGB(0x111111), filled=true})

    -- top bar
    lvgl.box({x=0, y=0, w=LCD_W*lvSCALE, h=wgt.selfTopbarHeight*lvSCALE, visible=function() return wgt.isNeedTopbar end,
        children={
            {type="rectangle", x=0, y=0, w=LCD_W*lvSCALE, h=wgt.selfTopbarHeight*lvSCALE, color=DARKGREY, filled=true},
            {type="label", x=60*lvSCALE, y=2*lvSCALE, font=FS.FONT_16, color=txtColor, text=function() return wgt.values.craft_name end},
            {type="label", x=LCD_W-100*lvSCALE, y=2*lvSCALE, w=96*lvSCALE, align=RIGHT, font=FS.FONT_8,
                color=function() return wgt.values.tx_volt_color end,
                text=function() return string.format("TxBatt %.1fV", wgt.values.tx_volt) end},
            {type="image", x=0, y=0, w=45*lvSCALE, h=45*lvSCALE, file="/SCRIPTS/RF2-dashboards/img/rf2_logo.png"},
            {type="button", x=LCD_W-230*lvSCALE, y=4*lvSCALE, w=110*lvSCALE, h=32*lvSCALE, text="Sensors",
                visible=function() return wgt.is_fullscreen == true end,
                press=function() wgt.open_diag() end},
        }
    })

    -- main dashboard area
    local pMain = lvgl.box({x=0, y=wgt.selfTopbarHeight*lvSCALE})

    -- pid profile (bank)
    pMain:box({x=(30+350)*lvSCALE, y=is800 and 185*lvSCALE or 150,
        children={
            {type="label", text="Profile", x=0, y=40*lvSCALE, font=FS.FONT_6, color=titleGreyColor},
            {type="label", text=function() return wgt.values.profile_id_str end , x=6*lvSCALE, y=0, font=FS.FONT_16 ,color=txtColor},
        }
    })

    -- rate profile
    pMain:box({x=(78+350)*lvSCALE, y=is800 and 185*lvSCALE or 150,
        children={
            {type="label", text="Rate", x=0, y=40*lvSCALE, font=FS.FONT_6, color=titleGreyColor},
            {type="label", text=function() return wgt.values.rate_id_str end , x=2*lvSCALE, y=0, font=FS.FONT_16 ,color=txtColor},
        }
    })

    -- batt profile
    pMain:box({x=(116+350)*lvSCALE, y=is800 and 185*lvSCALE or 150,
        children={
            {type="label", text="Batt", x=0, y=40*lvSCALE, font=FS.FONT_6, color=titleGreyColor},
            {type="label", text=function() return wgt.values.battery_id_str end , x=2*lvSCALE, y=0, font=FS.FONT_16 ,color=txtColor},
        }
    })

    -- time
    pMain:build({
        {type="box", x=40*lvSCALE, y=0, children={
            {type="label", text="Timer", x=0, y=0, font=FS.FONT_6, color=titleGreyColor},
            {type="label", text=function() return wgt.values.timer_str end, x=0, y=15*lvSCALE, font=FS.FONT_16 ,color=txtColor},
        }}
    })

    -- rpm
    pMain:build({{type="box", x=145*lvSCALE, y=0,
        children={
            {type="label", text="Head Speed",  x=0, y=0, font=FS.FONT_6, color=titleGreyColor},
            {type="label", text=function() return string.format("%s",wgt.values.rpm) end, x=0, y=15*lvSCALE, font=FS.FONT_16 ,color=txtColor},
        }
    }})

    -- capacity
    local bCapa = pMain:box({x=5*lvSCALE, y=is800 and 250 or 145})
    bCapa:label({text=function() return string.format("Capacity (Total: %s)", wgt.values.capaTotal) end,  x=0, y=0, font=FS.FONT_6, color=titleGreyColor})
    lib_blackbox_horz.build_ui(bCapa, wgt,
        {x=0, y=17*lvSCALE,w=310*lvSCALE,h=40*lvSCALE,segments_w=20, color=WHITE, bg_color=BLACK, cath_w=10, cath_h=30, segments_h=20, cath=false},
        function(wgt) return wgt.values.capaPercent end,
        function(wgt) return wgt.values.capaColor end
    )
    bCapa:label({x=25*lvSCALE,  y=16*lvSCALE, font=FS.FONT_16 ,color=WHITE, text=function() return string.format("%d%%", wgt.values.capaPercent) end})
    bCapa:label({x=110*lvSCALE, y=22*lvSCALE, font=FS.FONT_12 ,color=WHITE, text=function() return string.format("(%.02fv)", wgt.values.volt) end})
    -- bCapa:label({x=5, y=18, font=FS.FONT_8 ,color=WHITE, text=function() return string.format("%dmah", wgt.values.capaTotal) end})
    bCapa:label({text=function() return string.format("used:\n%dmah", wgt.values.capaUsed or 0) end, x=220*lvSCALE, y=20*lvSCALE, font=FS.FONT_6 ,color=WHITE})


    -- current
    local g_rad = 50*lvSCALE
    local g_thick = is800 and 14*lvSCALE or 8 --11 8*lvSCALE--11
    local gm_rad = g_rad-g_thick -- 10*lvSCALE
    local gm_thick = g_thick * 0.6
    local g_y = 55*lvSCALE
    local g_angel_min = 140
    local g_angel_max = 400
    local function calEndAngle(percent)
        if percent==nil then return 0 end
        local v = ((percent/100) * (g_angel_max-g_angel_min)) + g_angel_min
        return v
    end

    local bCurr = pMain:box({x=2*lvSCALE, y=g_y,
        children={
            {type="label", text="Current",  x=25*lvSCALE, y=85*lvSCALE, font=FS.FONT_6, color=titleGreyColor},
            {type="label", x=35*lvSCALE, y=40*lvSCALE, text=function() return string.format("%dA", wgt.values.curr) end, font=FS.FONT_8, color=txtColor},
            {type="label", x=30*lvSCALE, y=65*lvSCALE, text=function() return string.format("+%dA", wgt.values.curr_max) end, font=FS.FONT_8, color=txtColor},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=g_rad, thickness=g_thick, startAngle=g_angel_min, endAngle=g_angel_max, rounded=true, color=lvgl2.RGB(0x444444)},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=gm_rad, thickness=gm_thick, startAngle=g_angel_min, endAngle=function() return calEndAngle(wgt.values.curr_max_percent) end, color=lvgl2.RGB(0xFF623F), opacity=180},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=g_rad , thickness=g_thick,  startAngle=g_angel_min, endAngle=function() return calEndAngle(wgt.values.curr_percent)     end, color=lvgl2.RGB(0xFF623F)},
        }
    })
    -- thr
    pMain:box({x=2+2*g_rad+10*lvSCALE, y=g_y,
        children={
            {type="label", text="Thr",  x=35*lvSCALE, y=85*lvSCALE, font=FS.FONT_6, color=titleGreyColor},
            {type="label", x=35*lvSCALE, y=40*lvSCALE, text=function() return string.format("%s%%", wgt.values.thr)      end, font=FS.FONT_8, color=txtColor},
            {type="label", x=35*lvSCALE, y=65*lvSCALE, text=function() return string.format("+%s%%", wgt.values.thr_max) end, font=FS.FONT_8, color=txtColor},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=g_rad, thickness=g_thick, startAngle=g_angel_min, endAngle=g_angel_max, color=lvgl2.RGB(0x444444)},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=gm_rad, thickness=gm_thick, startAngle=g_angel_min, endAngle=function() return calEndAngle(wgt.values.thr_max) end, color=lvgl2.RGB(0xFFA72C), opacity=80},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=g_rad, thickness=g_thick, startAngle=g_angel_min, endAngle=function() return calEndAngle(wgt.values.thr)     end, color=lvgl2.RGB(0xFFA72C)},
        }
    })

    -- Temperature
    pMain:box({x=2+4*g_rad+20*lvSCALE, y=g_y,
        children={
            {type="label", text="temp",  x=35*lvSCALE, y=85*lvSCALE, font=FS.FONT_6, color=titleGreyColor},
            {type="label", x=35*lvSCALE, y=40*lvSCALE, text=function() return string.format("%d°c", wgt.values.EscT or "--°c") end, font=FS.FONT_8, color=txtColor},
            {type="label", x=35*lvSCALE, y=65*lvSCALE, text=function() return string.format("+%d°c", wgt.values.EscT_max or "--°c") end, font=FS.FONT_8, color=txtColor},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=g_rad, thickness=g_thick, startAngle=g_angel_min, endAngle=g_angel_max, color=lvgl2.RGB(0x444444)},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=gm_rad, thickness=gm_thick, startAngle=g_angel_min, endAngle=function() return calEndAngle(wgt.values.EscT_max_percent) end, color=lvgl2.RGB(0x1F96C2), opacity=180},
            {type="arc",   x=50*lvSCALE, y=50*lvSCALE, radius=g_rad,  thickness=g_thick,  startAngle=g_angel_min, endAngle=function() return calEndAngle(wgt.values.EscT_percent)     end, color=lvgl2.RGB(0x1F96C2)},
        }
    })

    -- image
    local isizew=is800 and 340 or 150
    local isizeh=is800 and 200 or 100
    pMain:box({x=330*lvSCALE, y=5*lvSCALE, visible=function() return wgt.is_connected==true end,
        children={
            -- {type="rectangle", x=0, y=0, w=isizew, h=isizeh, thickness=4, rounded=15, filled=false, color=GREY},
            {type="image", x=0, y=0, w=isizew, h=isizeh, fill=false, file=function() return wgt.values.img_craft_image_name end},
            -- craft name
            {type="rectangle", x=6*lvSCALE, y=isizeh-25*lvSCALE, w=isizew-20, h=20*lvSCALE, filled=true, rounded=8, color=DARKGREY, opacity=200},
            {type="label", text=function() return wgt.values.craft_name end,  x=15*lvSCALE, y=isizeh-25*lvSCALE, font=FS.FONT_8 ,color=txtColor},
            -- flights count
            {type="label", text=function() return string.format("%s Flights", wgt.values.model_total_flights or "000") end , x=is800 and 90 or 8*lvSCALE, y=isizeh+10*lvSCALE, font=FS.FONT_8, color=lvgl2.RGB(0x999999)},
    }})


    -- failed to arm flags
    pMain:box({x=100*lvSCALE, y=25*lvSCALE, visible=function() return wgt.values.arm_fail end,
        children={
            {type="rectangle", x=0, y=0, w=280*lvSCALE, h=150*lvSCALE, color=RED, filled=true, rounded=8*lvSCALE, opacity=245},
            {type="label", text=function()
                return string.format("Arming not allowed: \n%s", wgt.values.arm_disable_flags_txt)
            end, x=10*lvSCALE, y=0, font=FS.FONT_8, color=WHITE},
        }
    })

    -- no connection
    pMain:box({x=330*lvSCALE, y=5*lvSCALE, visible=function() return wgt.is_connected==false end,
        children={
            {type="rectangle", x=0, y=0, w=isizew, h=isizeh, rounded=15*lvSCALE, filled=true, opacity=250, color=BLACK},
            {type="image",     x=0, y=0, w=isizew, h=isizeh, file=baseDir.."/img/no_connection_wr.png"},
            {type="label",     x=10*lvSCALE, y=70*lvSCALE, text=function() return wgt.not_connected_error end , font=FS.FONT_8, color=WHITE},
        }
    })

    pMain:box({x=0, y=0, visible=function() return wgt.dbg_layout_enabled end,
        children={
            {type="label", x=300*lvSCALE, y=190*lvSCALE, text=function() return string.format("dbgX: %d, dbgY: %d", wgt.dbgx, wgt.dbgy) end, font=FS.FONT_6, color=YELLOW},
        }
    })

    -- app_ver
    pMain:box({x=LCD_W -50*lvSCALE, y=LCD_H -82*lvSCALE,
        children={
            {type="label", text=function() return string.format("v%s", wgt.app_ver) end , x=0, y=0, font=FS.FONT_6 ,color=lvgl2.RGB(0x999999)},
        }
    })

    -- status bar
    wgt.statusbar.init(wgt, "VenbS & Shmuely", {
        {name="LQ-:",   ftxt=function() return string.format("LQ: %s/%s%%",         wgt.values.link_rqly,   wgt.values.link_rqly_min) end, color=GREEN, sensor=wgt.tlmEngine.sensorTable.link_rqly  },
        {name="VBec-:", ftxt=function() return string.format("VBec: %0.1f/%0.1fV",  wgt.values.vbec,        wgt.values.vbec_min     ) end, color=GREEN, sensor=wgt.tlmEngine.sensorTable.vbec },
        {name="Curr+:", ftxt=function() return string.format("A: %d/%dA",           wgt.values.curr,        wgt.values.curr_max     ) end, sensor=wgt.tlmEngine.sensorTable.current},
        {name="TPwr+:", ftxt=function() return string.format("TPwr+: %smw",         wgt.values.link_tx_power_max                    ) end, sensor=wgt.tlmEngine.sensorTable.link_tx_power},
        {name="Thr+:",  ftxt=function() return string.format("Thr+: %s%%",          wgt.values.thr_max                              ) end, sensor=wgt.tlmEngine.sensorTable.throttle_percent},
    })
    wgt.statusbar.build_ui(pMain, wgt)

end

M.refresh = function(wgt, event, touchState)
    wgt.statusbar.refresh()
end

return M

