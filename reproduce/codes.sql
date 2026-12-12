-- Each code covers the complete 2018–24 period in both files.
SET threads=2;
SET memory_limit='520MB';
SET preserve_insertion_order=false;
COPY (
  WITH raw AS (
    SELECT 'mirror' AS snapshot, * FROM 'feb.parquet'
    UNION ALL BY NAME SELECT 'hhs' AS snapshot, * FROM 'hhs.parquet'
  ), inputs AS (
    SELECT snapshot, hcpcs_code AS code, (total_paid::DECIMAL(18,2)*100)::BIGINT AS cents,
           nullif(trim(billing_provider_npi_num),'') IS NULL AS billing_blank,
           nullif(trim(servicing_provider_npi_num),'') IS NULL AS servicing_blank
    FROM raw
    WHERE hcpcs_code IN ('T1019','T1020','H2015','T1015','H2014','S5125','H0036','S5130')
  )
  SELECT code, snapshot, count(*) AS cells, sum(cents) AS amount_cents,
         countif(billing_blank) AS no_billing_cells,
         coalesce(sum(cents) FILTER(WHERE billing_blank),0) AS no_billing_cents,
         countif(NOT billing_blank AND NOT servicing_blank) AS both_ids_cells,
         coalesce(sum(cents) FILTER(WHERE NOT billing_blank AND NOT servicing_blank),0) AS both_ids_cents
  FROM inputs GROUP BY code,snapshot ORDER BY code,snapshot DESC
) TO 'codes.csv' (HEADER);
