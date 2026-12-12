-- DuckDB 1.4.4. The signed value is first rounded per cell into exact cents.
SET threads=2;
SET memory_limit='520MB';
SET preserve_insertion_order=false;
CREATE TEMP VIEW src AS
SELECT claim_from_month AS month, hcpcs_code AS code, total_claim_lines AS claim_lines,
       (total_paid::DECIMAL(18,2)*100)::BIGINT AS cents,
       nullif(trim(billing_provider_npi_num),'') IS NOT NULL
       AND nullif(trim(servicing_provider_npi_num),'') IS NOT NULL AS has_both
FROM 'hhs.parquet';
CREATE TEMP TABLE totals AS
SELECT month, count(*) AS cells, sum(cents) AS amount_cents,
       sum(cents) FILTER(WHERE has_both) AS both_ids_cents FROM src GROUP BY month;
CREATE TEMP TABLE chart AS
SELECT month, (totalPaid::DECIMAL(18,2)*100)::BIGINT AS chart_cents FROM read_json('hhs-monthly.json');
COPY (
  SELECT month,'summary' AS kind,'' AS code,cells,amount_cents,both_ids_cents,chart_cents,
         NULL::BIGINT AS claim_lines
  FROM totals LEFT JOIN chart USING(month)
  UNION ALL
  SELECT month,'candidate',code,NULL,cents,NULL,NULL,claim_lines FROM src WHERE cents>=88888888888
  ORDER BY 1,2 DESC,3,5
) TO 'years.csv' (HEADER);
