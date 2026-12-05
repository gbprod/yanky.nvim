local utils = require("yanky.utils")

local system_clipboard = {
  state = {
    register_on_focus_lost = nil,
    reg_info_on_focus_lost = nil,
  },
}

local function get_clipboard_register()
  return system_clipboard.config.clipboard_register or utils.get_system_register()
end

function system_clipboard.setup()
  system_clipboard.config = require("yanky.config").options.system_clipboard
  system_clipboard.history = require("yanky.history")

  if system_clipboard.config.sync_with_ring then
    local focused_real = true -- realtime state of focus
    local focused_delayed = true -- delayed state of focus

    local timer = nil
    vim.api.nvim_create_autocmd({ "FocusGained", "FocusLost" }, {
      group = vim.api.nvim_create_augroup("YankySyncClipboard", { clear = true }),
      callback = function(ev)
        if ev.event == "FocusLost" then
          focused_real = false
          if timer then
            timer:stop()
          end
          timer = vim.defer_fn(function()
            if not focused_real then -- still not focused
              system_clipboard.on_focus_lost()
              focused_delayed = false
            end
          end, 500)
        elseif ev.event == "FocusGained" then
          if not focused_delayed then
            system_clipboard.on_focus_gained()
          end
          focused_real = true
          focused_delayed = true
        end
        -- don't execute focus autocmds while fetching the clipboard,
        -- since clipboard tools can steal focus
      end,
    })
  end
end

function system_clipboard.on_focus_lost()
  local register = get_clipboard_register()
  system_clipboard.state.register_on_focus_lost = register
  system_clipboard.state.reg_info_on_focus_lost = utils.get_register_info(register)
end

function system_clipboard.on_focus_gained()
  local register = system_clipboard.state.register_on_focus_lost or get_clipboard_register()
  local new_reg_info = utils.get_register_info(register)

  if new_reg_info == nil then
    system_clipboard.state.register_on_focus_lost = nil
    system_clipboard.state.reg_info_on_focus_lost = nil
    return
  end

  if
    system_clipboard.state.reg_info_on_focus_lost ~= nil
    and not vim.deep_equal(system_clipboard.state.reg_info_on_focus_lost, new_reg_info)
  then
    system_clipboard.history.push(new_reg_info, { source = "clipboard" })
  end

  system_clipboard.state.register_on_focus_lost = nil
  system_clipboard.state.reg_info_on_focus_lost = nil
end

return system_clipboard
