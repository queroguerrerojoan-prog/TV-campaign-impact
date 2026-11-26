# TV campaign impact: from audience to purchase

**Did a linear TV campaign make people buy the brand?** This repo is a worked case study, written in R, of the *campaign impact* measurement a Data & Measurement company offers a TV channel. It links which households saw a linear TV campaign with what those same households bought before and after it. It follows the four blocks of a standard campaign-impact output, then adds the methods needed to turn an exposed-vs-control comparison into a credible lift estimate.

> **All data in this repo is simulated.** The structure mirrors a purchase-panel campaign study (household purchase panel combined with linear TV audience data). None of it is real channel, panel or advertiser data. The advertiser is anonymised as **Brand A**, a traditional packaged-food brand competing with Brand B, Brand C and private label. Because the data is simulated, the *true* campaign effect is known, so every method can be checked against it.

---

## 1. Business question

Audience ratings show how many people a campaign **reached**. They don't show whether it made anyone **buy**. For each linear TV campaign, the channel's commercial team wants to show advertisers:

1. **Who** saw it, and how often
2. Whether exposed households **bought more** Brand A than they would have otherwise
3. Whether Brand A **gained against competitors**
4. **How much** that is worth in sales

## 2. Data

| Source | What it holds | In this repo |
|---|---|---|
| **Household purchase panel** | Every FMCG purchase scanned by panel households. Demographics: region, social class, age, children, household size | `data/purchase_panel.csv`: 12,000 households, 12 weeks pre + 12 weeks post, Brand A / B / C / private label |
| **Linear TV audience** | Campaign spots each household had the opportunity to see on the channel during the 4 campaign weeks | `ots`: opportunities to see per household. `exposed` = at least one |
| **Purchase KPIs** | % penetration, average spend, frequency, spend per act, loyalty, % value, % volume | Computed in Blocks 3 and 4 |

Two realistic traps are built into the simulation on purpose:

- **Heavy-viewer bias.** Heavy viewers of the channel are older, more often outside the metro area, and already favour Brand A.
- **Non-parallel trends.** Younger shoppers drift to private label in the post period, whether or not they saw the ad. Most of them aren't reached by the campaign.

---

## 3. Results by block

### Block 1: Reach & frequency

![Frequency](figures/01_frequency.png)

| | Value |
|---|---|
| Reach, all households | **59%** |
| Reach, target (Brand A buyers before the campaign) | 60% |
| Average frequency among reached households | 2.2 OTS |
| GRPs | ≈128 |
| Effective reach (3+ OTS) | 17% |

### Block 2: Buyer profile

![Buyer segments](figures/02a_buyer_segments.png)
![Profile index](figures/02b_profile_index.png)

The heavy / medium / light / non-buyer mix is similar for reached and non-reached households (heavy buyers 12.6% vs 11.5%). The profile index shows the real difference: reached households are **2.3× more likely to be 55+**, watch 60% more TV, and less often have children. Any exposed-vs-control comparison has to correct for that.

### Block 3: Purchase KPIs, exposed vs control, post vs pre

![KPI index](figures/03_kpi_index.png)

The table shows the index post vs pre for each group, and the ratio between the two in the last column.

| KPI | Exposed: pre → post | Control: pre → post | Index exposed vs control |
|---|---|---|---|
| Penetration | 50.5% → 53.7% | 49.1% → 48.2% | **108** |
| Total value (€000, projected) | 6,100 → 7,185 | 4,055 → 4,011 | **119** |
| Frequency (acts per buyer) | 1.96 → 2.14 | 1.94 → 1.96 | 108 |
| Spend per buyer | €6.58 → €7.29 | €6.54 → €6.58 | 110 |
| Spend per act | €3.35 → €3.40 | €3.37 → €3.36 | 102 |
| Loyalty (Brand A share of buyers' category spend) | 46.0% → 49.7% | 44.9% → 43.2% | **112** |

The campaign worked through **more buyers, buying more often, and more loyally**, not through a higher spend per act. (Price is fixed in this simulation. Real data would also show promotions here.)



### Block 4: Vs competition

![Vs competition](figures/06_vs_competition.png)

Among exposed households, Brand A gained **+4.5 points of value share** and **+3.8 points of relative penetration** (Brand A buyers as % of category buyers). It took that from Brand B, private label and Brand C. Among control households, Brand A lost 1.4 points of value share, mostly to private label. That's the market trend the campaign had to work against.



## 4. Commercial translation

Projected to an assumed universe of 3.1M households, using the matched DiD estimates:

| | Value |
|---|---|
| Exposed households | ≈ 1.84M |
| Incremental Brand A buyers | ≈ 82,000 |
| Incremental Brand A sales, 12 weeks (retail value) | ≈ **€0.98M** (95% CI €0.43M to €1.54M) |
| Same figure using the naive comparison | ≈ €1.36M (overstated by about 40%) |
| Assumed media cost | €180,000 |
| Retail sales per € of media | ≈ **€5.5** |

These are consumer sales at retail prices, not the advertiser's profit. The universe and media cost are assumptions: change them at the top of `R/analyse.R`.

## 5. Limits, and what I'd add

- **Not randomised.** Matching only corrects for what the panel records. If heavy viewers differ in ways it doesn't record, some bias remains.
- **Sample size.** A regional sub-sample of a national panel can be much smaller than 12,000 households. Check base sizes per campaign before reporting.

To strengthen the evidence:
- **Geo holdouts:** vary campaign weight by region. That gives the closest thing to randomisation TV allows.
- **Synthetic control:** build a weighted mix of control households or regions that tracks the exposed group's weekly buying before the campaign.
- **MMM calibration:** use the measured lift to calibrate the TV coefficient in a marketing-mix model. In the other direction, use the MMM's saturation curve to plan frequency.
- **Benchmarks:** pool campaigns into norms of lift by category and frequency.

## 6. Conclusions

These conclusions apply to this simulated case, but they show the kind of story the analysis lets a TV channel tell an advertiser.

1. **The campaign reached the brand's own buyers.** It reached 59% of all households and 60% of households that already bought Brand A. Frequency was low, though: only 17% of households saw the ad 3 or more times.
2. **Exposed households bought more Brand A.** Compared with households that didn't see the campaign, their total Brand A value grew 19% more, penetration 8% more and loyalty 12% more. The growth came from more buyers buying more often, not from higher prices.
3. **Brand A won share from competitors.** Among exposed households it gained 4.5 points of value share. Among households that weren't reached it lost 1.4 points, mostly to private label. Without the campaign, Brand A would most likely have lost share.
4. **The campaign generated about €1M in extra sales.** That's roughly €5.5 of retail sales per € of media. These are retail sales, not profit, and the range is wide (€0.43M to €1.54M). It's a solid positive result, not a precise figure.
5. **Raw comparisons overstate the effect.** The people reached were older, heavier TV viewers who already liked the brand. A simple exposed-vs-control comparison puts the extra sales at €1.36M, about 40% too high. Comparing each group with its own pre-campaign buying, and matching similar households, gives a figure an advertiser can trust.

**What this means for the channel's commercial team:**
- **Use it in sales conversations.** Show advertisers what a campaign sold, not just how many people it reached.
- **Improve the plan.** Building more frequency, and reaching younger households and families, is where a future campaign could add value.
- **Make the evidence stronger.** Add a regional holdout or MMM calibration so the result holds up to scrutiny.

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
├── data/purchase_panel.csv    simulated household purchase panel with linear TV exposure
├── R/
│   ├── simulate_panel.R       simulator (true effect and biases built in)
│   └── analyse.R              the four blocks + lift + commercial translation
├── results/                   every table as CSV
└── figures/                   every chart above
```

Columns starting with `_true_` hold the simulated ground truth. They're used only for validation and would never exist in a real study.
