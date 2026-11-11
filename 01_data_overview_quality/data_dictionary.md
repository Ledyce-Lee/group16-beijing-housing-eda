# Data lineage and variable definitions

The versioned Mark workbook is restored from the parts in `data/mark/`. The Kaggle input is Ruiqurm’s version 2 `new.csv`, stored as `data/kaggle/new.csv.gz`. The workbook archive retains the original cell text for the 36 named fields and records the Excel row number as `source_row`. The clean tables use separate source identifiers.

| Dataset | Field | Interpretation |
|---|---|---|
| Mark | `source_row` | Original Excel row and the key for the cell archive, screening ledger and model-row tables |
| Mark | `screen` | First exclusion reason in the screening ledger. 0 retained, 1 outside the date window or invalid date, 2 other use, 3 exact duplicate, 4 price interval, 5 other unusable price, 6 invalid floor area, 7 outside bounds |
| Mark | `year`, `month`, `day`, `month_only` | Observed sale year and month. Day is missing for month-only dates |
| Mark | `total_wan`, `total_m`, `area`, `unit_price` | Exact sale price in CNY 10,000 or CNY million, gross floor area in m², and CNY per gross m² rounded to 0.01 |
| Mark | `annual_median`, `high_price` | Annual median among all eligible Mark sales and indicator for exceeding that median |
| Mark | `district`, `area_name`, `business`, `community` | Recorded geography. `area_name` is the English display label and retains Yizhuang Development as a separate area |
| Mark | `community_id`, `community_year` | Composite of recorded area, business area and community, then grouped with sale year |
| Mark | `rooms`, `construction_year`, `age` | Bedroom groups 1, 2, 3 and 4 or more. Building age is sale year less valid construction year |
| Mark | `stories`, `floor_band`, `has_elevator` | Total storeys, recorded bottom/low/middle/high/top floor band, and elevator indicator |
| Mark | `reno` | Other or unspecified, simple, finished, or unfinished. The final three categories are named renovation levels |
| Mark | `orientation`, `orientation_group`, `faces_south` | Recorded Chinese direction text, exact north only / south only / north and south / other direction grouping, and indicator for any south-facing direction |
| Mark | `building_form` | Recorded slab, tower, mixed slab/tower or bungalow form |
| Kaggle | `id`, `cid`, `district`, `subway` | Source transaction ID, community identifier, district code and recorded subway indicator |
| Kaggle | `model_sample` | Common usable covariates for the three subway specifications |

Model-row DTA files point to the source-cleaned tables by `source_row` or `id`. The Mark analysis tables use 2011–2020. The screening ledger records all workbook rows and assigns the 2010 records to screen 1. The start-year audit counts eligible records by area in 2010 and 2011 under the same dwelling, price and floor-area rules. The bounds table gives separate counts for price and area screens, including overlaps. The uncompressed workbook-cell CSV used by Stata is temporary, and the compressed copy here has the same contents.

The distance section retains `source_row`, `distance_km` and `distance_band` in `distance_measures.dta`. The approximate kilometres are calculated from the workbook longitude and latitude using the Tian'anmen reference point (116.397499° E, 39.908722° N). Model-row files use the same transaction key. The recorded area-by-year identifier restricts the local distance analysis to area-years containing both comparison bands.
