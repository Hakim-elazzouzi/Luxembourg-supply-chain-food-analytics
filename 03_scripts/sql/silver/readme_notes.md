# Notes for the README update

To add to the main README once the Gold layer and dashboard are finished.

## Egg conversion

FAOSTAT reports hen eggs in tonnes (`t`) and in thousands of eggs (`1000 No`). Tonnes are used wherever they exist. Where only a count exists, it is converted:

$$factor_c = \frac{1}{n}\sum_{y=1}^{n}\frac{tonnes_{c,y}}{thousand\ eggs_{c,y}}$$

$$production\ tonnes = thousand\ eggs \times factor_c$$

`c` is the country and `y` runs over the `n` years that report both units.

| Country | Factor (t per 1,000 eggs) | Egg weight | Converted years |
|---|---|---|---|
| Belgium | 0.06260 | about 62.6 g | 2018-2024 (7 rows) |
| France | 0.06069 | about 60.7 g | 2018-2023 (6 rows) |

Example, Belgium 2018: 1,722,753 × 0.06260 = 107,844 tonnes.

66 duplicate count rows are dropped (597 rows in Bronze, 531 in Silver).

## Limitations

- Converted egg values are estimates: egg weight is assumed stable after 2017.
- France has no egg data for 2024, so its 2024 Dairy & Eggs is milk only.
- Some French and German import and producer price values are confidential and excluded.
- Imports by partner show where goods were shipped from, not necessarily where they were produced.

## Question to add at the Gold layer

How did food price changes differ along the supply chain, from farm to shop (ACPI, PPI, IPI, HICP)? The full chain exists only for France, Germany and the EU-27.

## To update at the end

- Row counts and periods (new data)
- Key findings and dashboard screenshots
- "How it was built" (Bronze, Silver, Gold)
- Repository structure
