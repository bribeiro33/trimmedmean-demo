# Trimmedmean Package Overview
Repo: github.com/bribeiro33/trimmedmean

This Go package provides a function for computing a trimmed mean: the arithmetic mean of a dataset after removing a proportion of the smallest and largest observations.
It supports both symmetric and asymmetric trimming proportions.

Test files require:
Go 1.25+ and R 4.2.2

## Installation and Use
1. Set up go and get the package
   ```console
   go mod init project-name
   go get github.com/bribeiro33/trimmedmean
   ```

2. Run the example go file
   ```console
   go run main.go
   ```
   or
   ```console
   go run main.go -write -n 1000000 -log benchmark_go.csv
   ```
| Flag     | Description                                       | Default          |
| -------- | ------------------------------------------------- | ---------------- |
| `-n`     | Number of samples                                 | 100              |
| `-log`   | CSV file to log results                           | benchmark_go.csv |
| `-write` | Write generated data to data.R for R validation | false            |

3. Run the R file for comparison
```console
Rscript trimmedmean_validation.R "" 0.05 100000 benchmark_r.csv
```
| Position | Description                    | Default                |
| -------- | ------------------------------ | ---------------       |
| 1        | Input file (data.R) or blank | "", random generation |
| 2        | Trim proportion                | 0.05                  |
| 3        | Sample size                    | 100                   |
| 4        | Log file                       | benchmark_r.csv       |

4. Compare both languages with the benchmark script
```console
chmod +x benchmark.sh
./benchmark.sh
```
* Builds Go binary (trimmedmean_go)
* Runs both Go and R programs for increasing n values
* Logs results to benchmark_go.csv and benchmark_r.csv
* Combines them into benchmark_comparison.csv
* Prints average runtimes and memory
* Generates plots via plot_benchmarks.R

5. Plot benchmark_comparison.csv
```console
Rscript plot_benchmarks.R benchmark_comparison.csv
```

## Comparison
The Go implementation is correct, matching R within floating-point precision and scales linearly.

The R version is faster and much more space efficient as its functions are optimizes C-level loops and the Go version uses slices which ends up clogging storage with slices and doesn't leverage goroutines (parallel sorting) to take advantage of the language. 

## Example Use
```Go
package main

import (
	"fmt"
	"log"

	"github.com/bribeiro33/trimmedmean"
)

func main() {
	data := []float64{1, 2, 3, 4, 5, 100}

	// Symmetric 10% trimming (removes 10% lowest and 10% highest)
	tmean, err := trimmedmean.TrimmedMean(data, 0.1)
	if err != nil {
		log.Fatal(err)
	}
	fmt.Printf("Symmetric 10%% trimmed mean: %.2f\n", tmean)

	// Asymmetric trimming (remove 5% from low, 20% from high)
	tmean2, err := trimmedmean.TrimmedMean(data, 0.05, 0.2)
	if err != nil {
		log.Fatal(err)
	}
	fmt.Printf("Asymmetric trimmed mean: %.2f\n", tmean2)
}

```
