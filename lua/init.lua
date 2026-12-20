local M = {}

-- Configuration
M.config = {
	preserve_acronyms = true,
	preserve_I = true,
}

-- Determine whether a word is an acronym.
local function is_acronym(word)
	return #word > 1 and word:match("^%u+$") ~= nil
end

-- Change the first character of a word.
local function change_first_letter(word, direction)
	local first = word:sub(1, 1)
	local rest = word:sub(2)

	if direction == "upper" then
		return first:upper() .. rest
	elseif direction == "lower" then
		return first:lower() .. rest
	end

	return word
end

local function capitalize_word(word, direction)
	-- Always preserve the standalone pronoun I.
	if word == "i" or word == "I" then
		return "I"
	end

	if M.config.preserve_acronyms and is_acronym(word) then
		return word
	end

	return change_first_letter(word, direction)
end

-- Determine capitalization of the first word
-- based on the text immediately before the selection.
local function first_word_direction(previous)
	local last = previous:match("(%S)%s*$")

	if not last then
		return "upper"
	end

	if last == "." or last == "?" or last == "!" then
		return "upper"
	end

	return "lower"
end

-- Transform selected text.
local function transform(text, previous)
	-- A blank line indicates a new paragraph.
	local direction

	if previous:match("%s\n%s*$") then
		direction = "upper"
	else
		direction = first_word_direction(previous)
	end

	local first_word_done = false

	-- Correct the first word of the selection.
	text = text:gsub("[%a][%w_'-]*", function(word)
		if not first_word_done then
			first_word_done = true
			return capitalize_word(word, direction)
		end

		return capitalize_word(word, "none")
	end)

	-- Capitalize beginnings of subsequent sentences.
	text = text:gsub("([%.%!%?]['\")%]%}]*%s+)([%a])", function(punctuation, letter)
		return punctuation .. letter:upper()
	end)

	return text
end

-- Main function: fix capitalization in visual selection.
function M.fix_capitalization()
	local buf = vim.api.nvim_get_current_buf()

	local start = vim.api.nvim_buf_get_mark(buf, "<")
	local finish = vim.api.nvim_buf_get_mark(buf, ">")

	if start[1] == 0 or finish[1] == 0 then
		vim.notify("No visual selection found", vim.log.levels.WARN)
		return
	end

	-- Normalize selection direction.
	if start[1] > finish[1] or (start[1] == finish[1] and start[2] > finish[2]) then
		start, finish = finish, start
	end

	local mode = vim.fn.visualmode()

	local start_row = start[1] - 1
	local start_col = start[2]
	local end_row = finish[1] - 1
	local end_col = finish[2] + 1

	-- Linewise selection.
	if mode == "V" then
		start_col = 0
		local lines = vim.api.nvim_buf_get_lines(buf, end_row, end_row + 1, false)
		end_col = #(lines[1] or "")
	end

	-- Retrieve selected text.
	local selected = vim.api.nvim_buf_get_text(buf, start_row, start_col, end_row, end_col, {})

	if #selected == 0 then
		return
	end

	-- Retrieve context before selection.
	local previous_lines = vim.api.nvim_buf_get_text(buf, 0, 0, start_row, start_col, {})

	local previous = table.concat(previous_lines, "\n")

	local original = table.concat(selected, "\n")
	local result = transform(original, previous)

	-- Replace selection.
	vim.api.nvim_buf_set_text(buf, start_row, start_col, end_row, end_col, vim.split(result, "\n", { plain = true }))

	vim.notify("Capitalization corrected")
end

return M
