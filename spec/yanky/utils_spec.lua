local yanky = require("yanky")
local utils = require("yanky.utils")

describe("utils.is_visual_mode", function()
  after_each(function()
    vim.cmd([[execute "normal! \<esc>"]])
  end)

  it("should return false in normal mode", function()
    assert.is_false(utils.is_visual_mode())
  end)

  it("should return true in charwise visual mode", function()
    vim.cmd([[execute "normal! v"]])
    assert.is_true(utils.is_visual_mode())
  end)

  it("should return true in linewise visual mode", function()
    vim.cmd([[execute "normal! V"]])
    assert.is_true(utils.is_visual_mode())
  end)

  it("should return true in blockwise visual mode", function()
    vim.cmd([[execute "normal! \<C-v>"]])
    assert.is_true(utils.is_visual_mode())
  end)
end)

describe("utils.is_osc52_active", function()
  after_each(function()
    vim.g.clipboard = nil
  end)

  it("should return false when vim.g.clipboard is nil", function()
    vim.g.clipboard = nil
    assert.is_false(utils.is_osc52_active())
  end)

  it("should return false when vim.g.clipboard has no name field", function()
    vim.g.clipboard = { copy = {}, paste = {} }
    assert.is_false(utils.is_osc52_active())
  end)

  it("should return false when clipboard name is not OSC 52", function()
    vim.g.clipboard = { name = "xclip" }
    assert.is_false(utils.is_osc52_active())
  end)

  it("should return true when clipboard name is OSC 52", function()
    vim.g.clipboard = { name = "OSC 52" }
    assert.is_true(utils.is_osc52_active())
  end)
end)

describe("utils.get_default_register", function()
  after_each(function()
    vim.g.clipboard = nil
    vim.api.nvim_set_option_value("clipboard", "", {})
  end)

  it("should return unnamed register when OSC 52 is active", function()
    vim.g.clipboard = { name = "OSC 52" }
    vim.api.nvim_set_option_value("clipboard", "unnamedplus", {})
    assert.are.equal('"', utils.get_default_register())
  end)

  it("should return unnamed register when OSC 52 is active with unnamed", function()
    vim.g.clipboard = { name = "OSC 52" }
    vim.api.nvim_set_option_value("clipboard", "unnamed", {})
    assert.are.equal('"', utils.get_default_register())
  end)
end)

describe("utils.get_register", function()
  after_each(function()
    vim.g.clipboard = nil
  end)

  it("should return unnamed register when OSC 52 is active and register is +", function()
    vim.g.clipboard = { name = "OSC 52" }
    assert.are.equal('"', utils.get_register("+"))
  end)

  it("should return unnamed register when OSC 52 is active and register is *", function()
    vim.g.clipboard = { name = "OSC 52" }
    assert.are.equal('"', utils.get_register("*"))
  end)

  it("should preserve register when OSC 52 is not active", function()
    vim.g.clipboard = nil
    assert.are.equal("+", utils.get_register("+"))
  end)

  it("should preserve non-clipboard register when OSC 52 is active", function()
    vim.g.clipboard = { name = "OSC 52" }
    assert.are.equal("a", utils.get_register("a"))
  end)
end)

describe("utils.get_register_info", function()
  local original_clipboard

  local function fake_clipboard_provider()
    return {
      name = "test",
      copy = {
        ["+"] = function() end,
        ["*"] = function() end,
      },
      paste = {
        ["+"] = function()
          vim.cmd([[echohl WarningMsg | echomsg "clipboard: error: Nothing is copied" | echohl None]])
          return {}
        end,
        ["*"] = function()
          return {}
        end,
      },
      cache_enabled = false,
    }
  end

  local function messages()
    return vim.api.nvim_exec2("messages", { output = true }).output
  end

  before_each(function()
    original_clipboard = vim.g.clipboard
  end)

  after_each(function()
    vim.g.clipboard = original_clipboard
    vim.api.nvim_set_option_value("clipboard", "", {})
    vim.cmd([[messages clear]])
  end)

  it("suppresses clipboard provider messages", function()
    vim.g.clipboard = fake_clipboard_provider()
    vim.cmd([[messages clear]])

    local info = utils.get_register_info("+")

    assert.is.same({ regcontents = "", regtype = "v" }, info)
    assert.are.equal("", messages())
  end)

  it("suppresses clipboard provider messages when initialising history", function()
    vim.g.clipboard = fake_clipboard_provider()
    vim.api.nvim_set_option_value("clipboard", "unnamedplus", {})
    yanky.history.clear()
    vim.cmd([[messages clear]])

    assert.are.equal("+", utils.get_default_register())

    yanky.init_history()

    assert.are.equal("", messages())
  end)
end)
