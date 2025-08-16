       
local menu = {
    super_toos = ui.add_checkbox("Super Toos"),
    bhop_fix = ui.add_checkbox("Bunny-hop Fix"),
    autostrafe = ui.add_checkbox("Autostrafe"),
    strafe_rage = ui.add_checkbox("Strafe: Rage"),
    strafe_circle = ui.add_checkbox("Strafe: Circle"),

    
}

local bhop_data = {
    was_on_ground = false,
    last_jumped = false,
    in_air_time = 0,
}

local toos = {
    active = false,
    sequence = 0,
    cycle = 0,
    tilt_progress = 0
}


local toos_active = false
local toos_sequence = 0
local toos_cycle = 0

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function angle_lerp(a, b, t)
    local diff = normalize_angle(b - a)
    return a + diff * t
end


local function apply_super_toos(cmd)
    if not menu.super_toos:get() or not menu.toos_key:get() then
        disable_super_toos()
        return
    end

    local local_player = entitylist.get_local_player()
    if not local_player or not local_player:is_alive() then
        disable_super_toos()
        return
    end

   
    if not toos.active then
        toos.sequence = local_player:get_prop("m_nSequence")
        toos.cycle = local_player:get_prop("m_flCycle")
        toos.mins = local_player:get_prop("m_vecMins")
        toos.maxs = local_player:get_prop("m_vecMaxs")
        toos.active = true
        toos.tilt_progress = 0
    end

   
    toos.tilt_progress = math.min(1.0, toos.tilt_progress + 0.1)
    cmd.viewangles.x = cmd.viewangles.x + 30 * toos.tilt_progress

    
    local target_mins = vector3_t(-3, -3, -3)
    local target_maxs = vector3_t(3, 3, 3)

    local cur_mins = local_player:get_prop("m_vecMins")
    local cur_maxs = local_player:get_prop("m_vecMaxs")

    local smooth = 1.25

    local new_mins = vector3_t(
        lerp(cur_mins.x, target_mins.x, smooth),
        lerp(cur_mins.y, target_mins.y, smooth),
        lerp(cur_mins.z, target_mins.z, smooth)
    )

    local new_maxs = vector3_t(
        lerp(cur_maxs.x, target_maxs.x, smooth),
        lerp(cur_maxs.y, target_maxs.y, smooth),
        lerp(cur_maxs.z, target_maxs.z, smooth)
    )

    local_player:set_prop("m_vecMins", new_mins)
    local_player:set_prop("m_vecMaxs", new_maxs)

     
    local cycle = local_player:get_prop("m_flCycle")
    local next_cycle = 1.0 + 0.5 * math.sin(global_vars.curtime * 10)  
    local_player:set_prop("m_flCycle", lerp(cycle, next_cycle, 0.1))
    local_player:set_prop("m_nSequence", 13) 

 
    local_player:set_prop("m_flMaxspeed", 250)  
end

local function disable_super_toos()
    if not toos.active then return end

    local local_player = entitylist.get_local_player()
    if local_player and local_player:is_alive() then
       
        local cur_mins = local_player:get_prop("m_vecMins")
        local cur_maxs = local_player:get_prop("m_vecMaxs")

        local restored_mins = vector3_t(-16, -16, 0)
        local restored_maxs = vector3_t(16, 16, 90)

        local new_mins = vector3_t(
            lerp(cur_mins.x, restored_mins.x, 0.2),
            lerp(cur_mins.y, restored_mins.y, 0.2),
            lerp(cur_mins.z, restored_mins.z, 0.2)
        )

        local new_maxs = vector3_t(
            lerp(cur_maxs.x, restored_maxs.x, 0.2),
            lerp(cur_maxs.y, restored_maxs.y, 0.2),
            lerp(cur_maxs.z, restored_maxs.z, 0.2)
        )

        
        if (cur_mins - restored_mins):length() > 1 or (cur_maxs - restored_maxs):length() > 1 then
            local_player:set_prop("m_vecMins", new_mins)
            local_player:set_prop("m_vecMaxs", new_maxs)
        else
             
            local_player:set_prop("m_vecMins", restored_mins)
            local_player:set_prop("m_vecMaxs", restored_maxs)
            local_player:set_prop("m_nSequence", toos.sequence)
            local_player:set_prop("m_flCycle", toos.cycle)
            toos.active = false
            toos.tilt_progress = 0
        end
    else
        toos.active = false
    end
end

 
local function update_ground_fix(player, cmd)
    if not player or not player:is_alive() then return end

    local flags = player:get_prop("m_fFlags")
    local on_ground = bit.band(flags, 1) ~= 0   

    
    player:set_prop("m_bIsWalking", not on_ground and 0 or 1)

   
    if on_ground and not bhop_data.was_on_ground then
        bhop_data.last_jumped = false
    end

    bhop_data.was_on_ground = on_ground
    if not on_ground then
        bhop_data.in_air_time = bhop_data.in_air_time + global_vars.interval_per_tick
    else
        bhop_data.in_air_time = 0
    end
end

local function apply_bunnyhop_fix(cmd)
    if not menu.bhop_fix:get() then return end

    local local_player = entitylist.get_local_player()
    if not local_player or not local_player:is_alive() then return end

    local flags = local_player:get_prop("m_fFlags")
    local on_ground = is_on_ground_predicted(local_player)  
    local velocity = local_player:get_prop("m_vecVelocity") or { x = 0, y = 0, z = 0 }
    local speed = math.sqrt(velocity.x^2 + velocity.y^2)

    
    if not on_ground and bit.band(cmd.buttons, 2) ~= 0 then
        cmd.buttons = bit.bxor(cmd.buttons, 2)
    end

    
    if on_ground and not bhop_data.was_on_ground then
        if bit.band(engine.get_keys(), 2) ~= 0 then   
            cmd.buttons = bit.bor(cmd.buttons, 2)
        end
        bhop_data.last_jumped = true
        bhop_data.last_jump_time = global_vars.curtime
    end

    
    if speed < 10 and on_ground then
        cmd.forwardmove = 450   
    end

    
    bhop_data.was_on_ground = on_ground
end


local function apply_autostrafe(cmd)
    if not menu.autostrafe:get() then return end

    local local_player = entitylist.get_local_player()
    if not local_player or not local_player:is_alive() then return end

    local velocity = local_player:get_prop("m_vecVelocity") or { x = 0, y = 0, z = 0 }
    local speed = math.sqrt(velocity.x^2 + velocity.y^2)

    cmd.forwardmove = 0
    cmd.sidemove = 0

 
    if menu.strafe_rage:get() then
        if speed < 5 then
            cmd.sidemove = 450
        else
            cmd.sidemove = (global_vars.tickcount % 2 == 0) and 450 or -450
        end
    elseif menu.strafe_circle:get() then
        local phase = math.sin(global_vars.curtime * 5.0)
        cmd.sidemove = 450 * phase
        cmd.forwardmove = 450 * math.cos(global_vars.curtime * 5.0)
    end
end
