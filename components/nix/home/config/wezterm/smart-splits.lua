local w = require("wezterm")
local M = {}

-- if you are *NOT* lazy-loading smart-splits.nvim (recommended)
local function is_vim(pane)
    -- this is set by the plugin, and unset on ExitPre in Neovim
    return pane:get_user_vars().IS_NVIM == "true"
end

-- Programs which get the `CTRL+h/j/k/l` keys passed through
-- (e.g. to move the selection in a list).
local pass_through_programs = {
    "fzf",
    "tv",
}

local function is_pass_through_program(path)
    local name = (path or ""):match("([^/]+)$")
    for _, p in ipairs(pass_through_programs) do
        if name == p then
            return true
        end
    end
    return false
end

-- Check the process and all its children.
-- A shell widget (e.g. `tv` on `CTRL+T` in zsh) runs the program in a
-- command substitution, which stays in the process group of the shell.
-- The foreground process is then the shell and the program is a child.
local function has_pass_through_program(info)
    if info == nil then
        return false
    end

    if is_pass_through_program(info.executable) or is_pass_through_program(info.name) then
        return true
    end

    for _, child in pairs(info.children or {}) do
        if has_pass_through_program(child) then
            return true
        end
    end

    return false
end

local function is_pass_through(pane)
    if is_vim(pane) then
        return true
    end

    -- Is `nil` for panes which are not local (e.g. on a remote mux domain).
    return has_pass_through_program(pane:get_foreground_process_info())
end

local direction_keys = {
    h = "Left",
    j = "Down",
    k = "Up",
    l = "Right",
}

M.split_nav = function(resize_or_move, key, mod)
    return {
        key = key,

        mods = resize_or_move == "resize" and "CTRL|SHIFT" or "CTRL",

        action = w.action_callback(function(win, pane)
            -- Resize keys are passed only to vim, move keys also to the
            -- `pass_through_programs`.
            local pass_through
            if resize_or_move == "resize" then
                pass_through = is_vim(pane)
            else
                pass_through = is_pass_through(pane)
            end

            if pass_through then
                -- Pass the keys through to the program.
                win:perform_action({
                    SendKey = { key = key, mods = resize_or_move == "resize" and "META" or "CTRL" },
                }, pane)
            else
                if resize_or_move == "resize" then
                    win:perform_action({ AdjustPaneSize = { direction_keys[key], 3 } }, pane)
                else
                    win:perform_action({ ActivatePaneDirection = direction_keys[key] }, pane)
                end
            end
        end),
    }
end

return M
