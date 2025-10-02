# Pensions: Demography vs “Generosity” in the UK and Japan

**Question.** How much of the rise (or fall) in public pension spending is due to ageing, and how much is due to policy choices?

**Short answer.** Since 2000, ageing has pushed spending up in both the UK and Japan. But policy generosity moved in opposite directions: the UK gradually tightened while Japan expanded. By the 2020s this left a small negative wedge in the UK and a much larger negative wedge in Japan.

---

## Why this matters

- Pension pressures are often blamed entirely on demographics. This project separates what ageing explains from what policy explains, so debates focus on choices rather than inevitabilities.  
- Comparing the UK and Japan is especially instructive. Both are ageing societies, but their policy responses and fiscal outcomes are very different.

---

## What the analysis does (method in brief)

We build a **demography-only counterfactual** for each country:

- Let `spend_t` be public old-age pension spending (% GDP) and `dep_t` the old-age dependency ratio.  
- Define **base generosity** as `g0 = spend_base / dep_base` using the nearest available year to 2000.  
- Construct a counterfactual path:  
  `cf_spend_t = dep_t × g0`  
  (this shows what spending would look like if generosity had stayed constant).  
- The **wedge** is `spend_t − cf_spend_t` (in percentage points of GDP).  
- Between the base year and the latest available year, the total change can be decomposed into:  
  `Δspend = Δdemography + Δgenerosity`.

We use the **World Bank WDI** for the old-age dependency ratio and the **OECD SOCX** database for public old-age spending.

---

## Key figures

<div align="center">

### Wedge over time
<img src="figures/figA_wedge.jpg" alt="Wedge: Actual minus Demography-only" width="85%">

### Signal vs noise (5-yr average vs annual)
<img src="figures/figB_wedge_smooth.jpg" alt="Wedge: 5-year average vs annual" width="85%">

</div>

<div align="center">

### Actual vs Demography-only paths
<img src="figures/figC_actual_vs_demo.jpg" alt="Actual vs counterfactual spending paths" width="85%">

### Decomposition (base to latest)
<img src="figures/figD_decomposition.jpg" alt="Decomposition bars: demography, generosity, total" width="85%">

</div>

---

## Findings (what the charts show)

- **Ageing pressure is real but not destiny.**  
  Demography pushes spending upward in both countries. The net outcome depends on policy.  

- **Japan: expanding generosity on top of ageing.**  
  Japan’s wedge turns sharply negative after 2010. Actual spending rises less than the demography-only path in early years, then more later. The decomposition shows a large demography effect and a strongly negative generosity effect. Policy initially dampened ageing pressure and later reinforced it.  

- **United Kingdom: mild tightening.**  
  The UK’s wedge drifts slightly negative during the 2010s and 2020s. This points to policy restraint, such as indexation rules and eligibility changes, offsetting part of the ageing push. The overall change is small compared with Japan.  

- **Timing matters.**  
  The smoothed wedge highlights cycles around 2008–2012. Fiscal consolidation and stimulus periods show up as temporary generosity shifts, especially in the UK.  

**Takeaway.** It is incomplete to say pensions are just about demography. Policy choices such as uprating formulas, retirement age, and eligibility rules significantly shape fiscal paths, even in ageing societies.

---

## Independent reflections

1. **Indexation rules are more powerful than one-off reforms.**  
   Durable changes to uprating rules (for example, linking to prices or wages) shift the entire spending path more predictably than occasional reforms.  

2. **The dependency ratio is only a proxy.**  
   Labour market participation of older workers, immigration, and productivity growth all affect the denominator of % GDP and therefore the pressure on schemes. These are channels that policy can influence.  

3. **Japan as a lesson for other ageing countries.**  
   When demographic pressures are strong, even small generosity shifts compound over time. Whether the aim is sustainability or adequacy, rule design and credibility matter more than headline replacement rates.  

---

## Limitations

- **This is an accounting decomposition, not a causal estimate.**  
  It shows how spending can be split into demography and generosity effects. It does not prove causality.  

- **Coverage and comparability.**  
  SOCX data aggregate public old-age spending. Differences in programme design, private schemes, and tax expenditures are not included.  

- **Base-year choice matters.**  
  We anchor to the nearest year to 2000 if exact 2000 data is missing (this is disclosed in the charts). Alternative anchors shift levels but not usually the direction.  

- **% GDP denominator effects.**  
  Spending as a share of GDP moves with recessions and booms, even if pension benefits and beneficiaries stay the same.  

- **Distributional issues are not captured.**  
  Adequacy, inequality, and cohort fairness are not part of this analysis but are critical in policy debates.  

---
