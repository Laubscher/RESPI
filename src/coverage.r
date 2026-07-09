#!/usr/bin/env Rscript

suppressPackageStartupMessages({
  library(readr)
  library(ggplot2)
})

args <- commandArgs(trailingOnly = TRUE)

if (length(args) < 3) {
  stop("Usage: coverage.r <combined_coverage.tsv> <output.pdf> <sample_name>")
}

input_file <- args[1]
output_file <- args[2]
sample_name <- args[3]

cov <- read_tsv(
  input_file,
  show_col_types = FALSE,
  col_types = cols(
    Segment = col_character(),
    Accession = col_character(),
    Genome_positions = col_double(),
    Depth = col_double(),
    Segment_length = col_double()
  )
)

segment_order <- c("PB2", "PB1", "PA", "HA", "NP", "NA", "M", "NS")

cov$Segment <- factor(
  cov$Segment,
  levels = segment_order
)

# One row per segment, used to keep all panels on the same nucleotide scale
# even when the terminal positions have zero coverage.
limits_data <- unique(
  cov[c("Segment", "Segment_length")]
)

limits_start <- limits_data
limits_start$Genome_positions <- 0

limits_end <- limits_data
limits_end$Genome_positions <- limits_end$Segment_length

max_length <- max(cov$Segment_length, na.rm = TRUE)

p <- ggplot(
  cov,
  aes(
    x = Genome_positions,
    y = Depth,
    group = Segment
  )
) +
  geom_blank(
    data = limits_start,
    aes(
      x = Genome_positions,
      y = 0
    ),
    inherit.aes = FALSE
  ) +
  geom_blank(
    data = limits_end,
    aes(
      x = Genome_positions,
      y = 0
    ),
    inherit.aes = FALSE
  ) +
  geom_area(
    alpha = 0.25
  ) +
  geom_step(
    linewidth = 0.25
  ) +
  geom_hline(
    yintercept = 10,
    linetype = "dashed",
    linewidth = 0.3
  ) +
  facet_grid(
    rows = vars(Segment),
    scales = "free_y",
    switch = "y"
  ) +
  scale_x_continuous(
    limits = c(0, max_length),
    expand = expansion(mult = c(0, 0.01)),
    breaks = pretty(c(0, max_length), n = 6)
  ) +
  scale_y_continuous(
    labels = scales::label_number(
      big.mark = "'",
      accuracy = 1
    ),
    expand = expansion(mult = c(0, 0.08))
  ) +
  labs(
    x = "Genome position (nt)",
    y = "Depth",
    title = paste(sample_name, "genome coverage")
  ) +
  theme_bw(base_size = 9) +
  theme(
    panel.grid.minor = element_blank(),
    strip.placement = "outside",
    strip.background = element_blank(),
    strip.text.y.left = element_text(
      angle = 0,
      face = "bold"
    ),
    panel.spacing.y = unit(0.12, "lines"),
    plot.title = element_text(
      face = "bold",
      hjust = 0.5
    )
  )

ggsave(
  filename = output_file,
  plot = p,
  width = 11.7,
  height = 8.3,
  units = "in"
)
