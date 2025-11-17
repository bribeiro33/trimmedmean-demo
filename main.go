package main

import (
	"encoding/csv"
	"flag"
	"fmt"
	"log"
	"math/rand"
	"os"
	"runtime"
	"strings"
	"time"

	"github.com/bribeiro33/trimmedmean"
	"github.com/seehuhn/mt19937"
)

func main() {
	// flag for writing out data
	writeFlag := flag.Bool("write", false, "Write generated data to data.R file")
	nFlag := flag.Int("n", 100, "Number of random ints and floats to generate")
	logFlag := flag.String("log", "benchmark_go.csv", "CSV file to log benchmark results")
	flag.Parse()
	n := *nFlag
	logFile := *logFlag

	if n <= 0 {
		fmt.Fprintln(os.Stderr, "Error: number of samples (-n) must be positive.")
		os.Exit(1)
	}

	// generate 100 random ints and floats
	mt := mt19937.New()
	mt.Seed(33)
	r := rand.New(mt)

	ints := make([]int, n)
	for i := range ints {
		ints[i] = r.Intn(1000) + 1
	}

	floats := make([]float64, n)
	for i := range floats {
		floats[i] = r.Float64() * 1000
	}

	// convert int slice to float64 slice
	intsAsFloats := trimmedmean.ToFloat64(ints)

	// start performance check
	start := time.Now()
	var memStart, memEnd runtime.MemStats
	runtime.ReadMemStats(&memStart)

	// calculate trimmed means (5% each side)
	intTrimmed, err1 := trimmedmean.TrimmedMean(intsAsFloats, 0.05)
	floatTrimmed, err2 := trimmedmean.TrimmedMean(floats, 0.05)

	if err := firstError(err1, err2); err != nil {
		fmt.Fprintf(os.Stderr, "Trimmed mean calculation failed: %v\n", err)
		os.Exit(1)
	}

	// calculate untrimmed means for comparison
	intAvg := simpleMean(intsAsFloats)
	floatAvg := simpleMean(floats)

	// end performance check
	elapsed := time.Since(start)
	runtime.ReadMemStats(&memEnd)
	memUsed := float64(memEnd.Alloc-memStart.Alloc) / 1024 / 1024

	// write data to R file
	if *writeFlag {
		if err := writeRFile("data.R", ints, floats); err != nil {
			fmt.Fprintf(os.Stderr, "Failed to write R data file: %v\n", err)
			os.Exit(1)
		}
	}

	// print all results
	fmt.Println("==== TRIMMED MEAN VALIDATION ====")
	fmt.Printf("Integers (n=%d)\n", len(ints))
	fmt.Printf("  Arithmetic mean: %.4f\n", intAvg)
	fmt.Printf("  Trimmed mean (5%%): %.4f\n\n", intTrimmed)

	fmt.Printf("Floats (n=%d)\n", len(floats))
	fmt.Printf("  Arithmetic mean: %.4f\n", floatAvg)
	fmt.Printf("  Trimmed mean (5%%): %.4f\n", floatTrimmed)

	fmt.Printf("\nTime elapsed: %.6f sec\n", elapsed.Seconds())
	fmt.Printf("Memory used: %.6f MB\n", memUsed)

	if *writeFlag {
		fmt.Println("\nTo verify in R, run:")
		fmt.Println("  Rscript trimmedmean_validation.R data.R")
	}
	if err := appendToCSV(logFile, []string{
		fmt.Sprintf("%d", n),
		fmt.Sprintf("%.6f", elapsed.Seconds()),
		fmt.Sprintf("%.6f", memUsed),
	}); err != nil {
		log.Printf("Could not append to log file %q: %v", logFile, err)
	}

}

func simpleMean(data []float64) float64 {
	sum := 0.0
	for _, v := range data {
		sum += v
	}
	return sum / float64(len(data))
}

func writeRFile(path string, ints []int, floats []float64) error {
	file, err := os.Create(path)
	if err != nil {
		return fmt.Errorf("creating file: %w", err)
	}
	defer file.Close()

	intStr := strings.Trim(strings.Replace(fmt.Sprint(ints), " ", ", ", -1), "[]")
	floatStr := strings.Trim(strings.Replace(fmt.Sprint(floats), " ", ", ", -1), "[]")

	if _, err := fmt.Fprintf(file, "ints <- c(%s)\n", intStr); err != nil {
		return fmt.Errorf("writing ints: %w", err)
	}
	if _, err := fmt.Fprintf(file, "floats <- c(%s)\n", floatStr); err != nil {
		return fmt.Errorf("writing floats: %w", err)
	}
	return nil
}

func appendToCSV(filename string, row []string) error {
	header := []string{"n", "time_sec", "mem_mb"}
	fileExists := fileExists(filename)

	f, err := os.OpenFile(filename, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0644)
	if err != nil {
		return fmt.Errorf("opening log file: %w", err)
	}
	defer f.Close()

	writer := csv.NewWriter(f)
	defer writer.Flush()

	if !fileExists {
		if err := writer.Write(header); err != nil {
			return fmt.Errorf("writing CSV header: %w", err)
		}
	}

	if err := writer.Write(row); err != nil {
		return fmt.Errorf("writing CSV row: %w", err)
	}

	return writer.Error()
}

func fileExists(path string) bool {
	_, err := os.Stat(path)
	return err == nil
}

func firstError(errs ...error) error {
	for _, err := range errs {
		if err != nil {
			return err
		}
	}
	return nil
}
