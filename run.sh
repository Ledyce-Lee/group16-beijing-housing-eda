#!/bin/sh
set -eu
cd "$(dirname "$0")"
usage() {
    printf '%s\n' 'Usage: ./run.sh [subway | full [workbook.xlsx|cells.csv.gz]]'
}
mode=${1:-full}
case "$mode" in
    subway) [ "$#" -le 1 ] || { usage >&2; exit 2; } ;;
    full) [ "$#" -le 2 ] || { usage >&2; exit 2; } ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

stata=${GROUP16_STATA:-}
if [ -z "$stata" ]; then
    for candidate in stata-se stata-mp stata /Applications/Stata/StataSE.app/Contents/MacOS/stata-se; do
        if command -v "$candidate" >/dev/null 2>&1; then
            stata=$(command -v "$candidate")
            break
        fi
    done
fi
if [ -z "$stata" ] || ! command -v "$stata" >/dev/null 2>&1; then
    printf '%s\n' 'Install Stata 16 or newer, or set GROUP16_STATA to its command-line executable.' >&2
    exit 1
fi

python=${GROUP16_PYTHON:-python3}
stage=$(mktemp -d "${TMPDIR:-/tmp}/group16-eda.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
out=output
topics=03_relationships_and_patterns
layout() {
    dest=$1
    mkdir -p "$dest/01_data_overview_quality/data" "$dest/figures" "$dest/logs"
    for section in 01_data_overview_quality 02_descriptive_analysis 04_interpretation_implications \
        "$topics/01_location_and_size" "$topics/02_distance_to_centre" "$topics/03_floor_elevator" \
        "$topics/06_building_age" "$topics/07_subway"; do
        mkdir -p "$dest/$section/results" "$dest/$section/figures"
    done
}
run_stata() {
    log=$1
    marker=$2
    command=$3
    if ! "$stata" -q > "$log" 2>&1 <<STATA
${command}
exit, clear
STATA
    then
        tail -40 "$log" >&2
        exit 1
    fi
    if ! grep -qx "$marker" "$log"; then
        tail -40 "$log" >&2
        printf 'Stata did not complete. See %s\n' "$log" >&2
        exit 1
    fi
}

if [ "$mode" = full ]; then
    "$python" -c 'import lxml, numpy, pandas' || {
        printf '%s\n' 'Install the Python packages in requirements.txt.' >&2
        exit 1
    }
    source=${2:-}
    if [ -z "$source" ]; then
        printf '%s\n' 'Restoring the versioned Mark Data Network workbook.'
        source="$stage/mark.xlsx"
        "$python" 00_reproduction/restore_workbook.py "$source"
    fi
    if [ ! -f "$source" ]; then
        printf 'Input file is missing: %s\n' "$source" >&2
        exit 1
    fi
    case "$source" in
        *.xlsx) "$python" 01_data_overview_quality/code/stage_workbook.py "$source" "$stage/mark.csv" ;;
        *.csv.gz) gzip -dc "$source" > "$stage/mark.csv" ;;
        *) printf '%s\n' 'The main input must be an XLSX workbook or a compressed cell extract.' >&2; exit 2 ;;
    esac
    boundary=data/boundaries/beijing_datav_110000_full.geojson
fi

layout "$out"
gzip -dc data/kaggle/new.csv.gz > "$stage/kaggle.csv"
printf '%s\n' 'Running the Kaggle subway analysis in Stata.'
run_stata "$out/logs/subway.log" GROUP16_SUBWAY_COMPLETE \
    "do \"00_reproduction/run_subway.do\" \"$out\" \"$stage/kaggle.csv\""
if [ "$mode" = full ]; then
    layout "$stage/baseline"
    printf '%s\n' 'Running the main-sample analysis and the 2010 sensitivity check in Stata.'
    run_stata "$out/logs/full.log" GROUP16_FULL_COMPLETE \
        "do \"00_reproduction/run_full.do\" \"$out\" \"$stage/mark.csv\" \"$stage/baseline\""
    "$python" "$topics/02_distance_to_centre/code/prepare_boundaries.py" "$out" "$boundary"
    run_stata "$out/logs/figures.log" GROUP16_FIGURES_COMPLETE \
        "do \"00_reproduction/export_figures.do\" \"$out\" \"$out/figures\" word"
fi
printf '%s\n' 'Complete. See output/figures and the results folders under output/.'
