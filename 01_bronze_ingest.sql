-- 01_bronze_ingest.sql
-- STK Hospital lakehouse — Bronze layer
-- Lands the raw Excel file as-is from a Unity Catalog Volume.
-- Delta column mapping keeps messy headers (spaces, $, parentheses) as legal column names.
-- Result: workspace.bronze.raw_messy_excel — 50,900 rows, 26 columns, all strings.

CREATE OR REPLACE TABLE workspace.bronze.raw_messy_excel
TBLPROPERTIES (
  'delta.columnMapping.mode' = 'name',
  'delta.minReaderVersion' = '2',
  'delta.minWriterVersion' = '2'
)
AS
SELECT
  *,
  _metadata.file_path AS _source_file,
  CURRENT_TIMESTAMP() AS _ingested_at
FROM read_files(
  '/Volumes/stk_hospital_dataxxx/default/stk_hospital_data',
  format => 'excel',
  headerRows => 1
  -- Optional: specify a sheet name or cell range, e.g., dataAddress => "'Sheet1'!A1:Z50000"
);
