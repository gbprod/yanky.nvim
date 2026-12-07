local yanky = require("yanky")
local utils = require("yanky.utils")

describe("Sync clipbard", function()
  local orig_get_default_register
  local orig_get_register_info

  before_each(function()
    orig_get_default_register = utils.get_default_register
    orig_get_register_info = utils.get_register_info
    yanky.setup({
      ring = {
        storage = "memory",
      },
      system_clipboard = {
        sync_with_ring = true,
      },
    })
  end)

  after_each(function()
    utils.get_default_register = orig_get_default_register
    utils.get_register_info = orig_get_register_info
  end)

  it("should add system clipboard to history on focus", function()
    -- vim.fn.setreg("*", "default_value", "V")
    -- system_clipboard.on_focus_lost()
    --
    -- vim.fn.setreg("*", "new_value", "v")
    -- system_clipboard.on_focus_gained()
    --
    -- assert.are.same({
    --   regcontents = "new_value",
    --   regtype = "v",
    -- }, yanky.history.first())
  end)

  it("should not push system clipboard into history on init when sync_with_ring is false", function()
    utils.get_default_register = function()
      return "+"
    end
    utils.get_register_info = function(reg)
      if reg == "+" then
        return { regcontents = "secret-from-os-clipboard", regtype = "v" }
      end
      return orig_get_register_info(reg)
    end

    yanky.setup({
      ring = { storage = "memory" },
      system_clipboard = { sync_with_ring = false },
    })
    yanky.init_history()

    assert.is_nil(yanky.history.first())
    local autocmds = vim.api.nvim_get_autocmds({ group = "YankySyncClipboard" })
    assert.are.same({}, autocmds)
  end)

  it("should push system clipboard into history on init when sync_with_ring is true", function()
    utils.get_default_register = function()
      return "+"
    end
    utils.get_register_info = function(reg)
      if reg == "+" then
        return { regcontents = "from-os-clipboard", regtype = "v" }
      end
      return orig_get_register_info(reg)
    end

    yanky.setup({
      ring = { storage = "memory" },
      system_clipboard = { sync_with_ring = true },
    })
    yanky.init_history()

    assert.are.same({
      regcontents = "from-os-clipboard",
      regtype = "v",
    }, yanky.history.first())
  end)

  it("should still push unnamed register on init when sync_with_ring is false", function()
    utils.get_default_register = function()
      return '"'
    end
    utils.get_register_info = function(reg)
      if reg == '"' then
        return { regcontents = "from-unnamed-register", regtype = "v" }
      end
      return orig_get_register_info(reg)
    end

    yanky.setup({
      ring = { storage = "memory" },
      system_clipboard = { sync_with_ring = false },
    })
    yanky.init_history()

    assert.are.same({
      regcontents = "from-unnamed-register",
      regtype = "v",
    }, yanky.history.first())
  end)
end)
