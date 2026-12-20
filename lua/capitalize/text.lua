local M = {}

-- Tokens may start with a digit so reserved terms such as 3D, 4K, and 2nd
-- can be matched as whole words. Pure numbers are harmless no-ops.
local WORD = "[%w][%w'%-]*"

local ABBREVIATIONS = {
  cf = true,
  ["e.g"] = true,
  dr = true,
  etc = true,
  ["i.e"] = true,
  jr = true,
  mr = true,
  mrs = true,
  ms = true,
  mt = true,
  prof = true,
  sr = true,
  st = true,
  vs = true,
}

-- Abbreviations that behave like titles: preserve the abbreviation and treat
-- the following word as part of the name for this phase.
local TITLES = {
  dr = "Dr",
  jr = "Jr",
  mr = "Mr",
  mrs = "Mrs",
  ms = "Ms",
  mt = "Mt",
  prof = "Prof",
  sr = "Sr",
  st = "St",
}

local function is_abbreviation_token(token)
  return token ~= nil and ABBREVIATIONS[token:lower()] == true
end

local function token_before(text, absolute_position)
  local before = text:sub(1, absolute_position - 1)
  return before:match("([%a][%a%.]*)$")
end

local function strip_trailing_closers(value)
  local index = #value
  while index > 0 do
    local char = value:sub(index, index)
    if char == "'" or char == '"' or char == ")" or char == "]" or char == "}" then
      index = index - 1
    else
      break
    end
  end
  return value:sub(1, index)
end

local function skip_closers(value, index)
  while index <= #value do
    local char = value:sub(index, index)
    if char == "'" or char == '"' or char == ")" or char == "]" or char == "}" then
      index = index + 1
    else
      break
    end
  end
  return index
end

local function segment_starts_sentence(segment, absolute_offset, text)
  if segment:match("\n[ \t\r]*\n") then
    return true
  end

  local position = 1
  while position <= #segment do
    local start_index, end_index = segment:find("[%.%!%?]+", position)
    if not start_index then
      break
    end

    local after_punctuation = skip_closers(segment, end_index + 1)
    local next_char = segment:sub(after_punctuation, after_punctuation)
    if next_char ~= "" and next_char:match("%s") then
      local run = segment:sub(start_index, end_index)
      local is_simple_period = run == "."
      local abbreviation = is_simple_period
        and is_abbreviation_token(token_before(text, absolute_offset + start_index - 1))

      if not abbreviation then
        return true
      end
    end

    position = end_index + 1
  end

  return false
end

local function context_starts_sentence(previous)
  previous = previous or ""

  if previous:match("\n[ \t\r]*\n%s*$") then
    return true
  end

  local trimmed = strip_trailing_closers(previous:gsub("%s+$", ""))
  if trimmed == "" then
    return true
  end

  local last = trimmed:sub(-1)
  if last == "." or last == "!" or last == "?" then
    if last == "." then
      local token = trimmed:sub(1, #trimmed - 1):match("([%a][%a%.]*)$")
      if is_abbreviation_token(token) then
        return false
      end
    end
    return true
  end

  return false
end

local function title_case(word)
  return word:sub(1, 1):upper() .. word:sub(2):lower()
end

local function protected_form(word)
  local lower_word = word:lower()

  local title = TITLES[lower_word]
  if title then
    return title, true
  end

  if lower_word == "i" then
    return "I", false
  end

  if lower_word:match("^i'") then
    return "I" .. word:sub(2):lower(), false
  end

  local core = word:match("^([%a]+)'s$") or word
  if #core >= 2 and core:match("^%u+$") then
    return word, false
  end

  return nil
end

local function split_words(value)
  local words = {}
  for word in value:gmatch("%S+") do
    table.insert(words, word)
  end
  return words
end

local function prepare_entries(entries)
  local prepared = {}
  for _, entry in ipairs(entries or {}) do
    if type(entry) == "string" then
      local words = split_words(entry)
      if #words > 0 then
        table.insert(prepared, {
          words = words,
          key = table.concat(words, " "):lower(),
        })
      end
    end
  end

  table.sort(prepared, function(a, b)
    if #a.words == #b.words then
      return a.key < b.key
    end
    return #a.words > #b.words
  end)

  return prepared
end

-- Try to match a reserved entry at word_start. Phrase entries may contain only
-- horizontal whitespace between words, so they never cross a line or a
-- sentence boundary. Built-in protections win over allowlist casing.
local function match_reserved(text, position, entries)
  for _, entry in ipairs(entries) do
    local cursor = position
    local replacements = {}
    local separators = {}
    local matched = true

    for index, stored_word in ipairs(entry.words) do
      local word_start, word_end = text:find(WORD, cursor)
      if not word_start or word_start ~= cursor then
        matched = false
        break
      end

      local actual = text:sub(word_start, word_end)
      if actual:lower() ~= stored_word:lower() or protected_form(actual) then
        matched = false
        break
      end

      table.insert(replacements, stored_word)
      cursor = word_end + 1

      if index < #entry.words then
        local next_start = text:find(WORD, cursor)
        if not next_start then
          matched = false
          break
        end

        local separator = text:sub(cursor, next_start - 1)
        if separator == "" or separator:find("[^\t ]") then
          matched = false
          break
        end

        table.insert(separators, separator)
        cursor = next_start
      end
    end

    if matched then
      return replacements, separators, cursor - 1
    end
  end

  return nil
end

function M.transform(text, previous, reserved_entries)
  text = text or ""

  local entries = prepare_entries(reserved_entries)
  local at_sentence_start = context_starts_sentence(previous)
  local protect_next_word = false
  local output = {}
  local position = 1

  while position <= #text do
    local word_start, word_end = text:find(WORD, position)
    if not word_start then
      output[#output + 1] = text:sub(position)
      break
    end

    if word_start > position then
      output[#output + 1] = text:sub(position, word_start - 1)
    end

    local replacements, separators, group_end
    if #entries > 0 then
      replacements, separators, group_end = match_reserved(text, word_start, entries)
    end

    if replacements then
      for index, replacement in ipairs(replacements) do
        output[#output + 1] = replacement
        if separators[index] then
          output[#output + 1] = separators[index]
        end
      end
      protect_next_word = false
      at_sentence_start = false
      position = group_end + 1
    else
      local word = text:sub(word_start, word_end)
      local protected, is_title = protected_form(word)

      if protected then
        output[#output + 1] = protected
      elseif protect_next_word or at_sentence_start then
        output[#output + 1] = title_case(word)
      else
        output[#output + 1] = word:lower()
      end

      if protect_next_word then
        protect_next_word = false
      end
      if is_title then
        protect_next_word = true
      end
      at_sentence_start = false

      position = word_end + 1
    end

    local next_word_start = text:find(WORD, position)
    local segment_end = next_word_start and (next_word_start - 1) or #text
    if position <= segment_end then
      local segment = text:sub(position, segment_end)
      output[#output + 1] = segment
      if segment_starts_sentence(segment, position, text) then
        at_sentence_start = true
      end
    end

    if not next_word_start then
      break
    end
    position = next_word_start
  end

  return table.concat(output)
end

return M
