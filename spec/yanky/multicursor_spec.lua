-- Multicursor only replays typed keys, so these tests drive a child Neovim through RPC.

local child

local function start(clipboard)
  child = vim.fn.jobstart({ vim.v.progpath, "--embed", "--headless", "-n", "-u", "spec/init.lua" }, { rpc = true })
  vim.rpcrequest(
    child,
    "nvim_exec_lua",
    [[
      local content = { { "" }, "v" }
      local function copy(lines, regtype)
        content = { lines, regtype }
      end
      local function paste()
        return content
      end
      vim.g.clipboard = {
        name = "fake",
        copy = { ["+"] = copy, ["*"] = copy },
        paste = { ["+"] = paste, ["*"] = paste },
      }
      vim.o.clipboard = ...
      vim.api.nvim_buf_set_lines(0, 0, -1, true, { "foo one", "bar two", "baz three" })
    ]],
    { clipboard }
  )
end

local function assert_lines(keys, expected)
  -- One cursor per line, with 'follow' mode enabled to replay motions
  vim.rpcrequest(child, "nvim_input", "QjQj1q=" .. keys)

  local lines
  vim.wait(1000, function()
    lines = vim.rpcrequest(child, "nvim_buf_get_lines", 0, 0, -1, true)
    return vim.deep_equal(expected, lines)
  end, 20)

  assert.are.same(expected, lines)
end

describe("Multicursor", function()
  if vim.v.cascading == nil then
    pending("requires Neovim 0.13", function() end)
    return
  end

  after_each(function()
    vim.fn.jobstop(child)
  end)

  for _, clipboard in ipairs({ "", "unnamed", "unnamedplus" }) do
    describe(string.format("with clipboard=%s", clipboard), function()
      before_each(function()
        start(clipboard)
      end)

      it("should put the text deleted by each cursor", function()
        assert_lines("diw$p", { " onefoo", " twobar", " threebaz" })
      end)

      it("should put the text yanked by each cursor", function()
        assert_lines("yiw$p", { "foo onefoo", "bar twobar", "baz threebaz" })
      end)

      it("should put before", function()
        assert_lines("diw$P", { " onfooe", " twbaro", " threbaze" })
      end)

      it("should put over a visual selection", function()
        assert_lines("yiwwviwp", { "foo foo", "bar bar", "baz baz" })
      end)

      it("should put with a wrapper", function()
        vim.rpcrequest(child, "nvim_command", "nmap gl <Plug>(YankyPutAfterLinewise)")
        assert_lines("yiwgl", { "foo one", "foo", "bar two", "bar", "baz three", "baz" })
      end)

      it("should move the cursor of each put with set_cursor_pos", function()
        vim.rpcrequest(
          child,
          "nvim_exec_lua",
          [[
            vim.keymap.set("n", "p", function()
              require("yanky").put("p", false, require("yanky.wrappers").set_cursor_pos("`["))
            end)
          ]],
          {}
        )
        assert_lines("diw$pix<esc>", { " onexfoo", " twoxbar", " threexbaz" })
      end)
    end)
  end
end)
