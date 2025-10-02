################################################################################
# Pensions: Demography vs “Generosity” Wedge — UK vs Japan
# Author: Bhavya Singh
#
# WHAT this does (in plain English)
# - Pulls the old-age dependency ratio from the World Bank (WDI).
# - Parses OECD SOCX (Public old-age spending, % of GDP) from your local file.
# - Aligns both series and computes a “demography-only” counterfactual:
#       counterfactual_spending_t = (base generosity) × (dep_ratio_t)
#   where base generosity = (spending / dependency) in the (nearest) base year.
# - Decomposes the change in spending into:
#       Demography effect + Generosity (policy) effect.
# - Produces clean publication-ready charts (wedge, smoothed wedge, lines,
#   and decomposition bars) and saves high-res images to your figures folder.
#
# WHY this framing is useful
# - Separates changes due to ageing (demography) from policy generosity.
# - Lets readers see if rising pension costs are “demography-led” vs “choices.”
#
# INPUTS
# - WDI indicator: SP.POP.DPND.OL (old-age dependency ratio, %)
# - OECD SOCX file (public old-age, %GDP), in:
#     C:/Users/BHAVYA SINGH/Desktop/Github/pension_analysis/data/raw/OECD_SOCX_oldage.(csv|xlsx)
#
# OUTPUTS (JPEGs)
# - figA_wedge.jpg              (Actual – Demography-only, pp of GDP)
# - figB_wedge_smooth.jpg       (5-year avg vs annual wedge)
# - figC_actual_vs_demo.jpg     (Actual vs Demography-only, %GDP)
# - figD_decomposition.jpg      (Bar: Demography / Generosity / Total change)
#
# REPRO NOTES
# - Uses robust header parsing for SOCX (CSV or XLSX).
# - Anchors generosity to the nearest available year to base_year (2000),
#   and clearly discloses which base year was used per country.
################################################################################

# -----------------------
# 0) Setup
# -----------------------
suppressPackageStartupMessages({
  library(tidyverse)  # data wrangling + plotting glue
  library(WDI)        # World Bank API for dependency ratio
  library(janitor)    # clean_names()
  library(zoo)        # rollmean for smoothing
  library(scales)     # axis labeling helpers
  library(readr)      # CSV robust read
  library(readxl)     # XLSX fallback
})

# -----------------------
# 0a) User paths & file handling (WHY: explicit, reproducible locations)
# -----------------------
socx_dir   <- "C:/Users/BHAVYA SINGH/Desktop/Github/pension_analysis/data/raw"
socx_stem  <- "OECD_SOCX_oldage"  # tries .csv first, then .xlsx
fig_dir    <- "C:/Users/BHAVYA SINGH/Desktop/Github/pension_analysis/figures"
if (!dir.exists(fig_dir)) dir.create(fig_dir, recursive = TRUE)

# Helper: read SOCX no matter if CSV or XLSX (WHY: robust to format)
read_socx <- function(dir_path, stem) {
  csv_path  <- file.path(dir_path, paste0(stem, ".csv"))
  xlsx_path <- file.path(dir_path, paste0(stem, ".xlsx"))
  if (file.exists(csv_path)) {
    df <- readr::read_csv(csv_path, col_names = FALSE, na = c("..", "", "NA"), show_col_types = FALSE) |>
      mutate(across(everything(), as.character))
    attr(df, "src") <- csv_path
    return(df)
  } else if (file.exists(xlsx_path)) {
    df <- readxl::read_xlsx(xlsx_path, col_names = FALSE) |>
      mutate(across(everything(), as.character))
    attr(df, "src") <- xlsx_path
    return(df)
  } else {
    stop("SOCX file not found. Expected: ", csv_path, " or ", xlsx_path)
  }
}

# -----------------------
# 0b) Plot appearance (WHY: consistent, legible visuals)
# -----------------------
FONT_FAMILY  <- "Times New Roman"
TEXT_COLOR   <- "#1F2937"
TITLE_SIZE   <- 16; AXIS_SIZE <- 12; TICK_SIZE <- 10; LEGEND_SIZE <- 10; CAPTION_SIZE <- 8
LINE_WIDTH   <- 1.2; POINT_SIZE <- 2.5
IMG_WIDTH    <- 10; IMG_HEIGHT <- 6; IMG_DPI <- 350  # crisp labels in documents

countries_iso2 <- c("GB","JP")
base_year      <- 2000L
country_colors <- c("United Kingdom"="#08306B", "Japan"="#9ECAE1")
text_caption   <- "Source: World Bank (WDI SP.POP.DPND.OL); OECD SOCX (public old-age, %GDP)."

theme_pub <- theme_minimal(base_size = AXIS_SIZE, base_family = FONT_FAMILY) +
  theme(
    panel.grid.major = element_blank(),
    panel.grid.minor = element_blank(),
    text             = element_text(color = TEXT_COLOR, family = FONT_FAMILY),
    plot.title       = element_text(face = "bold", size = TITLE_SIZE, hjust = 0.5, color = TEXT_COLOR, margin = margin(b = 6)),
    plot.caption     = element_text(size = CAPTION_SIZE, color = TEXT_COLOR, hjust = 0.5),
    axis.title.x     = element_text(size = AXIS_SIZE, color = TEXT_COLOR, margin = margin(t = 6)),
    axis.title.y     = element_text(size = AXIS_SIZE, color = TEXT_COLOR, margin = margin(r = 6)),
    axis.text.x      = element_text(size = TICK_SIZE, color = TEXT_COLOR),
    axis.text.y      = element_text(size = TICK_SIZE, color = TEXT_COLOR),
    legend.position  = "bottom",
    legend.title     = element_blank(),
    legend.text      = element_text(size = LEGEND_SIZE, color = TEXT_COLOR),
    plot.margin      = margin(t = 8, r = 12, b = 8, l = 12)
  )
theme_set(theme_pub)

# helpers for clean axes
scale_x_years <- function() scale_x_continuous(breaks = pretty_breaks(n = 8), expand = expansion(mult = c(0.01, 0.03)))
scale_y_pp    <- function() scale_y_continuous(breaks = pretty_breaks(n = 6), labels = label_number(accuracy = 0.1))
scale_y_pct   <- function() scale_y_continuous(breaks = pretty_breaks(n = 6), labels = label_number(suffix = "%", accuracy = 0.1))

# -----------------------
# 1) Demography (WDI) — WHY: ageing pressure proxy
# -----------------------
# Old-age dependency ratio (65+ per 15–64). WDI returns %; convert to ratio.
dep_hist <- WDI(
  country   = countries_iso2,
  indicator = "SP.POP.DPND.OL",
  start     = 1990,
  end       = as.integer(format(Sys.Date(), "%Y"))
) |>
  as_tibble() |>
  clean_names() |>
  transmute(
    iso2c,
    year,
    dep_ratio = sp_pop_dpnd_ol / 100
  )

# -----------------------
# 2) Pension spending (OECD SOCX) — WHY: observed fiscal outcome
# -----------------------
raw <- read_socx(socx_dir, socx_stem)

# The SOCX “wide” matrix: find the header row with “Time period” and grab year columns.
is_time_row <- apply(raw, 1, \(r) any(grepl("^\\s*Time period\\s*$", r)))
hdr_row     <- which(is_time_row)[1]
hdr_vals    <- raw %>% slice(hdr_row) %>% unlist(use.names = FALSE) %>% as.character()
year_cols   <- which(grepl("^[0-9]{4}$", hdr_vals))
years       <- as.integer(hdr_vals[year_cols])

# Find the “Programme type: Old age” block and slice those rows.
is_oldage_row <- apply(raw, 1, \(r) any(grepl("^\\s*Programme type:\\s*Old age\\s*$", r)))
oldage_row    <- which(is_oldage_row)[1]
start_row     <- oldage_row + 1L
next_prog_rel <- which(apply(raw[(start_row):nrow(raw), , drop = FALSE], 1, \(r) any(grepl("^\\s*Programme type:", r))))
end_row       <- if (length(next_prog_rel)) start_row + next_prog_rel[1] - 2L else nrow(raw)
cand_rows     <- seq(start_row, end_row)

# Tidy into long format: (country, year, spend_gdp as proportion)
first_non_na <- function(vec) {id <- which(!is.na(vec) & nzchar(vec))[1]; if (length(id) == 0) NA_character_ else vec[id]}
tidy_list <- purrr::map_dfr(cand_rows, function(row_idx) {
  row_vals  <- raw[row_idx, ] %>% unlist(use.names = FALSE)
  country   <- first_non_na(row_vals)
  yvals_chr <- row_vals[year_cols]
  yvals_num <- suppressWarnings(as.numeric(gsub(",", "", yvals_chr)))
  if (all(is.na(yvals_num)) || is.na(country)) return(NULL)
  tibble(country = country, year = years, spend_gdp = yvals_num / 100)  # % -> proportion
}) %>% arrange(country, year)

socx_tidy <- tidy_list %>%
  filter(country %in% c("Japan", "United Kingdom")) %>%
  mutate(iso2c = recode(country, "United Kingdom" = "GB", "Japan" = "JP")) %>%
  select(iso2c, country, year, spend_gdp)

# -----------------------
# 3) Align series & compute base-year generosity
# -----------------------
# WHY: “Generosity” = spending / dependency. Anchor at base_year (nearest available)
#      to construct a demography-only counterfactual path.
hist <- dep_hist %>%
  inner_join(socx_tidy %>% select(iso2c, year, spend_gdp), by = c("iso2c","year")) %>%
  arrange(iso2c, year) %>%
  group_by(iso2c) %>%
  mutate(
    base_year_used = {yrs_ok <- year[!is.na(spend_gdp) & !is.na(dep_ratio)]; yrs_ok[which.min(abs(yrs_ok - base_year))]},
    generosity     = spend_gdp / dep_ratio
  ) %>% ungroup() %>%
  filter(year >= base_year)

# Warn if exact 2000 missing; we then use nearest available (disclosed on charts).
missing_2000 <- hist %>% group_by(iso2c) %>%
  summarise(has_2000 = any(year == base_year & !is.na(spend_gdp) & !is.na(dep_ratio)), .groups="drop")
if (any(!missing_2000$has_2000)) {
  warning("Base year 2000 missing for: ",
          paste(missing_2000$iso2c[!missing_2000$has_2000], collapse = ", "),
          ". Using nearest available year (base_year_used).")
}

# Extract base generosity g0 per country and build demography-only series:
g0_tbl <- hist %>%
  group_by(iso2c) %>%
  summarise(base_year_used = first(base_year_used),
            g0 = generosity[year == first(base_year_used)][1], .groups = "drop")

hist <- hist %>%
  left_join(g0_tbl %>% select(iso2c, g0), by = "iso2c") %>%
  mutate(cf_spend = dep_ratio * g0)  # s_demo_t = (d_t) × g0

# -----------------------
# 4) Decomposition (WHY: attribute change into two parts)
# -----------------------
# Last common year with data per country
last_tbl <- hist %>%
  group_by(iso2c) %>%
  summarise(last_y = max(year[!is.na(spend_gdp) & !is.na(dep_ratio)]), .groups = "drop")

# Compute: total change = (sT - s0) = demo effect + generosity effect
decomp_hist <- hist %>%
  inner_join(last_tbl, by = "iso2c") %>%
  group_by(iso2c) %>%
  summarise(
    s0 = spend_gdp [year == first(base_year_used)][1],
    d0 = dep_ratio  [year == first(base_year_used)][1],
    g0 = generosity [year == first(base_year_used)][1],
    sT = spend_gdp [year == first(last_y)][1],
    dT = dep_ratio  [year == first(last_y)][1],
    dS_demo = (dT - d0) * g0,
    dS_tot  = sT - s0,
    dS_gen  = dS_tot - dS_demo,
    .groups = "drop"
  )

# -----------------------
# 4b) QA checks (WHY: fail fast if identities don’t hold)
# -----------------------
# (i) At the base year, Actual must equal Demography-only (by construction)
anch_check <- hist %>%
  group_by(iso2c) %>%
  summarise(
    base_y_used = first(base_year_used),
    max_abs = max(abs(spend_gdp[year==base_y_used] - cf_spend[year==base_y_used]), na.rm = TRUE),
    .groups = "drop"
  )
stopifnot(max(anch_check$max_abs, na.rm=TRUE) < 1e-9)

# (ii) Identity: total change == demo + generosity
stopifnot(max(abs(decomp_hist$dS_tot - (decomp_hist$dS_demo + decomp_hist$dS_gen)), na.rm=TRUE) < 1e-9)

# Small subtitle string disclosing the actual base year used per country
base_used_subtitle <- hist %>%
  distinct(iso2c, base_year_used) %>%
  mutate(label = paste0(ifelse(iso2c=="GB","UK","Japan"), ": base=", base_year_used)) %>%
  pull(label) %>%
  paste(collapse = "  |  ")

# -----------------------
# 5) Visuals (WHY: make the wedge and components easy to grasp)
# -----------------------

# 5A. Wedge over time: Actual – Demography-only (pp of GDP)
wedge_df <- hist %>%
  mutate(country  = recode(iso2c, GB = "United Kingdom", JP = "Japan"),
         wedge_pp = 100 * (spend_gdp - cf_spend))

p_wedge_pub <- ggplot(wedge_df, aes(x = year, y = wedge_pp, color = country)) +
  geom_hline(yintercept = 0, linetype = "dotted", linewidth = 0.5, color = TEXT_COLOR) +
  geom_line(linewidth = LINE_WIDTH) +
  geom_point(size = POINT_SIZE) +
  scale_color_manual(values = country_colors) +
  scale_x_years() + scale_y_pp() +
  labs(title = "Policy generosity wedge: Actual – Demography-only",
       x = "Year", y = "pp of GDP",
       caption = paste0(text_caption, "  |  ", base_used_subtitle))

# 5B. Smoothed wedge: 5-year centered average vs annual (signal vs noise)
wedge_df <- wedge_df %>%
  group_by(country) %>%
  arrange(year, .by_group = TRUE) %>%
  mutate(wedge_5yr = zoo::rollmean(wedge_pp, k = 5, fill = NA, align = "center")) %>%
  ungroup()

wedge_long <- wedge_df %>%
  select(country, year, Annual = wedge_pp, `5-yr avg` = wedge_5yr) %>%
  pivot_longer(cols = c("Annual","5-yr avg"), names_to = "series", values_to = "value")

p_wedge_smooth_pub <- ggplot(wedge_long, aes(x = year, y = value, color = country, linetype = series)) +
  geom_hline(yintercept = 0, linetype = "dotted", linewidth = 0.6, color = TEXT_COLOR) +
  geom_line(linewidth = 1.2) +
  scale_color_manual(values = country_colors) +
  scale_linetype_manual(values = c("Annual"="dotted", "5-yr avg"="solid")) +
  scale_x_years() + scale_y_pp() +
  labs(title = "Policy generosity wedge: annual vs 5-year average",
       x = "Year", y = "pp of GDP",
       caption = paste0(text_caption, "  |  ", base_used_subtitle))

# 5C. Actual vs Demography-only spending paths (% of GDP)
line_long <- hist %>%
  mutate(country = recode(iso2c, GB = "United Kingdom", JP = "Japan")) %>%
  select(country, year, Actual = spend_gdp, `Demography-only` = cf_spend) %>%
  pivot_longer(-c(country, year), names_to = "series", values_to = "value")

p_line_pub <- ggplot(line_long, aes(x = year, y = 100*value, color = country, linetype = series, shape = series)) +
  geom_line(linewidth = LINE_WIDTH) +
  geom_point(size = POINT_SIZE) +
  scale_color_manual(values = country_colors) +
  scale_linetype_manual(values = c("Actual"="solid", "Demography-only"="dashed")) +
  scale_shape_manual(values = c("Actual"=16, "Demography-only"=4)) +
  scale_x_years() + scale_y_pct() +
  labs(title = "Public pension spending: Actual vs Demography-only",
       x = "Year", y = "% of GDP",
       caption = paste0(text_caption, "  |  ", base_used_subtitle))

# 5D. Decomposition bars at (base → latest): demo vs generosity vs total
mk_bar <- function(cc_iso2, label){
  dd <- decomp_hist %>% filter(iso2c == cc_iso2)
  stopifnot(nrow(dd) == 1)
  tibble(Country = label,
         Component = factor(c("Demography","Generosity","Total change"),
                            levels = c("Demography","Generosity","Total change")),
         Value_pp  = 100 * c(dd$dS_demo, dd$dS_gen, dd$dS_tot))
}
bars <- bind_rows(mk_bar("GB","United Kingdom"), mk_bar("JP","Japan"))

p_bar_pub <- ggplot(bars, aes(x=Component, y=Value_pp, fill=Country)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.7) +
  geom_hline(yintercept = 0, linetype = "dotted", linewidth = 0.5, color = TEXT_COLOR) +
  scale_fill_manual(values = country_colors) +
  scale_y_pp() +
  labs(title = "Change in pension spending (Base year → Latest available)",
       x = NULL, y = "pp of GDP",
       caption = paste0(text_caption, "  |  ", base_used_subtitle))

# -----------------------
# 6) Save to your figures folder (WHY: one helper, uniform settings)
# -----------------------
save_jpg <- function(plot_obj, fname_base, w=IMG_WIDTH, h=IMG_HEIGHT, dpi=IMG_DPI) {
  jpg_path <- file.path(fig_dir, paste0(fname_base, ".jpg"))
  ggsave(jpg_path, plot_obj, width = w, height = h, dpi = dpi, bg = "white")
}

save_jpg(p_wedge_pub,        "figA_wedge")
save_jpg(p_wedge_smooth_pub, "figB_wedge_smooth")
save_jpg(p_line_pub,         "figC_actual_vs_demo")
save_jpg(p_bar_pub,          "figD_decomposition")

message("All figures saved to: ", normalizePath(fig_dir))
