#!/usr/bin/env lua5.1
-- Regression test for issue #137: backspace must match surrounding pairs even when `when` is false.

vim = {
  islist = function(t) return type(t) == 'table' and t[1] ~= nil and not t.opening end,
  tbl_filter = function(fn, tbl)
    local out = {}
    for _, v in ipairs(tbl) do
      if fn(v) then table.insert(out, v) end
    end
    return out
  end,
  list_extend = function(dest, src)
    for _, v in ipairs(src) do
      table.insert(dest, v)
    end
    return dest
  end,
}

package.path = table.concat({
  'lua/?.lua',
  'lua/?/init.lua',
}, ';')

local rule_lib = require('blink.pairs.rule')

local function mock_ctx(line, col)
  local self = {
    mode = 'i',
    line = line,
    cursor = { row = 1, col = col },
    ts = {
      is_language = function(_, langs)
        for _, l in ipairs(langs) do
          if l == 'lua' then return true end
        end
        return false
      end,
    },
  }

  function self:text_before_cursor(chars)
    return self.line:sub(chars and (self.cursor.col - chars + 1) or 1, self.cursor.col)
  end

  function self:text_after_cursor(chars)
    return self.line:sub(self.cursor.col + 1, chars and (self.cursor.col + chars) or nil)
  end

  return self
end

local definitions = {
  ['('] = {
    {
      '(',
      '),',
      languages = { 'lua' },
      when = function() return user_when_active end,
    },
    { '(', ')' },
  },
}

user_when_active = false

local rules_by_key = rule_lib.parse(definitions)
local all_rules = rule_lib.get_all(rules_by_key)

-- Cursor inside expanded table pair (|), — nvim uses 0-based columns
local ctx = mock_ctx('(),', 1)
local matched, _ = rule_lib.get_surrounding(ctx, all_rules, 'backspace')

if matched == nil then
  io.stderr:write('FAIL: expected a surrounding rule for (|), on backspace\n')
  os.exit(1)
end

if matched.closing ~= '),' then
  io.stderr:write(
    string.format("FAIL: expected closing '),', got '%s' (wrong rule matched when when() is false)\n", matched.closing)
  )
  os.exit(1)
end

print('PASS: rule_backspace_when_test')
