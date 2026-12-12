# Olist Data Warehouse

A Data Warehouse built from the **Olist Brazilian E-Commerce dataset** (approximately 100,000 orders, 2016–2018), using a **Bronze / Silver / Gold architecture**, a **star schema data model**, data quality tests, and dbt lineage.

**Tech Stack:** Python · PostgreSQL 16 · dbt · SQL · Docker · Docker Compose · Power BI · Git

---

## Project Overview

The goal of this project is to transform 9 raw CSV files into reliable, structured, and analytics-ready data.

The Data Warehouse enables business analysis through questions such as:

- What is the monthly revenue by product category?
- Which sellers and Brazilian states generate the highest sales?
- What is the average delivery time and the percentage of delayed orders?

## Architecture

```text
                 Olist CSV Dataset
                        |
                        v
               Python Data Ingestion
                        |
                        v
                PostgreSQL - Bronze
                        |
                        v
                  dbt Transformations
                        |
              +---------+---------+
              |                   |
              v                   v
        PostgreSQL - Silver   PostgreSQL - Gold
          7 SQL Views          5 SQL Tables
                                  |
                                  v
                              Power BI
```

### Data Layers

| Layer | Description | Technology |
|---|---|---|
| **Bronze** | Raw ingestion of the 9 CSV files, preserving values as strings | Python, Pandas, SQLAlchemy |
| **Silver** | 7 staging models with cleaned data, corrected types, and deduplicated reviews | dbt Views |
| **Gold** | Analytics-ready dimensional star schema | dbt Tables |

### Star Schema

```text
 dim_customer ─┐
 dim_product  ─┼──> fact_sales <── dim_date
 dim_seller   ─┘
```

- **Fact table grain:** One row per order item.
- **Measures:** `price`, `freight_value`, `total_item_value`, `delivery_delay_days`.
- **Degenerate dimensions:** `order_id` and `order_status`.
- **Surrogate keys:** `customer_key`, `product_key`, `seller_key`, `date_key`.



## Technical Decisions

- **Bronze stored as text (`dtype=str`):** Preserves source values; data typing is handled in Silver.
- **`customer_unique_id` instead of `customer_id`:** A customer may have different `customer_id` values across orders.
- **Deduplicated reviews:** When multiple reviews exist for an order, the most recent one is retained.
- **Missing product categories:** Replaced with `unknown`.
- **Payments excluded from `fact_sales`:** An order can have multiple payments; joining them directly could duplicate sales amounts.
- **Idempotent ingestion:** The Python script uses `TRUNCATE` to reload existing tables without dropping them or conflicting with dbt views.

## Data Quality

Data quality tests are declared in `models/marts/_marts.yml` and in the project's SQL test files.

They include:

- `unique` and `not_null` constraints on keys.
- `relationships` tests to verify fact-to-dimension relationships.
- `accepted_values` tests for `order_status`.
- Custom SQL tests for positive prices and `total_item_value = price + freight_value`.

---

## Project Structure

```text
olist-warehouse/
│
├── data/
│   └── raw/                       # Olist CSV files
│
├── ingestion/
│   ├── load_bronze.py             # Load CSV files into Bronze
│   └── test_connexion.py          # Database connection test
│
├── olist_dbt/
│   ├── models/
│   │   ├── staging/               # Silver staging models
│   │   └── marts/                 # Gold dimensional models
│   ├── macros/
│   │   └── generate_schema_name.sql
│   └── tests/                     # Custom SQL tests
│
├── dbt_profiles/
│   └── profiles.yml               # Docker dbt connection profile
│
├── docs/
│   └── lineage.png
│
├── .env.example                   # Environment configuration template
├── .dockerignore
├── .gitignore
├── Dockerfile                     # Python ingestion image
├── Dockerfile.dbt                 # dbt image
├── docker-compose.yml              # Multi-container orchestration
├── requirements-ingestion.txt
├── requirements-dbt.txt
└── README.md
```

---

# Running the Project with Docker

The project uses Docker to containerize the Python ingestion process, dbt transformations, and PostgreSQL database.

## Prerequisites

- Docker Desktop
- Docker Compose
- Git

## 1. Clone the Repository

```bash
git clone https://github.com/HamzaBz04/olist-warehouse.git
cd olist-warehouse
```

## 2. Configure Environment Variables

Create a `.env` file at the project root using `.env.example` as a template.

Configure the following variables:

```env
DB_USER=your_username
DB_PASSWORD=your_password
DB_NAME=olist
DB_HOST=localhost
DB_PORT=5433
```

Use your own PostgreSQL credentials. Never commit the `.env` file to GitHub.

## 3. Prepare the Dataset

Download the Brazilian E-Commerce Public Dataset by Olist from Kaggle.

Place the 9 CSV files inside:

```text
data/raw/
```

## 4. Build Docker Images

Build the Python ingestion image:

```bash
docker build -t olist-python:1.0 .
```

Build the dbt image:

```bash
docker build -t olist-dbt:1.0 -f Dockerfile.dbt .
```

## 5. Create the Persistent Database Volume

```bash
docker volume create olist_data
```

This volume stores PostgreSQL data independently of the database container.

## 6. Start PostgreSQL

```bash
docker compose up -d postgres
```

PostgreSQL is exposed on host port `5433` and listens on port `5432` inside the Docker network.

## 7. Run Data Ingestion

```bash
docker compose run --rm ingestion
```

The ingestion script loads the CSV files into the PostgreSQL Bronze schema.

## 8. Verify dbt Configuration

```bash
docker compose run --rm dbt dbt debug
```

This checks the dbt project configuration and PostgreSQL connection.

## 9. List dbt Models

```bash
docker compose run --rm dbt dbt ls
```

## 10. Execute dbt Transformations

```bash
docker compose run --rm dbt dbt run
```

This builds the Silver views and Gold tables.

The current implementation contains:

- 7 Silver staging views.
- 5 Gold dimensional tables.
- 12 dbt models in total.

## 11. Run Data Quality Tests

```bash
docker compose run --rm dbt dbt test
```

This executes the tests defined in the dbt project.

---

## Useful Docker Commands

| Command | Description |
|---|---|
| `docker compose ps` | List project containers |
| `docker compose logs` | Display service logs |
| `docker compose up -d` | Start services in the background |
| `docker compose stop` | Stop services |
| `docker compose start` | Restart stopped services |
| `docker compose down` | Stop and remove project containers |
| `docker volume ls` | List Docker volumes |

**Important:** The PostgreSQL data is persisted in the external volume `olist_data`. Do not remove this volume when stopping or updating the containers.

---

## Running Locally (Without Docker)

The project can also be executed locally with Python, PostgreSQL, and dbt installed.

### 1. Create a Virtual Environment

```bash
python -m venv venv
```

Activate it on Windows:

```bash
venv\Scripts\activate
```

Install the ingestion dependencies:

```bash
pip install -r requirements-ingestion.txt
```

### 2. Configure PostgreSQL

Create the database and schemas:

```sql
CREATE DATABASE olist;
```

Then, connected to the `olist` database:

```sql
CREATE SCHEMA bronze;
CREATE SCHEMA silver;
CREATE SCHEMA gold;
```

Configure your local `.env` file.

### 3. Run Ingestion

```bash
python ingestion/load_bronze.py
```

### 4. Execute dbt

Configure the local dbt profile in `~/.dbt/profiles.yml`, then:

```bash
cd olist_dbt
dbt debug
dbt run
dbt test
```

---

## Example Analytical Query

Monthly revenue:

```sql
SELECT
    d.year,
    d.month,
    ROUND(SUM(f.price), 2) AS revenue
FROM gold.fact_sales f
JOIN gold.dim_date d
    ON f.date_key = d.date_key
GROUP BY d.year, d.month
ORDER BY d.year, d.month;
```

---

## Author

**Hamza Bouazza**

GitHub: [HamzaBz04](https://github.com/HamzaBz04)

