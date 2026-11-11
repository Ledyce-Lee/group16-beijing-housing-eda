"""Copy the workbook's transaction cells to UTF-8 CSV for Stata/SE 16.

Stata 16 limits XLSX imports to 40 MB. This adapter preserves the source
column positions and cell text. All sample rules are implemented in Stata.
"""
import argparse
import csv
from pathlib import Path
from zipfile import ZipFile
from lxml import etree

NS = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"
COLUMNS = (
    "division_code province city recorded_year district business community listing_date "
    "trade_date total_price asking_price dom price_changes viewings followers views "
    "layout floor gross_area layout_type net_area building_type orientation built "
    "renovation structure heating ladder tenure elevator ownership usage "
    "holding_period title_holder longitude latitude"
).split()


def release(element):
    element.clear()
    while element.getprevious() is not None:
        del element.getparent()[0]


def column_number(address):
    number = 0
    for character in address:
        if character.isdigit():
            break
        number = 26 * number + ord(character) - ord("A") + 1
    return number - 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    interim = args.output.with_suffix(".partial")
    with ZipFile(args.source) as book, book.open("xl/sharedStrings.xml") as stream:
        shared = []
        for _, element in etree.iterparse(stream, events=("end",), tag=NS + "si"):
            shared.append("".join(t.text or "" for t in element.iter(NS + "t")))
            release(element)
        with book.open("xl/worksheets/sheet1.xml") as sheet:
            with interim.open("w", newline="", encoding="utf-8") as out:
                writer = csv.writer(out)
                writer.writerow(["source_row", *COLUMNS])
                for _, row in etree.iterparse(sheet, events=("end",), tag=NS + "row"):
                    position = int(row.get("r"))
                    values = [""] * len(COLUMNS)
                    for cell in row.iterchildren(NS + "c"):
                        index = column_number(cell.get("r"))
                        if index >= len(values):
                            continue
                        value = cell.findtext(NS + "v", default="")
                        if cell.get("t") == "s" and value:
                            value = shared[int(value)]
                        if cell.get("t") == "inlineStr":
                            value = "".join(t.text or "" for t in cell.iter(NS + "t"))
                        values[index] = value
                    if position == 1:
                        assert values[8:10] == ["成交日期", "成交价（万）"]
                    elif any(values):
                        writer.writerow([position, *values])
                    release(row)
    interim.replace(args.output)


if __name__ == "__main__":
    main()
