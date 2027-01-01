--!strict
-- Finds the words of another language for a line of English. Every line on the screen starts as English in the code, and that
-- line is its own key. "Chapter {number}: {name}" stands for every line of that form, and what is filled in is looked up too.

local WordRules = {}

type Form = { pattern: string, names: { string }, to: string, size: number }
export type Book = { exact: { [string]: string }, forms: { Form } }

local DEEP = 4 -- a line in a line in a line

-- How the kit puts lines together. Here only the parts have words of their own.
local FIRST = { '{a}\n<font size="14">{b}</font>', '{a}\n<font size="15">{b}</font>' } -- two lines: never cut across them
local LAST = { "[{a}]", "{a}: {b}", "{a}. {b}", "{a}, {b}" }

local function form(from: string, to: string): Form
	local names: { string } = {}
	local size = #string.gsub(from, "{%w+}", "")
	local pattern = string.gsub(from, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	pattern = string.gsub(pattern, "{(%w+)}", function(name)
		table.insert(names, name)
		return "(.-)"
	end)
	return { pattern = `^{pattern}$`, names = names, to = to, size = size }
end

-- Later lists win, so a game may change a line of the kit.
function WordRules.book(lists: { { [string]: string } }): Book
	local exact: { [string]: string } = {}
	for _, list in lists do
		for from, to in list do
			exact[from] = to
		end
	end
	local forms: { Form } = {}
	for from, to in exact do
		if string.find(from, "{%w+}") then
			table.insert(forms, form(from, to))
		end
	end
	table.sort(forms, function(a: Form, b: Form): boolean -- the one that says most goes first
		return if a.size == b.size then a.pattern < b.pattern else a.size > b.size
	end)
	for i, joined in FIRST do
		table.insert(forms, i, form(joined, joined))
	end
	for _, joined in LAST do
		table.insert(forms, form(joined, joined))
	end
	return { exact = exact, forms = forms }
end

-- Answers the line in the other language, and whether it was found. What is not found stays as it is: a name, a number.
function WordRules.find(book: Book, text: string, depth: number?): (string, boolean)
	local exact = book.exact[text]
	if exact then
		return exact, true
	end
	local deep = depth or 0
	if deep >= DEEP or not string.find(text, "%a") then
		return text, false
	end
	local sign, rest = string.match(text, "^([\128-\255]+%s+)(.+)$") -- a mark or a picture in front
	if sign and rest then
		local words, known = WordRules.find(book, rest, deep + 1)
		return sign .. words, known
	end
	for _, each in book.forms do
		local parts = { string.match(text, each.pattern) }
		if #parts > 0 then
			local values: { [string]: string } = {}
			local found = each.pattern ~= form(each.to, "").pattern -- a form with words of its own is found already
			for i, name in each.names do
				local value, known = WordRules.find(book, parts[i] :: string, deep + 1)
				values[name] = value
				found = found or known
			end
			if found then
				return (string.gsub(each.to, "{(%w+)}", values)), true
			end
		end
	end
	return text, false
end

return WordRules
