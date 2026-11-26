# -----------------------------------------------------------------------------
# Simulate the data behind a TV channel x Data & Measurement company
# campaign-impact study.
#
# ALL DATA IS SYNTHETIC. It copies the *structure* of a purchase-panel
# campaign study (household purchase panel + TV audience + the channel's
# digital-platform users), not any real channel, panel or advertiser figures.
#
# What gets simulated
#   * Household purchase panel: region, social class, age of main shopper,
#     children, household size, TV viewing.
#   * Campaign exposure on the TV channel's two platforms (4 weeks):
#       - Linear TV        : opportunities to see (OTS), driven by viewing
#       - Digital platform : ad impressions for logged-in platform users
#   * Category purchases split across Brand A (advertiser), Brand B, Brand C
#     and private label: 12 weeks pre and 12 weeks post.
#
# Built-in traps, so the analysis has something real to solve
#   * Heavy-viewer bias: heavy viewers of the channel are older, live outside
#     the metro area more often and already favour Brand A.
#   * Non-parallel trends: young shoppers drift to private label in the post
#     period whether or not they saw the ad.
#   * A known true effect with diminishing returns by frequency, so every
#     estimate can be checked against the truth.
#
# Usage:  Rscript R/simulate_panel.R [n_households] [seed]
# -----------------------------------------------------------------------------

PRE_WEEKS  <- 12
POST_WEEKS <- 12                          # 4 campaign weeks + 8 after
MARKET_DRIFT_CAT <- 1.04                  # category volume +4% post (seasonality)
DRIFT_A <- c("<35" = 0.88, "35-54" = 0.97, "55+" = 1.01)  # Brand A drift by age

BRANDS <- c("A", "B", "C", "PL")
PRICE  <- c(A = 2.40, B = 2.25, C = 1.95, PL = 1.45)       # EUR per unit
EXTRA_UNITS <- 0.4                        # units per trip = 1 + Poisson(0.4)

TRUE_MAX_LIFT <- 0.30                     # +30% Brand A choice at high frequency
TRUE_HALF_SAT <- 3.0                      # OTS where ~63% of max lift is reached

AGE    <- list(levels = c("<35", "35-54", "55+"), p = c(0.27, 0.40, 0.33))
REGION <- list(levels = c("Metro area", "Region North", "Region South", "Region West"),
               p = c(0.68, 0.10, 0.14, 0.08))
CLASS  <- list(levels = c("Upper/upper-middle", "Middle", "Lower-middle", "Lower"),
               p = c(0.22, 0.33, 0.27, 0.18))

true_lift <- function(ots) 1 + TRUE_MAX_LIFT * (1 - exp(-ots / TRUE_HALF_SAT))
inv_logit <- function(x) 1 / (1 + exp(-x))

simulate_panel <- function(n = 12000, seed = 13) {
  set.seed(seed)

  # ---- Household profile ----------------------------------------------------
  age    <- sample(AGE$levels, n, replace = TRUE, prob = AGE$p)
  region <- sample(REGION$levels, n, replace = TRUE, prob = REGION$p)
  social <- sample(CLASS$levels, n, replace = TRUE, prob = CLASS$p)
  p_kids <- ifelse(age == "<35", 0.35, ifelse(age == "35-54", 0.55, 0.05))
  kids   <- as.integer(runif(n) < p_kids)
  hh_size <- pmin(1 + rpois(n, 0.9) + kids * (1 + rpois(n, 0.5)), 7)

  old <- as.numeric(age == "55+"); mid <- as.numeric(age == "35-54")
  out_metro <- as.numeric(region != "Metro area")
  upper <- as.numeric(social == "Upper/upper-middle")

  tv_hours    <- rlnorm(n, 2.3 + 0.55 * old + 0.15 * mid - 0.20 * upper, 0.55)
  share_chan  <- rbeta(n, 2.0 + 1.5 * old + 1.0 * out_metro, 9.0)
  hours_chan  <- tv_hours * share_chan
  platform_user <- as.integer(runif(n) < inv_logit(
    -1.3 + 0.6 * (age == "<35") + 0.3 * mid + 0.4 * kids + 0.3 * out_metro))

  # ---- Campaign exposure ----------------------------------------------------
  ots_linear  <- rpois(n, 0.36 * hours_chan)
  imp_digital <- platform_user * rpois(n, 1.3)
  ots_total   <- ots_linear + imp_digital

  # ---- Purchasing -------------------------------------------------------------
  cat_rate <- rgamma(n, shape = 2.0, scale = 0.11 * (0.7 + 0.25 * hh_size))
  p_a <- inv_logit(-1.45 + 0.55 * old + 0.20 * mid + 0.30 * out_metro + rnorm(n, 0, 0.9))
  p_a_cf   <- pmin(p_a * DRIFT_A[age], 0.98)              # post, no campaign
  p_a_post <- pmin(p_a_cf * true_lift(ots_total), 0.98)   # post, actual

  brand_probs <- function(pa, young_pl_shift) {
    pl_share <- ifelse(age == "<35", 0.50 + young_pl_shift, ifelse(age == "35-54", 0.38, 0.30))
    rest <- 1 - pa
    p_pl <- rest * pl_share
    list(A = pa, B = (rest - p_pl) * 0.6, C = (rest - p_pl) * 0.4, PL = p_pl)
  }

  df <- data.frame(
    household_id = seq_len(n), age_band = age, region = region, social_class = social,
    kids = kids, hh_size = hh_size,
    tv_hours_week = round(tv_hours, 2), hours_channel_week = round(hours_chan, 2),
    platform_user = platform_user,
    ots_linear = ots_linear, imp_digital = imp_digital, ots_total = ots_total,
    exposed = as.integer(ots_total > 0)
  )

  for (period in c("pre", "post")) {
    weeks <- if (period == "pre") PRE_WEEKS else POST_WEEKS
    lam_cat <- cat_rate * weeks * (if (period == "post") MARKET_DRIFT_CAT else 1)
    probs <- if (period == "pre") brand_probs(p_a, 0) else brand_probs(p_a_post, 0.04)
    for (b in BRANDS) {
      trips <- rpois(n, lam_cat * probs[[b]])
      units <- trips + rpois(n, EXTRA_UNITS * trips)
      df[[paste0("trips_", b, "_", period)]] <- trips
      df[[paste0("units_", b, "_", period)]] <- units
      df[[paste0("spend_", b, "_", period)]] <- round(units * PRICE[[b]], 2)
    }
  }

  # Ground truth, kept for validation only (never available in a real study)
  lam_post <- cat_rate * POST_WEEKS * MARKET_DRIFT_CAT
  unit_value <- (1 + EXTRA_UNITS) * PRICE[["A"]]
  df$`_true_pen_A_post`      <- 1 - exp(-lam_post * p_a_post)
  df$`_true_pen_A_post_cf`   <- 1 - exp(-lam_post * p_a_cf)
  df$`_true_spend_A_post`    <- lam_post * p_a_post * unit_value
  df$`_true_spend_A_post_cf` <- lam_post * p_a_cf * unit_value
  df
}

if (sys.nframe() == 0) {
  args <- commandArgs(trailingOnly = TRUE)
  n    <- if (length(args) >= 1) as.integer(args[1]) else 12000
  seed <- if (length(args) >= 2) as.integer(args[2]) else 13
  panel <- simulate_panel(n, seed)
  dir.create("data", showWarnings = FALSE)
  write.csv(panel, "data/purchase_panel.csv", row.names = FALSE)
  cat(sprintf("Purchase panel: %s households | reach %.1f%% | avg OTS among reached %.1f\n",
              format(n, big.mark = ","), 100 * mean(panel$exposed),
              mean(panel$ots_total[panel$exposed == 1])))
}
