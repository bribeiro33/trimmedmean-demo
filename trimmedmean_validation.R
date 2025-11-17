# Usage examples:
#     Rscript trimmedmean_validation.R
#     Rscript trimmedmean_validation.R data.R
#     Rscript trimmedmean_validation.R data.R 0.1
#     Rscript trimmedmean_validation.R "" 0.05 100000
#     Rscript trimmedmean_validation.R data.R 0.05 1000 benchmark_r.csv

# defaults
input_file <- ""     
trim_prop <- 0.05     # trimming proportion
n <- 100              # num of rand int/floats
log_file <- "benchmark_r.csv"
seed_val <- 33        # for reproducible Mersenne Twister RNG


args <- commandArgs(trailingOnly = TRUE)

if (length(args) >= 1 && args[1] != "") input_file <- args[1]
if (length(args) >= 2 && args[2] != "") trim_prop <- as.numeric(args[2])
if (length(args) >= 3 && args[3] != "") n <- as.numeric(args[3])
if (length(args) >= 4 && args[4] != "") log_file <- args[4]

cat(sprintf("Input: %s | Trim=%.2f | n=%d | Log file: %s\n",
            ifelse(input_file == "", "(none)", input_file),
            trim_prop, n, log_file))

# read external file if it exists
# expects: ints <- c(...) floats <- c(...)
if (file.exists(input_file)) {
    cat("Reading input vectors from", input_file, "\n")
    source(input_file)
} else {
    cat("No input file found. Generating random data using Mersenne Twister seed =", seed_val, "\n")
    RNGkind(kind = "Mersenne-Twister", normal.kind = "Inversion")
    set.seed(seed_val)

    # generate 100 random integers (1–1000)
    ints <- sample(1:1000, n, replace = TRUE)

    # generate 100 random floats (0–1000)
    floats <- runif(n, min = 0, max = 1000)
}

if (!requireNamespace("peakRAM", quietly = TRUE)) {
    install.packages("peakRAM", repos = "https://cloud.r-project.org")
}
library(peakRAM)

mem_result <- peakRAM({
    int_mean <- mean(ints)
    float_mean <- mean(floats)
    int_trimmed <- mean(ints, trim = trim_prop)
    float_trimmed <- mean(floats, trim = trim_prop)
})

elapsed <- mem_result$Elapsed_Time_sec
mem_used <- mem_result$Peak_RAM_Used_MiB

sysname <- Sys.info()[["sysname"]]
if (sysname %in% c("Darwin", "Linux")) {
    mem_used <- mem_used / (1024^2)
    }

# ---- Print results ----
cat("==== TRIMMED MEAN VALIDATION ====\n")

cat(sprintf("Integers (n=%d)\n", length(ints)))
cat(sprintf("  Arithmetic mean: %.4f\n", int_mean))
cat(sprintf("  Trimmed mean (%.0f%%): %.4f\n\n", trim_prop * 100, int_trimmed))

cat(sprintf("Floats (n=%d)\n", length(floats)))
cat(sprintf("  Arithmetic mean: %.4f\n", float_mean))
cat(sprintf("  Trimmed mean (%.0f%%): %.4f\n\n", trim_prop * 100, float_trimmed))

cat(sprintf("Time elapsed: %.6f sec\n", elapsed))
cat(sprintf("Memory used: %.6f MB\n", mem_used))

if (!file.exists(log_file)) {
    write.table(data.frame(n=n, time_sec=elapsed, mem_mb=mem_used),
        log_file, sep=",", row.names=FALSE, col.names=TRUE)
} else {
    write.table(data.frame(n=n, time_sec=elapsed, mem_mb=mem_used),
        log_file, sep=",", row.names=FALSE, col.names=FALSE, append=TRUE)
}

