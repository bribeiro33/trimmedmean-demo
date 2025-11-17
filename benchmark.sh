#!/bin/bash
set -e

# config
GO_BIN="./trimmedmean_go"
R_SCRIPT="trimmedmean_validation.R"
GO_CSV="benchmark_go.csv"
R_CSV="benchmark_r.csv"
MERGED_CSV="benchmark_comparison.csv"
SAMPLES=(1000 10000 100000 1000000 10000000)

# build Go binary
if [ ! -f "$GO_BIN" ] || [ "$GO_SRC" -nt "$GO_BIN" ]; then
    echo "Building Go binary..."
    go build -o "$GO_BIN" "$GO_SRC"
fi

# clear and initialize csvs
echo "n,time_sec,mem_mb" > "$GO_CSV"
echo "n,time_sec,mem_mb" > "$R_CSV"

echo "=============================================="
echo "Benchmarks"
echo "=============================================="

# loop through sample sizes
for n in "${SAMPLES[@]}"; do
    echo "▶Benchmarking n=$n"

    # run Go
    "$GO_BIN" -n "$n"

    # run R
    Rscript "$R_SCRIPT" "" 0.05 "$n"

    # get last line of each for summary
    go_line=$(tail -n 1 "$GO_CSV")
    r_line=$(tail -n 1 "$R_CSV")

    echo "Go($n): $go_line"
    echo "R($n): $r_line"
    echo "----------------------------------------------"
done

# combine into 1 csv
echo "n,language,time_sec,mem_mb" > "$MERGED_CSV"
awk 'NR>1{print $0",Go"}' "$GO_CSV" | awk -F, '{print $1",Go,"$2","$3}' >> "$MERGED_CSV"
awk 'NR>1{print $0",R"}' "$R_CSV" | awk -F, '{print $1",R,"$2","$3}' >> "$MERGED_CSV"

echo "=============================================="
echo "Benchmarks complete"
echo "Go results: $GO_CSV"
echo "R results:  $R_CSV"
echo "Merged file: $MERGED_CSV"
echo "=============================================="

# summary
echo
echo "Average times (seconds):"
awk -F, 'NR>1{t[$2]+=$3; c[$2]++} END{for (k in t) printf "%s: %.4f s\n", k, t[k]/c[k]}' "$MERGED_CSV"

echo
echo "Average memory (MB):"
awk -F, 'NR>1{m[$2]+=$4; c[$2]++} END{for (k in m) printf "%s: %.2f MB\n", k, m[k]/c[k]}' "$MERGED_CSV"
