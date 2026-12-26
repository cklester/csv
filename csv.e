-- Reads and writes CSV, the format that spreadsheets export. See README.md.
--
-- A table is a list of rows, and a row a list of fields. Every field that is read is
-- text, also if it looks like a number: a postcode such as 01234 stays as it is.
namespace csv

include std/convert.e
include std/data.e as data
include std/io.e
include std/search.e
include std/sequence.e

-- The rows in a text. sep is what stands between fields: ',', ';' or '\t', for example.
--
-- Lines can end with \n, \r\n or \r. Empty lines are left out. A field in quotes can
-- have separators and line ends in it, and "" for a quote. If its last quote is
-- missing, it goes on to the end of the text.
public function parse(sequence s, integer sep = ',')
	sequence rows = {}, row = {}
	integer p = 1, n = length(s)
	if n and s[1] = #FEFF then
		p = 2 -- the mark that some programs put at the start of a file
	end if
	integer line = p -- where this row starts
	while p <= n do
		sequence field = ""
		if s[p] = '"' then
			p += 1
			while 1 do
				integer quote = find('"', s, p)
				if quote = 0 then
					field &= s[p..n]
					p = n + 1
					exit
				end if
				field &= s[p..quote-1]
				p = quote + 1
				if p > n or s[p] != '"' then
					exit
				end if
				field &= '"'
				p += 1
			end while
		end if
		integer first = p
		while p <= n and s[p] != sep and s[p] != '\n' and s[p] != '\r' do
			p += 1
		end while
		if p > first then
			field &= s[first..p-1]
		end if

		if p <= n and s[p] = sep then
			row = append(row, field)
			p += 1
			if p > n then
				row = append(row, "") -- the text ends with a separator
			end if
		else
			if p > line then
				row = append(row, field)
				rows = append(rows, row)
				row = {}
			end if
			if p < n and s[p] = '\r' and s[p+1] = '\n' then
				p += 1
			end if
			p += 1
			line = p
		end if
	end while
	if length(row) then
		rows = append(rows, row)
	end if
	return rows
end function

-- The rows as maps. The first row has the names of the columns, which are the keys.
--
-- A row that is too short has "" for the rest. Fields without a column are left out. If
-- two columns have the same name, the last one counts.
public function parse_maps(sequence s, integer sep = ',')
	return to_maps(parse(s, sep))
end function

function to_maps(sequence rows)
	sequence result = {}
	for i = 2 to length(rows) do
		map m = {=>}
		for c, name in rows[1] do
			if c <= length(rows[i]) then
				m[name] = rows[i][c]
			else
				m[name] = ""
			end if
		end for
		result = append(result, m)
	end for
	return result
end function

-- A table as text. Numbers can be fields too. What needs quotes gets them.
public function text(sequence rows, integer sep = ',')
	sequence lines = {}
	for row in rows do
		sequence line = ""
		for i, field in row do
			if i > 1 then
				line &= sep
			end if
			line &= quoted(field, sep)
		end for
		if length(line) = 0 and length(row) then
			line = `""` -- or it would be an empty line, which is no row
		end if
		lines = append(lines, line & "\n")
	end for
	return join(lines, "")
end function

-- A list of maps as text, with the names of the columns first. The columns are the keys
-- of all the maps, in the order in which they first appear, or those that you name.
public function text_maps(sequence maps, sequence columns = {}, integer sep = ',')
	if length(columns) = 0 then
		map seen = {=>}
		for m in maps do
			for key => value in m do
				seen[key] = 1
			end for
		end for
		columns = data:keys(seen)
	end if
	sequence rows = {columns}
	for m in maps do
		sequence row = {}
		for name in columns do
			row = append(row, data:get(m, name, ""))
		end for
		rows = append(rows, row)
	end for
	return text(rows, sep)
end function

function quoted(object field, integer sep)
	if integer(field) then
		return sprintf("%d", field)
	elsif atom(field) then
		sequence short = sprintf("%.15g", field)
		object back = to_number(short)
		if equal(back, field) then
			return short
		end if
		return sprintf("%.17g", field)
	end if
	for c in field do
		if c = sep or c = '"' or c = '\n' or c = '\r' then
			return `"` & match_replace(`"`, field, `""`) & `"`
		end if
	end for
	if length(field) and field[1] = #FEFF then
		return `"` & field & `"`
	end if
	return field
end function

-- The rows in a file (UTF-8), or -1 if it cannot be read
public function read(sequence name, integer sep = ',')
	object s = read_file(name, TEXT_MODE)
	if atom(s) then
		return -1
	end if
	return parse(s, sep)
end function

-- The rows in a file as maps, or -1 if it cannot be read
public function read_maps(sequence name, integer sep = ',')
	object rows = read(name, sep)
	if atom(rows) then
		return -1
	end if
	return to_maps(rows)
end function

-- Writes a table to a file (UTF-8). Returns 1, or 0 if that did not work.
public function write(sequence name, sequence rows, integer sep = ',')
	return write_file(name, text(rows, sep), TEXT_MODE) = 1
end function

-- Writes a list of maps to a file, with the names of the columns first
public function write_maps(sequence name, sequence maps, sequence columns = {}, integer sep = ',')
	return write_file(name, text_maps(maps, columns, sep), TEXT_MODE) = 1
end function
