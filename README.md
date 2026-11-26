# TV campaign impact: from audience to purchase

**Did a campaign on a TV channel make people buy the brand?** This repo is a worked case study, written in R, of the *campaign impact* measurement a Data & Measurement company offers a TV channel. It links who saw a campaign with what those same households bought before and after it. It follows the four blocks of a standard campaign-impact output, then adds the methods needed to turn an exposed-vs-control comparison into a credible lift estimate.

> **All data in this repo is simulated.** The structure mirrors a purchase-panel campaign study (household purchase panel, TV audience, and the channel's digital-platform users matched to the panel). None of it is real channel, panel or advertiser data. The advertiser is anonymised as **Brand A**, a traditional packaged-food brand competing with Brand B, Brand C and private label. Because the data is simulated, the *true* campaign effect is known, so every method can be checked against it.

---

## 1. Business question

Audience ratings show how many people a campaign **reached**. They don't show whether it made anyone **buy**. For each campaign, the TV channel's commercial team wants to show advertisers:

1. **Who** saw it, on which platform, and how often
2. Whether exposed households **bought more** Brand A than they would have otherwise
3. Whether Brand A **gained against competitors**
4. **How much** that is worth in sales

## 2. Data

| Source | What it holds | In this repo |
|---|---|---|
| **Household purchase panel** | Every FMCG purchase scanned by panel households. Demographics: region, social class, age, children, household size | `data/purchase_panel.csv`: 12,000 households, 12 weeks pre + 12 weeks post, Brand A / B / C / private label |
| **TV audience** | Campaign spots seen on the channel's linear TV | `ots_linear`: opportunities to see per household |
| **Digital platform** | Campaign impressions for logged-in users of the channel's platform, matched to panellists | `imp_digital` |
| **Purchase KPIs** | % penetration, average spend, frequency, spend per act, loyalty, % value, % volume | Computed in Blocks 3 and 4 |

Two realistic traps are built into the simulation on purpose:

- **Heavy-viewer bias.** Heavy viewers of the channel are older, more often outside the metro area, and already favour Brand A.
- **Non-parallel trends.** Younger shoppers drift to private label in the post period, whether or not they saw the ad. Most of them aren't reached on linear TV.

---

## 3. Results by block

### Block 1: Reach & frequency

![Frequency](figures/01a_frequency.png)
![Duplication](figures/01b_duplication.png)

| | Value |
|---|---|
| Reach, all households | **68%** |
| Reach, target (Brand A buyers before the campaign) | 68% |
| Average frequency | 2.5 OTS (≈168 GRPs) |
| Effective reach (3+ OTS) | 25% |
| Linear TV only / duplicated / digital only | 45.6% / 12.7% / 9.7% |

Linear TV delivers most of the reach. The digital platform adds **9.7 points of exclusive reach**: households the linear campaign didn't reach, mostly younger ones.

### Block 2: Buyer profile

![Buyer segments](figures/02a_buyer_segments.png)
![Profile index](figures/02b_profile_index.png)

The heavy / medium / light / non-buyer mix is similar across audiences. Reached households include slightly more heavy Brand A buyers (13–14% vs 11% among households not reached). The profile index shows the real difference: exposed households are **93% more likely to be 55+**, watch 52% more TV, and were **already spending 8% more on Brand A** before the campaign. Any exposed-vs-control comparison has to correct for that.

### Block 3: Purchase KPIs, exposed vs control, post vs pre

![KPI index](figures/03_kpi_index.png)

The table shows the index post vs pre for each group, and the ratio between the two in the last column.

| KPI | Exposed: pre → post | Control: pre → post | Index exposed vs control |
|---|---|---|---|
| Penetration | 49.7% → 53.2% | 48.9% → 46.6% | **112** |
| Total value (€000, projected) | 6,977 → 8,008 | 3,037 → 2,995 | **116** |
| Frequency (acts per buyer) | 1.98 → 2.12 | 1.88 → 1.94 | 104 |
| Spend per buyer | €6.66 → €7.15 | €6.25 → €6.47 | 104 |
| Spend per act | €3.36 → €3.37 | €3.32 → €3.34 | 100 |
| Loyalty (Brand A share of buyers' category spend) | 46.9% → 50.9% | 44.3% → 43.4% | **111** |

The campaign worked mainly through **more buyers and more loyalty**, not through a higher spend per act. (Price is fixed in this simulation, so spend per act doesn't move. Real data would also show promotions here.)

#### From index to lift: correcting for who was reached

The index table compares groups that differ before the campaign starts. Three ways to estimate the lift per exposed household:

![Penetration lift](figures/04_lift_penetration.png)
![Spend lift](figures/05_lift_spend.png)

| Method | Penetration lift | Brand A spend lift per exposed household (12 weeks) |
|---|---|---|
| Naive: exposed vs control, post only | +6.6 pts (4.9 to 8.4) | +€0.79 (0.59 to 0.98) |
| Difference-in-differences (DiD) | +5.7 pts (3.5 to 8.3) | +€0.53 (0.33 to 0.75) |
| **Propensity-matched DiD** | **+5.8 pts (2.7 to 7.0)** | **+€0.46 (0.25 to 0.70)** |
| *Simulated truth* | *+3.6 pts* | *+€0.50* |

How propensity-matched DiD works: each exposed household is matched to 5 similar control households on age, region, social class, children, household size, total TV hours and *pre-period buying*. Balance check: all standardised differences end up below 0.03 ([`results/04_balance_check.csv`](results/04_balance_check.csv)).

- **Spend:** the naive gap overstates the lift by about 60%. Matching brings it close to the truth.
- **Penetration:** this panel happens to overshoot with every method. The truth is still inside the matched interval. That's normal sampling noise on a yes/no KPI, and a reason to report intervals, not just point estimates.

### Block 4: Vs competition

![Vs competition](figures/06_vs_competition.png)

Among exposed households, Brand A gained **+4.1 points of value share** and **+3.5 points of relative penetration** (Brand A buyers as % of category buyers). It took that mainly from Brand B and Brand C. Among control households, Brand A lost 1.4 points of value share, mostly to private label. That's the market trend the campaign had to work against.

### Frequency

![Frequency response](figures/07_frequency_response.png)

Lift is positive in every frequency band, but per-band intervals are wide and overlap. A reliable frequency curve needs more households or several campaigns pooled together.

---

## 4. Commercial translation

Projected to an assumed universe of 3.1M households, using the matched DiD estimates:

| | Value |
|---|---|
| Exposed households | ≈ 2.1M |
| Incremental Brand A sales, 12 weeks (retail value) | ≈ **€0.97M** (95% CI €0.54M to €1.47M) |
| Same figure using the naive comparison | ≈ €1.66M (overstated by about 70%) |
| Incremental Brand A buyers | ≈ 120,000 (based on the penetration estimate, which runs high in this panel) |
| Assumed media cost | €180,000 |
| Retail sales per € of media | ≈ **€5.4** |

These are consumer sales at retail prices, not the advertiser's profit. The universe and media cost are assumptions: change them at the top of `R/analyse.R`.

## 5. Limits, and what I'd add

- **Not randomised.** Matching only corrects for what the panel records. If heavy viewers differ in ways it doesn't record, some bias remains.
- **Sample size.** A regional sub-sample of a national panel can be much smaller than 12,000 households. Check base sizes per campaign before reporting.

To strengthen the evidence:
- **Geo holdouts:** vary campaign weight by region. That gives the closest thing to randomisation TV allows.
- **Synthetic control:** build a weighted mix of control households or regions that tracks the exposed group's weekly buying before the campaign.
- **MMM calibration:** use the measured lift to calibrate the TV coefficient in a marketing-mix model. In the other direction, use the MMM's saturation curve to plan frequency.
- **Benchmarks:** pool campaigns into norms of lift by category and frequency.

---

## Run it

Requires R (≥ 4.1) with **ggplot2** and **scales**.

```r
install.packages(c("ggplot2", "scales"))
```

```bash
# from the repo root
Rscript R/simulate_panel.R        # data/purchase_panel.csv   (optional args: n_households seed)
Rscript R/analyse.R               # Blocks 1-4, lift, frequency, commercial -> results/, figures/
```

```
├── data/purchase_panel.csv    simulated household purchase panel with exposure
├── R/
│   ├── simulate_panel.R       simulator (true effect and biases built in)
│   └── analyse.R              the four blocks + lift + commercial translation
├── results/                   every table as CSV
└── figures/                   every chart above
```

Columns starting with `_true_` hold the simulated ground truth. They're used only for validation and would never exist in a real study.
