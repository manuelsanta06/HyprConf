return function(config)
  local function slider(axis,direction,command)
    local pending,lastUpdate=0,0

    local function apply()
      local change=math.floor(math.abs(pending))
      if change==0 then return end
      local sign=pending<0 and -1 or 1
      pending=pending-sign*change
      hl.exec_cmd(command..change.."%"..(sign<0 and "-" or "+"))
    end

    local function update(event)
      pending=pending+event.delta[axis]*direction*config.gestureSensitivity
      if event.time_ms-lastUpdate<40 or math.abs(pending)<1 then return end
      lastUpdate=event.time_ms
      apply()
    end

    return{
      start=function(event)
        pending,lastUpdate=0,event.time_ms-40
        update(event)
      end,
      update=update,
      finish=function(event)if not event.cancelled then apply() end end,
    }
  end

  hl.gesture({fingers=3,direction="vertical",action=slider("y",-1,"wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ ")})
  hl.gesture({fingers=3,direction="horizontal",action=slider("x",1,"brightnessctl -q s ")})
end
