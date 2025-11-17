args <- commandArgs(trailingOnly = TRUE)
input_file <- ifelse(length(args) >= 1, args[1], "benchmark_comparison.csv")

if (!file.exists(input_file)) {
    stop(paste("File not found:", input_file))
}

library(ggplot2)
library(readr)
library(dplyr)

df <- read_csv(input_file, show_col_types = FALSE)

df$n <- as.numeric(df$n)

# exec time
p1 <- ggplot(df, aes(x = n, y = time_sec, color = language)) +
    geom_line() +
    geom_point() +
    scale_x_log10(breaks = unique(df$n)) +
    scale_y_log10() +
    theme_minimal(base_size = 14) +
    labs(
    title = "Execution Time vs Sample Size",
    x = "Sample Size (n, log scale)",
    y = "Time (seconds, log scale)",
    color = "Language"
)

# mem usage 
p2 <- ggplot(df, aes(x = n, y = mem_mb, color = language)) +
    geom_line() +
    geom_point() +
    scale_x_log10(breaks = unique(df$n)) +
    theme_minimal(base_size = 14) +
    labs(
    title = "Memory Usage vs Sample Size",
    x = "Sample Size (n, log scale)",
    y = "Memory (MB)",
    color = "Language"
)

print(p1)
print(p2)

ggsave("benchmark_time_plot.png", p1, width = 7, height = 5, dpi = 300)
ggsave("benchmark_memory_plot.png", p2, width = 7, height = 5, dpi = 300)

cat("Saved plots: benchmark_time_plot.png, benchmark_memory_plot.png\n")
