-- Moves every window a Steam game opens to pair 4 (HDMI-A-1) and tags it
-- `game`. Steam sets `SteamGameId` in the environment of each game it
-- launches; the Steam client itself runs without it. Reading the window's
-- process environment catches games whatever class they set, native ones
-- included.
--
-- Known limitation: an XWayland window reports the pid from `_NET_WM_PID`.
-- A game that sets none, or sets a pid from a sandbox namespace, escapes.

local M = {}

local WORKSPACE = 4

-- Returns the Steam game id from the environment of `pid`, or nil.
function M.game_id(pid)
    if not pid or pid <= 0 then
        return nil
    end
    local f = io.open("/proc/" .. pid .. "/environ", "rb")
    if not f then
        return nil
    end
    local env = "\0" .. f:read("a")
    f:close()
    local id = env:match("\0SteamGameId=(%d+)")
    if id and id ~= "0" then
        return id
    end
    return nil
end

hl.on("window.open", function(w)
    if M.game_id(w.pid) then
        hl.dispatch(hl.dsp.window.tag({ tag = "+game", window = w }))
        hl.dispatch(hl.dsp.window.move({ workspace = WORKSPACE, window = w }))
    end
end)

return M
