# DAX Measures

All measures of the Power BI report, built on the `gold` views (columns renamed in Power Query).

## 1. Prices

Price indices use 2025 = 100: they show price change, not price level. Filter to one product group.

### Consumer Price Index (HICP) / Import Price Index (IPI)
Average shop price index and import price index. IPI exists only for France, Germany and the EU-27.
```DAX
Consumer Price Index (HICP) =
CALCULATE ( AVERAGE ( Fact_FoodPrice[IndexValue] ), Fact_FoodPrice[IndexType] = "HICP" )

Import Price Index (IPI) =
CALCULATE ( AVERAGE ( Fact_FoodPrice[IndexValue] ), Fact_FoodPrice[IndexType] = "IPI" )
```

### Consumer Price Change Since 2005 %
How much shop prices rose since 2005.
```DAX
VAR _Base = CALCULATE ( [Consumer Price Index (HICP)], Dim_Year[Year] = 2005 )
RETURN DIVIDE ( [Consumer Price Index (HICP)] - _Base, _Base ) * 100
```

### Price Change Gap vs EU (pp)
Difference with the EU-27 in percentage points. Negative means prices rose less than in the EU.
```DAX
[Consumer Price Change Since 2005 %]
    - CALCULATE ( [Consumer Price Change Since 2005 %],
        REMOVEFILTERS ( Dim_Country ), Dim_Country[CountryCode] = "EU27" )
```

### Consumer / Import Price Change YoY %
Change from the previous year. Blank unless one year is in context. The latest year is partial.
```DAX
Consumer Price Change YoY % =
VAR _Year = SELECTEDVALUE ( Dim_Year[Year] )
VAR _Current = [Consumer Price Index (HICP)]
VAR _Previous = CALCULATE ( [Consumer Price Index (HICP)], Dim_Year[Year] = _Year - 1 )
RETURN IF ( NOT ISBLANK ( _Year ), DIVIDE ( _Current - _Previous, _Previous ) * 100 )

Import Price Change YoY % =
VAR _Year = SELECTEDVALUE ( Dim_Year[Year] )
VAR _Current = [Import Price Index (IPI)]
VAR _Previous = CALCULATE ( [Import Price Index (IPI)], Dim_Year[Year] = _Year - 1 )
RETURN IF ( NOT ISBLANK ( _Year ), DIVIDE ( _Current - _Previous, _Previous ) * 100 )
```

## 2. Production and self-sufficiency

### Total and Converted Production (Tonnes)
All production, and the part estimated from egg counts.
```DAX
Total Production (Tonnes) = SUM ( Fact_Production[ProductionTonnes] )
Converted Production (Tonnes) = SUM ( Fact_Production[ConvertedTonnes] )
```

### Self-Sufficiency %
Production / (production + imports - exports). 100% covers own consumption; above 100% means net exporter.
Groups without a FAOSTAT series show 0%. A missing year is blank, not 0. Data stops at 2024.
With several years selected, it is the ratio of the totals.
```DAX
Self-Sufficiency % (no year limit) =
VAR _Group = SELECTEDVALUE ( Dim_ProductCategory[ProductGroup] )
VAR _NoProduction = _Group IN { "Fish & Seafood", "Bread & Bakery", "Coffee & Tea" }
VAR _Production = IF ( _NoProduction, 0, [Total Production (Tonnes)] )
VAR _Imports = [Import Tonnes]
VAR _Exports = [Export Tonnes]
RETURN
    IF ( ISBLANK ( _Group ) || ISBLANK ( _Production ), BLANK (),
        DIVIDE ( _Production, _Production + _Imports - _Exports ) * 100 )

Self-Sufficiency % =
CALCULATE ( [Self-Sufficiency % (no year limit)], KEEPFILTERS ( Dim_Year[Year] <= 2024 ) )

Self-Sufficiency % (KPI) =
VAR _Y = MIN ( MAX ( Dim_Year[Year] ), 2024 )
RETURN CALCULATE ( [Self-Sufficiency % (no year limit)],
    REMOVEFILTERS ( Dim_Year ), Dim_Year[Year] = _Y )
```

### Production Tonnes (SQL style)
Shows 0 instead of blank for groups without a production series.
```DAX
VAR _g = SELECTEDVALUE ( Dim_ProductCategory[ProductGroup] )
RETURN IF ( _g IN { "Fish & Seafood", "Bread & Bakery", "Coffee & Tea" }
        && ISBLANK ( [Total Production (Tonnes)] ),
    0, [Total Production (Tonnes)] )
```

## 3. Trade

`WORLD` (key 6) is already the total of all partners. Luxembourg is key 1.

### Imports, exports and balance
Value in euros and quantity in tonnes. A positive balance means net importer.
```DAX
Total Imports (EUR) =
CALCULATE ( SUM ( Fact_Trade[ValueEUR] ),
    Fact_Trade[FlowType] = "IMPORT", Fact_Trade[PartnerCountryKey] = 6 )

Total Exports (EUR) =
CALCULATE ( SUM ( Fact_Trade[ValueEUR] ),
    Fact_Trade[FlowType] = "EXPORT", Fact_Trade[PartnerCountryKey] = 6 )

Import Tonnes =
CALCULATE ( SUM ( Fact_Trade[QuantityTonnes] ),
    Fact_Trade[FlowType] = "IMPORT", Fact_Trade[PartnerCountryKey] = 6 )

Export Tonnes =
CALCULATE ( SUM ( Fact_Trade[QuantityTonnes] ),
    Fact_Trade[FlowType] = "EXPORT", Fact_Trade[PartnerCountryKey] = 6 )

Net Trade Balance (EUR) = [Total Imports (EUR)] - [Total Exports (EUR)]

Net Position =
IF ( [Net Trade Balance (EUR)] > 0, "Net importer",
    IF ( [Net Trade Balance (EUR)] < 0, "Net exporter" ) )

Total Imports YoY % =
VAR _Y = SELECTEDVALUE ( Dim_Year[Year] )
VAR _Cur = [Total Imports (EUR)]
VAR _Prev = CALCULATE ( [Total Imports (EUR)], Dim_Year[Year] = _Y - 1 )
RETURN IF ( NOT ISBLANK ( _Y ), DIVIDE ( _Cur - _Prev, _Prev ) * 100 )
```

### Partners of Luxembourg
`USERELATIONSHIP` activates the partner link. The neighbors are Belgium, France and Germany.
```DAX
LU Imports by Partner (EUR) =
CALCULATE ( SUM ( Fact_Trade[ValueEUR] ),
    Fact_Trade[FlowType] = "IMPORT", Fact_Trade[ReporterCountryKey] = 1,
    Dim_Country[CountryCode] <> "WORLD",
    USERELATIONSHIP ( Fact_Trade[PartnerCountryKey], Dim_Country[CountryKey] ) )

LU Exports by Partner (EUR) =
CALCULATE ( SUM ( Fact_Trade[ValueEUR] ),
    Fact_Trade[FlowType] = "EXPORT", Fact_Trade[ReporterCountryKey] = 1,
    Dim_Country[CountryCode] <> "WORLD",
    USERELATIONSHIP ( Fact_Trade[PartnerCountryKey], Dim_Country[CountryKey] ) )

LU Import Share by Partner % =
DIVIDE ( [LU Imports by Partner (EUR)],
    CALCULATE ( [LU Imports by Partner (EUR)], REMOVEFILTERS ( Dim_Country ) ) ) * 100

LU Imports from Neighbours Share % =
DIVIDE ( [LU Imports by Partner (EUR)],
    CALCULATE ( [Total Imports (EUR)], Dim_Country[CountryCode] = "LU" ) ) * 100

Top Partner =
VAR _t = ADDCOLUMNS ( VALUES ( Dim_Country[CountryName] ), "Val", [LU Imports by Partner (EUR)] )
RETURN CONCATENATEX (
    TOPN ( 1, FILTER ( _t, NOT ISBLANK ( [Val] ) ), [Val], DESC ),
    Dim_Country[CountryName], ", " )

Top Partner Share % =
VAR _t = ADDCOLUMNS ( VALUES ( Dim_Country[CountryName] ), "Val", [LU Imports by Partner (EUR)] )
RETURN DIVIDE ( MAXX ( _t, [Val] ), SUMX ( _t, [Val] ) ) * 100
```

## 4. Price transmission

Each point is one country, product group and year, with X = import price change and Y = consumer price change. Only France and Germany have both. This is an association, not causation, and it says nothing about Luxembourg.

- **Pass-through Slope:** consumer price points per 1 point of import price change.
- **Correlation (r):** -1 to +1, how closely the points follow a line. It is not a percentage.
- **Observations (n):** number of points.

```
slope = (n·ΣXY − ΣX·ΣY) / (n·ΣX² − (ΣX)²)
r     = (n·ΣXY − ΣX·ΣY) / √[(n·ΣX² − (ΣX)²) · (n·ΣY² − (ΣY)²)]
```
```DAX
Pass-through Slope =
VAR _t =
    FILTER (
        ADDCOLUMNS (
            SUMMARIZE ( Fact_FoodPrice, Dim_Country[CountryName],
                        Dim_ProductCategory[ProductGroup], Dim_Year[Year] ),
            "X", [Import Price Change YoY %],
            "Y", [Consumer Price Change YoY %]
        ),
        Dim_Country[CountryName] IN { "Luxembourg", "Belgium", "France", "Germany" }
            && Dim_ProductCategory[ProductGroup] <> "All Food"
            && Dim_Year[Year] <= 2025
            && NOT ISBLANK ( [X] ) && NOT ISBLANK ( [Y] )
    )
VAR _n = COUNTROWS ( _t )
VAR _sx = SUMX ( _t, [X] )
VAR _sy = SUMX ( _t, [Y] )
VAR _sxy = SUMX ( _t, [X] * [Y] )
VAR _sxx = SUMX ( _t, [X] ^ 2 )
RETURN DIVIDE ( _n * _sxy - _sx * _sy, _n * _sxx - _sx ^ 2 )
```

**Import-Consumer Correlation** uses the same table and variables, adds `VAR _syy = SUMX ( _t, [Y] ^ 2 )` and returns:
```DAX
DIVIDE ( _n * _sxy - _sx * _sy,
    SQRT ( ( _n * _sxx - _sx ^ 2 ) * ( _n * _syy - _sy ^ 2 ) ) )
```

**Price Observations (n)** uses the same table and returns `COUNTROWS ( _t )`.

## 5. Data coverage

First and last periods loaded, and whether a selected year is complete.
```DAX
Trade Months Available =
CALCULATE ( DISTINCTCOUNT ( Fact_Trade[DateKey] ), Fact_Trade[PartnerCountryKey] = 6 )

Year Coverage =
IF ( ISBLANK ( [Trade Months Available] ), BLANK (),
    IF ( [Trade Months Available] < 12,
        "Partial year (" & [Trade Months Available] & " months)", "Full year" ) )

Trade First Month =
VAR _k = CALCULATE ( MIN ( Fact_Trade[DateKey] ), REMOVEFILTERS () )
RETURN LEFT ( _k, 4 ) & "-" & RIGHT ( _k, 2 )

Trade Last Month =
VAR _k = CALCULATE ( MAX ( Fact_Trade[DateKey] ), REMOVEFILTERS () )
RETURN LEFT ( _k, 4 ) & "-" & RIGHT ( _k, 2 )

Price Last Month =
VAR _k = CALCULATE ( MAX ( Fact_FoodPrice[DateKey] ), REMOVEFILTERS () )
RETURN LEFT ( _k, 4 ) & "-" & RIGHT ( _k, 2 )

Production Last Year = CALCULATE ( MAX ( Fact_Production[Year] ), REMOVEFILTERS () )
```

## 6. Card labels and colors

Text under the KPI cards, and their colors.
```DAX
Label Self-Sufficiency Year =
IF ( MAX ( Dim_Year[Year] ) > 2024, "Latest data year: 2024", "Data year: " & MAX ( Dim_Year[Year] ) )

Label Price YoY =
VAR _v = CALCULATE ( [Consumer Price Change YoY %],
    Dim_Country[CountryCode] = "LU", Dim_ProductCategory[ProductGroup] = "All Food" )
RETURN IF ( ISBLANK ( _v ), "no previous year",
    IF ( _v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( _v ), "0.0" ) & "% vs previous year" )

Label Gap vs EU =
VAR _g = CALCULATE ( [Price Change Gap vs EU (pp)],
    Dim_Country[CountryCode] = "LU", Dim_ProductCategory[ProductGroup] = "All Food" )
RETURN IF ( ISBLANK ( _g ), "no data",
    IF ( _g >= 0, "▲ rose more than EU-27", "▼ rose less than EU-27" ) )

Label Imports YoY =
VAR _v = CALCULATE ( [Total Imports YoY %], Dim_Country[CountryCode] = "LU" )
RETURN IF ( ISBLANK ( _v ), "no previous year",
    IF ( _v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( _v ), "0.0" ) & "% vs previous year" )

Color Gap vs EU = IF ( [Price Change Gap vs EU (pp)] > 0, "#D85A30", "#1D9E75" )
Color Net Position = IF ( [Net Trade Balance (EUR)] > 0, "#BA7517", "#1D9E75" )
```

## 7. Insight sentences

Sentences that change with the filters.
```DAX
Insight Prices =
VAR _Y = SELECTEDVALUE ( Dim_Year[Year], 2025 )
VAR _Chg = CALCULATE ( [Consumer Price Change Since 2005 %],
    Dim_Country[CountryCode] = "LU", Dim_ProductCategory[ProductGroup] = "All Food" )
VAR _Gap = CALCULATE ( [Price Change Gap vs EU (pp)],
    Dim_Country[CountryCode] = "LU", Dim_ProductCategory[ProductGroup] = "All Food" )
RETURN "Luxembourg food prices rose " & FORMAT ( _Chg, "0" ) & "% between 2005 and " & _Y
    & ", " & FORMAT ( ABS ( _Gap ), "0.0" ) & " pp " & IF ( _Gap >= 0, "more", "less" )
    & " than the EU-27 average."

Insight Partners =
IF ( ISBLANK ( [Top Partner Share %] ), BLANK (),
    [Top Partner] & " supplies " & FORMAT ( [Top Partner Share %], "0" )
    & "% of the food Luxembourg imports from its three neighbours." )

Insight Trade =
VAR _Net = CALCULATE ( [Net Trade Balance (EUR)], Dim_Country[CountryCode] = "LU" )
VAR _Y = SELECTEDVALUE ( Dim_Year[Year], 2025 )
RETURN "In " & _Y & " Luxembourg was a net " & IF ( _Net >= 0, "importer", "exporter" )
    & " of food: " & FORMAT ( ABS ( _Net ) / 1000000, "#,0.0" ) & " million EUR "
    & IF ( _Net >= 0, "more imported than exported.", "more exported than imported." )

Insight Self-Sufficiency =
VAR _Grp = SELECTEDVALUE ( Dim_ProductCategory[ProductGroup], "this category" )
VAR _Y = MIN ( MAX ( Dim_Year[Year] ), 2024 )
VAR _LU = CALCULATE ( [Self-Sufficiency % (KPI)], Dim_Country[CountryCode] = "LU" )
RETURN IF ( ISBLANK ( _LU ),
    "No production series for " & _Grp & " in " & _Y & ": missing data, not zero.",
    "Luxembourg covered " & FORMAT ( _LU, "0" ) & "% of its " & LOWER ( _Grp )
    & " consumption from its own production in " & _Y & "." )

Insight Pass-through =
"Across " & [Price Observations (n)] & " country-category-years (France and Germany), "
    & "a 1 pp rise in import prices goes with a " & FORMAT ( [Pass-through Slope], "0.00" )
    & " pp change in consumer prices (association, not causation)."
```

## 8. Visual titles

Titles that show the selected category and year.
```DAX
Title Self-Sufficiency Map =
"Self-sufficiency (%) by Country: " & SELECTEDVALUE ( Dim_ProductCategory[ProductGroup] )
    & " " & SELECTEDVALUE ( Dim_Year[Year] )

Title Imports Map =
" Where Imports Come From: " & SELECTEDVALUE ( Dim_ProductCategory[ProductGroup] )
    & " " & SELECTEDVALUE ( Dim_Year[Year] )

Title Self-Sufficiency Matrix =
"Self-sufficiency (%) by Category and Country: " & " " & SELECTEDVALUE ( Dim_Year[Year] )

Title Self-Sufficiency Line Chart =
"Self-sufficiency Trend by Country " & SELECTEDVALUE ( Dim_ProductCategory[ProductGroup] )
```
