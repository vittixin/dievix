# Rotary tooling CSV import

Open the rotary tooling register and choose **CSV Template...** to create the
required header. Fill one die per row, then choose **Import CSV...**. The importer
accepts CSV or the first worksheet of `.xls` / `.xlsx` workbooks (Excel must be
installed for workbook import).
asks before processing, validates each row with the same geometry and cylinder
rules as manual entry, and reports successful and skipped rows. A failure on one
row does not roll back rows that were already saved.

The header and order must remain exactly:

```text
SERIAL_NO,CUSTOMER_NAME,MEDIA_NAME,TEETH,AROUND_SIZE_MM,ACROSS_SIZE_MM,AROUND_UPS,ACROSS_UPS,DESCRIPTION,INTERNAL_REF,CUSTOMER_REF,SHAPE,CUT_TYPE,STORAGE_LOCATION,NOTES
```

Use UTF-8 CSV, comma separators, quote values containing commas, and use a dot
as the decimal separator for dimensions. Keep serial numbers as text in Excel so
leading zeros are preserved. Customer and media names are optional;
when provided, they must match active DieVix records. `TEETH` must match an active
cylinder. Blank shape and cut type default to `RECTANGLE` and `ROTARY`. Serial
numbers must be unique. Existing records are never updated by this import.

CSV import is available to operator roles. Read-only roles can download the
template but cannot import records. The flatbed register is not included in this
CSV format.
