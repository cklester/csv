# csv

Reads and writes CSV, the format that spreadsheets export. It is a package for
[Neuphoria](https://github.com/cklester/neuphoria).

```sh
neupkg add cklester/csv
```

`neupkg` comes with Neuphoria from the first release after 1.0.0-alpha.2.

```euphoria
include csv/csv.e

for person in csv:parse_maps("name,age\nAnn,31\nBo,27\n") do
    printf(1, "%s is %s\n", {person["name"], person["age"]})
end for

csv:write("prices.csv", {{"item", "price"}, {"tea, green", 2.5}})
```

| Function | What it does |
|---|---|
| `parse(text)` | gives the rows, each a list of fields |
| `parse_maps(text)` | gives the rows as maps; the first row has the keys |
| `read(file)`, `read_maps(file)` | the same for a file, or -1 if it cannot be read |
| `text(rows)` | makes text from rows |
| `text_maps(maps, columns)` | makes text from maps. Without `columns`, all their keys are columns |
| `write(file, rows)`, `write_maps(file, maps, columns)` | the same to a file; 1 if it worked, or else 0 |

- All of them take a separator as the last argument: `csv:read("prices.csv", ';')`.
- Fields that are read are always text, so `01234` keeps its zero. Use `to_number()` of
  `std/convert.e` for numbers. Fields that are written can be text or numbers.
- Quotes, and separators, quotes and line ends inside them, work both ways.
- Files are UTF-8. Empty lines are left out.
- If the last quote of a field is missing, the field goes on to the end of the text.

See it in use: [view_csv](https://github.com/cklester/view_csv) shows a CSV file as a table in the
terminal.

To run the tests: `neu tests/t_csv.neu`

MIT licence.
