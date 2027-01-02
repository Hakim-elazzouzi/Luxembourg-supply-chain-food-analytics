# Data Limitations and Lessons Learned

## Missing data

| What | Detail | How it is handled |
|---|---|---|
| Import price index (IPI) | None for Luxembourg or Belgium | Price transmission covers France and Germany only |
| Producer price index (PPI) | None for Luxembourg | Farm to shop compares farm and shop only |
| Confidential values (`C`) | 490 rows: France IPI 310, France PPI 120, Germany IPI 60 | Excluded in Silver, never filled |
| Oils & Fats production | Ends in 2017 | Blank, not zero |
| Fish & Seafood, Bread & Bakery, Coffee & Tea | No production series in this project | Shown as 0% self-sufficiency |
| France eggs | No data for 2024 | 2024 dairy is milk only |
| Production years | End in 2024 | Self-sufficiency stops at 2024 |

## How to read the results

- **Price indices** (2025 = 100) compare change, not price level.
- **Latest year:** 2026 is partial, so it is not compared with full years.
- **Self-sufficiency** is directional: FAOSTAT items and trade chapters do not cover identical goods. Above 100% means a net exporter.
- **Trade partners** show the shipping country. Some food from Belgium may originate elsewhere.
- **Mirror data:** one country's exports may not equal the other's imports.
- **Product groups:** Bread & Bakery includes flour, malt and starch. Its price index, like Coffee & Tea, is a simple average of sub-indices.
- **Pass-through (0.41):** consumer price points per 1 point of import price change.
- **Correlation (0.60):** a score from -1 to +1, not a percentage. Its square (0.36) is the share of variation explained by a straight line, not proof of cause.
- **Point:** percentage point, for example from 3% to 4%.
- **EU-27** includes Luxembourg.

## Problems solved during the build

| Problem | Solution |
|---|---|
| Three different product classifications | One shared list of product groups |
| Partner `WORLD` would double count | Use `WORLD` for totals, exclude it from partner views |
| Trade in 100 kg, production in tonnes | Convert trade to tonnes |
| Euros and quantity on separate rows | One row per trade with two columns |
| Eggs in two units | Tonnes first, convert counts only when needed |
| Labels containing commas broke the CSV load | `BULK INSERT` with `FORMAT = 'CSV'` |
| Several source products per group multiplied rows | Facts aggregated to one row per key in Gold |
| Yearly production, monthly trade | Aggregate to year before joining; `Dim_Year` in Power BI |
| Lost `Dim_Year` link made self-sufficiency wrong | Relationship restored and checked against known values |
| Import card summed four countries | Luxembourg filter added |
