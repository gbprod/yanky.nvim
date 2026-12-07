local yanky = require("yanky")
local wrappers = require("yanky.wrappers")

local function get_buf_lines()
  return vim.api.nvim_buf_get_lines(0, 0, -1, false)
end

local function execute_keys(feedkeys)
  local keys = vim.api.nvim_replace_termcodes(feedkeys, true, false, true)
  vim.api.nvim_feedkeys(keys, "x!", false)
end

describe("Wrappers with read-only registers", function()
  before_each(function()
    yanky.setup({
      ring = {
        storage = "memory",
        permanent_wrapper = wrappers.remove_carriage_return,
      },
    })

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_command("buffer " .. buf)
    vim.api.nvim_buf_set_name(buf, "test_readonly_reg_" .. buf .. ".txt")
    vim.api.nvim_buf_set_lines(0, 0, -1, true, { "prefix:", "second" })
    execute_keys("i<BS><C-G>u<esc>")
  end)

  after_each(function()
    yanky.setup({ ring = { storage = "memory" } })
  end)

  it("should paste from % register with permanent_wrapper remove_carriage_return without error", function()
    vim.fn.setreg('"', "original", "v")
    execute_keys('gg$"%p')

    local expected = "prefix:" .. vim.fn.getreg("%")
    assert.are.same({ expected, "second" }, get_buf_lines())
    -- Default register must be restored intact
    assert.are.same("original", vim.fn.getreg('"'))
  end)

  it("should paste linewise from % register when combining permanent_wrapper and linewise wrapper", function()
    vim.fn.setreg('"', "original", "v")
    yanky.init_ring("p", "%", 1, false, wrappers.remove_carriage_return(wrappers.linewise()))

    local expected_name = vim.fn.getreg("%")
    assert.are.same({ "prefix:", expected_name, "second" }, get_buf_lines())
    assert.are.same("original", vim.fn.getreg('"'))
  end)

  it("should allow cycling after putting from % register", function()
    execute_keys("jyy")
    execute_keys('gg$"%p')
    execute_keys(",p")

    assert.are.same({ "prefix:", "second", "second" }, get_buf_lines())
  end)
end)
