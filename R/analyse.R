# -----------------------------------------------------------------------------
# Campaign impact on purchases: TV channel x Data & Measurement company
#
# Follows the four blocks of a standard "campaign impact" output:
#   Block 1  Reach & frequency   total and target, linear TV vs digital duplication
#   Block 2  Buyer profile       heavy / medium / light / non-buyers by platform
#   Block 3  Purchase KPIs       exposed vs control, post vs pre (index table),
#                                then lift: naive -> DiD -> propensity-matched DiD
#   Block 4  Vs competition      value share and relative penetration
# plus frequency response and a commercial translation.
#
# Reads data/purchase_panel.csv (synthetic), writes results/*.csv, figures/*.png
# Usage:  Rscript R/analyse.R          (run from the repo root)
# -----------------------------------------------------------------------------
suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
})

dir.create("results", showWarnings = FALSE)
dir.create("figures", showWarnings = FALSE)
set.seed(42)

BRANDS <- c("A", "B", "C", "PL")
BRAND_LABEL <- c(A = "Brand A (advertiser)", B = "Brand B", C = "Brand C", PL = "Private label")

# Illustrative commercial assumptions: replace with the real ones
UNIVERSE_HH       <- 3100000   # households the panel represents (assumed)
CAMPAIGN_COST_EUR <- 180000    # media cost of the campaign (assumed)
N_BOOT <- 300

# Chart style (validated categorical palette, light mode)
BLUE <- "#257de0"; ORANGE <- "#f47230"; AQUA <- "#00b894"; VIOLET <- "#6a4ce2"; GREY <- "#8c8c8c"
SEQ <- c("Non-buyer" = "#d9d9d9", "Light" = "#9dc8f7", "Medium" = "#519ced", "Heavy" = "#1757ac")
TEXT <- "#191919"; TEXT2 <- "#666666"; GRID <- "#e6e6e6"

theme_case <- function() {
  theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = "bold", colour = TEXT, size = 11),
          plot.title.position = "plot",
          axis.text = element_text(colour = TEXT2), axis.title = element_text(colour = TEXT2),
          panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID),
          legend.title = element_blank(), legend.text = element_text(colour = TEXT),
          strip.text = element_text(face = "bold", colour = TEXT, hjust = 0))
}
save_fig <- function(p, file, w, h) ggsave(file.path("figures", file), p, width = w, height = h, dpi = 150, bg = "white")
write_res <- function(x, file) write.csv(x, file.path("results", file), row.names = FALSE)

# ---- Load and derive purchase variables -------------------------------------
prep <- function(df) {
  for (p in c("pre", "post")) {
    df[[paste0("cat_spend_", p)]] <- Reduce(`+`, df[paste0("spend_", BRANDS, "_", p)])
    df[[paste0("cat_units_", p)]] <- Reduce(`+`, df[paste0("units_", BRANDS, "_", p)])
    df[[paste0("cat_trips_", p)]] <- Reduce(`+`, df[paste0("trips_", BRANDS, "_", p)])
    df[[paste0("buyer_A_", p)]]   <- as.integer(df[[paste0("trips_A_", p)]] > 0)
  }
  df$d_buyer <- df$buyer_A_post - df$buyer_A_pre
  df$d_spend <- df$spend_A_post - df$spend_A_pre
  df
}
df <- prep(read.csv("data/purchase_panel.csv", check.names = FALSE, stringsAsFactors = FALSE))
exp1 <- df$exposed == 1
exp0 <- df$exposed == 0

# =============================================================================
# Block 1: Reach & frequency
# =============================================================================
lin <- df$ots_linear > 0; dig <- df$imp_digital > 0; target <- df$buyer_A_pre == 1
b1 <- data.frame(metric = c(
  "reach_total_pct", "avg_frequency_total", "grps_total",
  "reach_target_brandA_buyers_pct", "avg_frequency_target", "reach_3plus_pct",
  "reach_linear_tv_pct", "reach_digital_pct",
  "linear_only_pct", "duplicated_pct", "digital_only_pct"),
  value = c(
    100 * mean(exp1), mean(df$ots_total[exp1]), 100 * mean(df$ots_total),
    100 * mean(exp1[target]), mean(df$ots_total[exp1 & target]), 100 * mean(df$ots_total >= 3),
    100 * mean(lin), 100 * mean(dig),
    100 * mean(lin & !dig), 100 * mean(lin & dig), 100 * mean(!lin & dig)))
write_res(transform(b1, value = round(value, 2)), "01_reach_frequency.csv")
B1 <- setNames(b1$value, b1$metric)

band_lab <- cut(df$ots_total, c(-1, 0, 1, 2, 4, 9, Inf), labels = c("0", "1", "2", "3-4", "5-9", "10+"))
freq <- as.data.frame(prop.table(table(band_lab)))
names(freq) <- c("ots_band", "share_hh")
write_res(transform(freq, share_hh = round(share_hh, 4)), "01_frequency_distribution.csv")

p <- ggplot(freq, aes(ots_band, share_hh * 100, fill = ots_band == "0")) +
  geom_col(width = 0.7) +
  geom_text(aes(label = sprintf("%.0f%%", share_hh * 100)), vjust = -0.4, size = 3.1, colour = TEXT) +
  scale_fill_manual(values = c(`TRUE` = GREY, `FALSE` = BLUE), guide = "none") +
  labs(title = sprintf("Reach %.0f%% · frequency %.1f · %.0f GRPs",
                       B1["reach_total_pct"], B1["avg_frequency_total"], B1["grps_total"]),
       x = "Opportunities to see (linear TV spots + digital impressions)", y = "% of households") +
  theme_case() + theme(panel.grid.major.x = element_blank())
save_fig(p, "01a_frequency.png", 6.2, 3.3)

dup <- data.frame(part = factor(c("Linear TV only", "Both (duplication)", "Digital only"),
                                levels = c("Digital only", "Both (duplication)", "Linear TV only")),
                  value = B1[c("linear_only_pct", "duplicated_pct", "digital_only_pct")])
p <- ggplot(dup, aes(x = "Reach", y = value, fill = part)) +
  geom_col(width = 0.5, colour = "white", linewidth = 0.8) +
  geom_text(aes(label = sprintf("%.1f%%", value)), position = position_stack(vjust = 0.5),
            colour = "white", fontface = "bold", size = 3.2) +
  scale_fill_manual(values = c("Linear TV only" = BLUE, "Both (duplication)" = VIOLET, "Digital only" = AQUA),
                    breaks = c("Linear TV only", "Both (duplication)", "Digital only")) +
  scale_y_continuous(limits = c(0, 100)) + coord_flip() +
  labs(title = "Where the reach comes from", x = NULL, y = "% of all households") +
  theme_case() + theme(legend.position = "top", axis.text.y = element_blank(),
                       panel.grid.major.y = element_blank())
save_fig(p, "01b_duplication.png", 6.2, 2.2)

# =============================================================================
# Block 2: Buyer profile
# =============================================================================
seg <- rep("Non-buyer", nrow(df))
is_b <- df$spend_A_pre > 0
q <- quantile(df$spend_A_pre[is_b], c(1/3, 2/3))
seg[is_b & df$spend_A_pre <= q[1]] <- "Light"
seg[is_b & df$spend_A_pre > q[1] & df$spend_A_pre <= q[2]] <- "Medium"
seg[is_b & df$spend_A_pre > q[2]] <- "Heavy"
df$segment <- factor(seg, levels = c("Non-buyer", "Light", "Medium", "Heavy"))

groups <- list("Total population" = rep(TRUE, nrow(df)), "Reached on linear TV" = lin,
               "Reached on digital" = dig, "Not reached" = exp0)
segtab <- do.call(rbind, lapply(names(groups), function(g) {
  s <- prop.table(table(df$segment[groups[[g]]])) * 100
  data.frame(audience = g, segment = names(s), pct = as.numeric(s))
}))
segtab$audience <- factor(segtab$audience, levels = names(groups))
segtab$segment  <- factor(segtab$segment, levels = c("Heavy", "Medium", "Light", "Non-buyer"))
write_res(transform(segtab, pct = round(pct, 1)), "02_buyer_segments_by_audience.csv")

p <- ggplot(segtab, aes(audience, pct, fill = segment)) +
  geom_col(width = 0.62, colour = "white", linewidth = 0.8) +
  geom_text(aes(label = sprintf("%.0f%%", pct), group = segment,
                colour = segment %in% c("Medium", "Heavy")),
            position = position_stack(vjust = 0.5), size = 3) +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = TEXT), guide = "none") +
  scale_fill_manual(values = SEQ) +
  scale_x_discrete(labels = function(x) sub(" on ", "\non ", x)) +
  labs(title = "Brand A buyer profile by audience", x = NULL, y = "% of households") +
  theme_case() + theme(panel.grid.major.x = element_blank())
save_fig(p, "02a_buyer_segments.png", 6.2, 3.6)

prof_vars <- list(
  "Aged 55+" = df$age_band == "55+", "Aged <35" = df$age_band == "<35",
  "With children" = df$kids == 1, "Outside metro area" = df$region != "Metro area",
  "Upper / upper-middle class" = df$social_class == "Upper/upper-middle",
  "Total TV hours / week" = df$tv_hours_week,
  "Brand A buyers (pre)" = df$buyer_A_pre, "Brand A spend (pre)" = df$spend_A_pre)
prof <- data.frame(metric = names(prof_vars),
                   exposed = sapply(prof_vars, function(v) mean(as.numeric(v)[exp1])),
                   non_exposed = sapply(prof_vars, function(v) mean(as.numeric(v)[exp0])))
prof$index_exposed_vs_non <- 100 * prof$exposed / prof$non_exposed
write_res(transform(prof, exposed = round(exposed, 3), non_exposed = round(non_exposed, 3),
                    index_exposed_vs_non = round(index_exposed_vs_non, 1)), "02_profile_index.csv")

prof$metric <- factor(prof$metric, levels = rev(prof$metric))
p <- ggplot(prof, aes(y = metric)) +
  geom_segment(aes(x = 100, xend = index_exposed_vs_non, yend = metric), colour = BLUE, linewidth = 5) +
  geom_vline(xintercept = 100, colour = TEXT2) +
  geom_text(aes(x = index_exposed_vs_non, label = sprintf("%.0f", index_exposed_vs_non),
                hjust = ifelse(index_exposed_vs_non >= 100, -0.3, 1.3)), size = 3, colour = TEXT) +
  scale_x_continuous(limits = c(40, 230)) +
  labs(title = "Who was reached?", x = "Index exposed vs non-exposed (100 = same)", y = NULL) +
  theme_case() + theme(panel.grid.major.y = element_blank())
save_fig(p, "02b_profile_index.png", 6.2, 3.4)

# =============================================================================
# Block 3: Purchase KPIs, exposed vs control, post vs pre
# =============================================================================
kpi_values <- function(d, p, scale) {
  sA <- d[[paste0("spend_A_", p)]]; uA <- d[[paste0("units_A_", p)]]; tA <- d[[paste0("trips_A_", p)]]
  b <- tA > 0
  c("Penetration (%)" = 100 * mean(b),
    "Total value (EUR 000)" = sum(sA) * scale / 1000,
    "Frequency (acts per buyer)" = sum(tA[b]) / sum(b),
    "Volume per buyer (units)" = sum(uA[b]) / sum(b),
    "Spend per buyer (EUR)" = sum(sA[b]) / sum(b),
    "Spend per act (EUR)" = sum(sA) / sum(tA),
    "Price paid (EUR/unit)" = sum(sA) / sum(uA),
    "Loyalty (% of category spend, buyers)" = 100 * sum(sA[b]) / sum(d[[paste0("cat_spend_", p)]][b]))
}
scale_hh <- UNIVERSE_HH / nrow(df)
kpi_long <- do.call(rbind, lapply(c("Exposed", "Control"), function(g) {
  d <- df[if (g == "Exposed") exp1 else exp0, ]
  pre <- kpi_values(d, "pre", scale_hh); post <- kpi_values(d, "post", scale_hh)
  data.frame(kpi = names(pre), group = g, pre = pre, post = post, index_post_vs_pre = 100 * post / pre)
}))
write_res(transform(kpi_long, pre = round(pre, 2), post = round(post, 2),
                    index_post_vs_pre = round(index_post_vs_pre, 1)), "03_kpis_pre_post.csv")

kpi_idx <- data.frame(kpi = unique(kpi_long$kpi))
kpi_idx$Exposed <- kpi_long$index_post_vs_pre[kpi_long$group == "Exposed"]
kpi_idx$Control <- kpi_long$index_post_vs_pre[kpi_long$group == "Control"]
kpi_idx$index_exposed_vs_control <- 100 * kpi_idx$Exposed / kpi_idx$Control
write_res(transform(kpi_idx, Exposed = round(Exposed, 1), Control = round(Control, 1),
                    index_exposed_vs_control = round(index_exposed_vs_control, 1)), "03_kpi_index.csv")

ki <- kpi_idx; ki$kpi <- factor(ki$kpi, levels = rev(ki$kpi))
kl <- rbind(data.frame(kpi = ki$kpi, group = "Control (not reached)", idx = ki$Control),
            data.frame(kpi = ki$kpi, group = "Exposed", idx = ki$Exposed))
p <- ggplot() +
  geom_segment(data = ki, aes(x = Control, xend = Exposed, y = kpi, yend = kpi), colour = GRID, linewidth = 2.5) +
  geom_point(data = kl, aes(idx, kpi, colour = group), size = 3) +
  geom_text(data = ki, aes(x = pmax(Exposed, Control) + 1.2, y = kpi,
                           label = sprintf("%.0f", index_exposed_vs_control)), hjust = 0, size = 3, colour = TEXT) +
  geom_vline(xintercept = 100, colour = TEXT2) +
  scale_colour_manual(values = c("Control (not reached)" = GREY, "Exposed" = BLUE)) +
  labs(title = "Brand A purchase KPIs: exposed vs control, post vs pre",
       x = "Index post vs pre (100 = no change). Number = exposed index / control index x 100", y = NULL) +
  theme_case() + theme(legend.position = "bottom", panel.grid.major.y = element_blank())
save_fig(p, "03_kpi_index.png", 7.4, 3.9)

# ---- Lift estimators ---------------------------------------------------------
naive_est <- function(d, col) mean(d[[col]][d$exposed == 1]) - mean(d[[col]][d$exposed == 0])
did_est   <- function(d, dcol) mean(d[[dcol]][d$exposed == 1]) - mean(d[[dcol]][d$exposed == 0])

PS_FORMULA <- exposed ~ age_band + region + social_class + tv_hours_week + hh_size + kids +
  buyer_A_pre + spend_A_pre + cat_spend_pre
propensity <- function(d) {
  ps <- fitted(glm(PS_FORMULA, data = d, family = binomial()))
  pmin(pmax(ps, 1e-6), 1 - 1e-6)
}

# k:1 nearest-neighbour matching on the logit propensity score, with replacement
# and a caliper. Returns aligned treated / control row indices.
match_nn <- function(ps, treated, control, k = 5, caliper = 0.05) {
  lps <- log(ps / (1 - ps))
  t_idx <- which(treated); c_idx <- which(control)
  o <- order(lps[c_idx]); c_sorted <- c_idx[o]; c_lps <- lps[c_sorted]; nc <- length(c_sorted)
  pos <- findInterval(lps[t_idx], c_lps)
  cand <- outer(pos, seq(-(k - 1), k), `+`)
  valid <- cand >= 1 & cand <= nc
  cand[!valid] <- 1
  dist <- abs(matrix(c_lps[cand], nrow = length(t_idx)) - lps[t_idx])
  dist[!valid] <- Inf
  best <- t(apply(dist, 1, function(r) order(r)[seq_len(k)]))
  rows <- rep(seq_along(t_idx), each = k)
  cols <- as.vector(t(best))
  d_sel <- dist[cbind(rows, cols)]
  ok <- d_sel <= caliper * sd(lps)
  list(t = t_idx[rows[ok]], c = c_sorted[cand[cbind(rows, cols)]][ok])
}
matched_did <- function(d, dcol, m) mean(d[[dcol]][m$t]) - mean(d[[dcol]][m$c])

bootstrap_ci <- function(d, fn, n) {
  vals <- replicate(n, fn(d[sample.int(nrow(d), replace = TRUE), ]))
  quantile(vals, c(0.025, 0.975), names = FALSE)
}
truth <- function(d, mask = d$exposed == 1) {
  c(penetration_pts = 100 * mean(d$`_true_pen_A_post`[mask] - d$`_true_pen_A_post_cf`[mask]),
    spend_eur = mean(d$`_true_spend_A_post`[mask] - d$`_true_spend_A_post_cf`[mask]))
}

df$ps <- propensity(df)
m_all <- match_nn(df$ps, exp1, exp0)
tr <- truth(df)

matched_fn <- function(dcol) function(b) {
  ps <- propensity(b)
  matched_did(b, dcol, match_nn(ps, b$exposed == 1, b$exposed == 0))
}
specs <- list(
  list(metric = "Penetration (pts)", post = "buyer_A_post", d = "d_buyer", scale = 100, key = "penetration_pts"),
  list(metric = "Brand A spend per HH (EUR)", post = "spend_A_post", d = "d_spend", scale = 1, key = "spend_eur"))
lift <- do.call(rbind, lapply(specs, function(s) {
  methods <- list(
    list(name = "Naive: exposed vs control, post only", fn = function(b) naive_est(b, s$post), nb = N_BOOT),
    list(name = "Difference-in-differences", fn = function(b) did_est(b, s$d), nb = N_BOOT),
    list(name = "Propensity-matched DiD", fn = matched_fn(s$d), nb = N_BOOT / 3))
  do.call(rbind, lapply(methods, function(m) {
    ci <- bootstrap_ci(df, m$fn, m$nb)
    est <- if (m$name == "Propensity-matched DiD") matched_did(df, s$d, m_all) else m$fn(df)
    data.frame(metric = s$metric, method = m$name, estimate = est * s$scale,
               ci_low = ci[1] * s$scale, ci_high = ci[2] * s$scale, truth = tr[[s$key]])
  }))
}))
write_res(transform(lift, estimate = round(estimate, 3), ci_low = round(ci_low, 3),
                    ci_high = round(ci_high, 3), truth = round(truth, 3)), "04_lift_estimates.csv")

# Balance check: standardised mean differences before / after matching
bal_vars <- c("tv_hours_week", "hh_size", "kids", "buyer_A_pre", "spend_A_pre", "cat_spend_pre")
balance <- do.call(rbind, lapply(bal_vars, function(v) {
  x <- as.numeric(df[[v]]); s <- sqrt((var(x[exp1]) + var(x[exp0])) / 2)
  data.frame(covariate = v, smd_before = (mean(x[exp1]) - mean(x[exp0])) / s,
             smd_after = (mean(x[m_all$t]) - mean(x[m_all$c])) / s)
}))
write_res(transform(balance, smd_before = round(smd_before, 3), smd_after = round(smd_after, 3)),
          "04_balance_check.csv")

plot_lift <- function(metric, unit, file, title) {
  d <- lift[lift$metric == metric, ]
  d$method <- factor(d$method, levels = rev(d$method))
  tv <- d$truth[1]
  p <- ggplot(d, aes(estimate, method)) +
    geom_vline(xintercept = tv, colour = ORANGE, linewidth = 1, linetype = "dashed") +
    geom_errorbarh(aes(xmin = ci_low, xmax = ci_high), height = 0.15, colour = BLUE, linewidth = 0.9) +
    geom_point(colour = BLUE, size = 3.2) +
    geom_text(aes(x = ci_high, label = sprintf(" %.2f%s", estimate, unit)), hjust = 0, vjust = -0.6,
              size = 3, colour = TEXT) +
    annotate("text", x = tv, y = 3.45, label = sprintf(" simulated truth %.2f%s", tv, unit),
             hjust = 0, size = 3, colour = TEXT) +
    scale_y_discrete(expand = expansion(add = c(0.5, 0.8))) +
    scale_x_continuous(expand = expansion(mult = c(0.05, 0.15))) +
    labs(title = title, x = NULL, y = NULL) +
    theme_case() + theme(panel.grid.major.y = element_blank())
  save_fig(p, file, 6.6, 2.9)
}
plot_lift("Penetration (pts)", " pts", "04_lift_penetration.png",
          "Penetration lift among exposed HH: three methods vs the truth")
plot_lift("Brand A spend per HH (EUR)", " €", "05_lift_spend.png",
          "Brand A spend lift per exposed HH (12 weeks)")

# =============================================================================
# Block 4: Vs competition
# =============================================================================
comp <- do.call(rbind, lapply(c("Exposed", "Control"), function(g) {
  d <- df[if (g == "Exposed") exp1 else exp0, ]
  do.call(rbind, lapply(c("pre", "post"), function(p) {
    cat_pen <- mean(d[[paste0("cat_trips_", p)]] > 0)
    do.call(rbind, lapply(BRANDS, function(b) data.frame(
      group = g, period = p, brand = BRAND_LABEL[[b]],
      value_share_pct = 100 * sum(d[[paste0("spend_", b, "_", p)]]) / sum(d[[paste0("cat_spend_", p)]]),
      volume_share_pct = 100 * sum(d[[paste0("units_", b, "_", p)]]) / sum(d[[paste0("cat_units_", p)]]),
      relative_penetration_pct = 100 * mean(d[[paste0("trips_", b, "_", p)]] > 0) / cat_pen)))
  }))
}))
write_res(transform(comp, value_share_pct = round(value_share_pct, 2), volume_share_pct = round(volume_share_pct, 2),
                    relative_penetration_pct = round(relative_penetration_pct, 2)), "06_vs_competition.csv")

pre <- comp[comp$period == "pre", ]; post <- comp[comp$period == "post", ]
comp_ch <- data.frame(brand = pre$brand, group = pre$group,
                      value_share_change_pts = post$value_share_pct - pre$value_share_pct,
                      rel_penetration_change_pts = post$relative_penetration_pct - pre$relative_penetration_pct)
write_res(transform(comp_ch, value_share_change_pts = round(value_share_change_pts, 2),
                    rel_penetration_change_pts = round(rel_penetration_change_pts, 2)), "06_vs_competition_change.csv")

cl <- rbind(data.frame(comp_ch[, 1:2], measure = "Value share change (pts)", value = comp_ch$value_share_change_pts),
            data.frame(comp_ch[, 1:2], measure = "Relative penetration change (pts)", value = comp_ch$rel_penetration_change_pts))
cl$measure <- factor(cl$measure, levels = c("Value share change (pts)", "Relative penetration change (pts)"))
cl$brand <- factor(cl$brand, levels = rev(BRAND_LABEL))
cl$group <- factor(cl$group, levels = c("Control", "Exposed"))
lim <- max(abs(cl$value)) * 1.4
p <- ggplot(cl, aes(value, brand, fill = group)) +
  geom_col(position = position_dodge(width = 0.75), width = 0.7) +
  geom_text(aes(label = sprintf("%+.1f", value), hjust = ifelse(value >= 0, -0.15, 1.15)),
            position = position_dodge(width = 0.75), size = 2.8, colour = TEXT) +
  geom_vline(xintercept = 0, colour = TEXT2) +
  facet_wrap(~measure) +
  scale_fill_manual(values = c(Exposed = BLUE, Control = GREY), breaks = c("Exposed", "Control")) +
  scale_x_continuous(limits = c(-lim, lim)) +
  labs(title = "Brand A vs competition, post vs pre", x = NULL, y = NULL) +
  theme_case() + theme(legend.position = "bottom", panel.grid.major.y = element_blank())
save_fig(p, "06_vs_competition.png", 9.4, 3.4)

# =============================================================================
# Frequency response
# =============================================================================
bands <- list(c("1", 1, 1), c("2", 2, 2), c("3-4", 3, 4), c("5+", 5, 999))
fr <- do.call(rbind, lapply(bands, function(b) {
  tm <- df$ots_total >= as.numeric(b[2]) & df$ots_total <= as.numeric(b[3])
  m <- match_nn(df$ps, tm, exp0)
  # Full bootstrap: resample households and redo the matching each time
  boots <- replicate(200, { i <- sample.int(nrow(df), replace = TRUE); b <- df[i, ]
    matched_did(b, "d_buyer", match_nn(b$ps, tm[i], exp0[i])) })
  data.frame(ots_band = b[1], households = sum(tm),
             lift_pen_pts = 100 * matched_did(df, "d_buyer", m),
             ci_low = 100 * quantile(boots, 0.025, names = FALSE),
             ci_high = 100 * quantile(boots, 0.975, names = FALSE),
             truth_pts = truth(df, tm)[["penetration_pts"]])
}))
write_res(transform(fr, lift_pen_pts = round(lift_pen_pts, 2), ci_low = round(ci_low, 2),
                    ci_high = round(ci_high, 2), truth_pts = round(truth_pts, 2)), "07_frequency_response.csv")

lab <- sprintf("%s\n(n=%s)", fr$ots_band, formatC(fr$households, big.mark = ",", format = "d"))
fr$label <- factor(lab, levels = lab)
p <- ggplot(fr, aes(label, group = 1)) +
  geom_hline(yintercept = 0, colour = TEXT2) +
  geom_line(aes(y = truth_pts, colour = "Simulated truth"), linetype = "dashed", linewidth = 0.9) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.12, colour = BLUE, linewidth = 0.8) +
  geom_line(aes(y = lift_pen_pts, colour = "Matched DiD estimate"), linewidth = 0.9) +
  geom_point(aes(y = lift_pen_pts, colour = "Matched DiD estimate"), size = 3) +
  scale_colour_manual(values = c("Matched DiD estimate" = BLUE, "Simulated truth" = ORANGE),
                      guide = guide_legend(override.aes = list(shape = c(16, NA), linetype = c("solid", "dashed")))) +
  labs(title = "Lift by frequency band: every band positive, intervals wide",
       x = "OTS band", y = "Penetration lift (pts)") +
  theme_case() + theme(legend.position = c(0.2, 0.88), panel.grid.major.x = element_blank())
save_fig(p, "07_frequency_response.png", 6.2, 3.4)

# =============================================================================
# Commercial translation (matched DiD estimate)
# =============================================================================
best_pen   <- lift[lift$metric == "Penetration (pts)" & lift$method == "Propensity-matched DiD", ]
best_spend <- lift[lift$metric == "Brand A spend per HH (EUR)" & lift$method == "Propensity-matched DiD", ]
naive_spend <- lift$estimate[lift$metric == "Brand A spend per HH (EUR)" & grepl("^Naive", lift$method)]
exposed_univ <- mean(exp1) * UNIVERSE_HH
biz <- data.frame(metric = c(
  "exposed_households_projected", "incremental_buyers", "incremental_brandA_sales_eur_12wks",
  "incremental_sales_ci_low_eur", "incremental_sales_ci_high_eur", "naive_sales_estimate_eur",
  "assumed_campaign_cost_eur", "retail_sales_per_eur_media"),
  value = c(exposed_univ, best_pen$estimate / 100 * exposed_univ, best_spend$estimate * exposed_univ,
            best_spend$ci_low * exposed_univ, best_spend$ci_high * exposed_univ, naive_spend * exposed_univ,
            CAMPAIGN_COST_EUR, best_spend$estimate * exposed_univ / CAMPAIGN_COST_EUR))
write_res(transform(biz, value = round(value, 2)), "08_commercial_translation.csv")

# ---- Console summary -----------------------------------------------------------
show <- function(title, x) { cat("\n", title, "\n", sep = ""); print(x, row.names = FALSE, digits = 4) }
show("BLOCK 1", b1); show("SEGMENTS", segtab); show("PROFILE", prof); show("KPI INDEX", kpi_idx)
show("LIFT", lift); show("BALANCE", balance); show("VS COMPETITION", comp_ch)
show("FREQUENCY", fr[, 1:6]); show("COMMERCIAL", biz)
