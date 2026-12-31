# E-commerce Customer Analysis

An end-to-end analysis of online retail transactions using Python, MySQL, Excel and Power BI. The project examines sales performance, monthly trends, products, markets and customer behavior, with RFM segmentation to support retention planning.

## Project results

The analysis covers 1 December 2009 to 9 December 2011. Revenue is shown in GBP, following the sterling unit prices documented for Online Retail II.

| KPI | Result |
|---|---:|
| Qualifying sales revenue | £20,465,198.37 |
| Orders | 40,076 |
| Identifiable customers | 5,878 |
| Units sold | 11,205,129 |
| Average order value | £510.66 |

The United Kingdom was the largest revenue market. The monthly view shows stronger sales late in the year. December 2011 contains only nine days of data, so comparisons with full months need care.

## Customer segmentation

RFM measures recency in days since the last qualifying purchase, frequency as distinct invoices and monetary value as qualifying sales revenue. The snapshot covers customers with known IDs.

| Segment | Customers | Revenue | Avg. recency (days) | Avg. orders |
|---|---:|---:|---:|---:|
| At Risk | 1,896 | £1,024,595.61 | 446.3 | 1.5 |
| Champions | 361 | £108,732.49 | 27.8 | 1.4 |
| Lost / Low Engagement | 22 | £120,131.80 | 496.3 | 14.4 |
| Loyal Customers | 562 | £537,892.50 | 87.7 | 1.5 |
| Needs Attention | 1,632 | £3,667,729.75 | 148.1 | 5.8 |
| Recent Customers | 1,405 | £11,915,722.10 | 20.3 | 16.3 |
| **Overall** | **5,878** | **£17,374,804.25** | **201.9** | **6.3** |

At Risk is the largest segment by count, at 32.3% of identifiable customers. Recent Customers accounts for 68.6% of identified customer revenue. The Lost / Low Engagement group averages 14.4 orders, so the segment rules and handling of tied scores should be reviewed before using these labels for campaigns.

## Approach

- **Python** — Prepare data and inspect missing values and data types.
- **MySQL** — Analyze KPIs, monthly revenue, products, countries and customers. Use CTEs, subqueries and window functions for rankings and RFM scoring.
- **Excel** — Build PivotTables, PivotCharts, KPI summaries and slicers.
- **Power BI** — Build an interactive sales report with KPI cards, trend charts, rankings and filters.

## Sales definitions

Qualifying sales have positive quantity and price, exclude invoices beginning with `C` and exclude the `Adjust bad debt` entry. Orders are distinct invoices. Revenue uses the recorded amount or quantity times price when revenue is missing. Customer metrics exclude missing customer IDs. Overall sales can include those rows, which explains the lower RFM revenue total.

These figures measure sales under the stated filters. Returns and costs are not included in the reported revenue and profit cannot be inferred.

## Business recommendations

1. Review demand in complete months before planning seasonal inventory.
2. Check stock descriptions for postage and miscellaneous charges before prioritizing products for replenishment.
3. Validate RFM labels against customer histories, then test retention offers with selected inactive customers.
4. Compare revenue and order value across smaller markets before testing expansion.

## Dashboard previews

### Power BI

![Power BI E-commerce Sales Dashboard](Screenshots/powerbi_dashboard.png)

### Excel

![Excel E-commerce Sales Dashboard](Screenshots/excel_dashboard.png)

## Repository layout

```text
Ecommerce-Customer-Analysis/
├── Dataset/
├── Python/
├── SQL/
├── Excel/
├── PowerBI/
├── Reports/
├── Screenshots/
└── README.md
```

## Dataset and attribution

The project used a Kaggle copy consistent with **Online Retail II**. The exact Kaggle listing should be added when confirmed. The original dataset is credited to Daqing Chen, *Online Retail II* (2012), UCI Machine Learning Repository, [DOI 10.24432/C5CG6D](https://doi.org/10.24432/C5CG6D). UCI lists the dataset under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Environment and compatibility

The project was developed with the versions below. The SQL uses MySQL 8 features including CTEs and window functions.

| Component | Version used |
|---|---|
| MySQL Server | 8.0.46 |
| Python | 3.12.8 |
| Microsoft Excel | 2508 |
| Power BI Desktop | 2.153.1260.0 |

Python package versions have not yet been recorded. Capture the dependencies from the environment used for the notebook in `Python/requirements.txt` before publishing.

### Set up Python

After preparing `Python/requirements.txt`, create a virtual environment in the project folder and install the recorded dependencies. On Windows PowerShell

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r Python/requirements.txt
```

To prepare `requirements.txt`, use the Python environment that ran the notebook. Record the packages the notebook imports and their exact versions. If it ran in a dedicated virtual environment, `python -m pip freeze > Python/requirements.txt` can capture that environment. Avoid including unrelated packages from a shared environment. Include the notebook runtime dependency if needed.

The recorded versions are a starting point for reproducing the analysis. If you use different versions, rerun the notebook and SQL and compare the KPIs below. Check the report connections after opening Excel or Power BI.

## Reproducing the analysis

1. Obtain the dataset from the source above and prepare it using the Python workflow.
2. Import the cleaned data into MySQL as `ecommerce_sales` and run the SQL analysis against your database.
3. Refresh the Excel and Power BI reports using your local data source. Update connection settings for your environment.
4. Compare the unfiltered dashboard KPIs with the results above.

Keep database credentials out of the repository. Dashboard screenshots and report files are in `Screenshots/` and `Reports/` respectively.
