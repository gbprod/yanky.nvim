local utils = require("yanky.utils")

local wrappers = {}

local function with_transformed_register(state, next, callback, transform)
  local body = vim.fn.getreg(state.register)
  local regtype = vim.fn.getregtype(state.register)
  local new_body, new_regtype = transform(body, regtype)

  local orig_register = state.register
  local target_register = orig_register
  local restore_body, restore_regtype = body, regtype

  if utils.is_readonly_register(orig_register) then
    target_register = utils.get_default_register()
    restore_body = vim.fn.getreg(target_register)
    restore_regtype = vim.fn.getregtype(target_register)
    state.register = target_register
  end

  vim.fn.setreg(target_register, new_body, new_regtype)

  local ok, err = pcall(function()
    if nil == next then
      callback(state)
    else
      next(state, callback)
    end
  end)

  state.register = orig_register
  vim.fn.setreg(target_register, restore_body, restore_regtype)

  if not ok then
    error(err)
  end
end

function wrappers.linewise(next)
  return function(state, callback)
    with_transformed_register(state, next, callback, function(body)
      return body, "l"
    end)
  end
end

function wrappers.charwise(next)
  return function(state, callback)
    with_transformed_register(state, next, callback, function(body)
      return body:gsub("\n$", ""), "c"
    end)
  end
end

function wrappers.blockwise(next)
  return function(state, callback)
    with_transformed_register(state, next, callback, function(body)
      return body, "b"
    end)
  end
end

function wrappers.trim_and_join_lines(next)
  return function(state, callback)
    with_transformed_register(state, next, callback, function(body, regtype)
      local reformated_body = body:gsub("%s*\r?\n%s*", " "):gsub("^%s*", ""):gsub("%s*$", "")
      return reformated_body, regtype
    end)
  end
end

function wrappers.change(change, next)
  return function(state, callback)
    if nil == next then
      callback(state)
    else
      next(state, callback)
    end

    local mark_start = vim.api.nvim_buf_get_mark(0, "[")
    local mark_end = vim.api.nvim_buf_get_mark(0, "]")

    local cursor_pos = vim.api.nvim_win_get_cursor(0)
    vim.cmd(string.format("silent '[,']normal! %s", change))
    vim.api.nvim_win_set_cursor(0, cursor_pos)
    vim.cmd(string.format("silent normal! %s", (state.type == "gp" or state.type == "gP") and "0" or "^"))

    vim.api.nvim_buf_set_mark(0, "[", mark_start[1], mark_start[2], {})
    vim.api.nvim_buf_set_mark(0, "]", mark_end[1], mark_end[2], {})
  end
end

function wrappers.set_cursor_pos(pos, next)
  return function(state, callback)
    if nil == next then
      callback(state)
    else
      next(state, callback)
    end

    vim.cmd(string.format("silent normal! %s", pos))
  end
end

function wrappers.remove_carriage_return(next)
  return function(state, callback)
    with_transformed_register(state, next, callback, function(body, regtype)
      return body:gsub("\r", ""), regtype
    end)
  end
end

return wrappers
