# BIG BROTHER date display convention

All newly built or modified human-facing date labels, lists, histories, receipts and reports should display **DD-MMM-YYYY** (English three-letter month abbreviation), e.g. **04-Sep-2026** or **16-Dec-2026**.

- Zero-pad day, use Jan/Feb/Mar/Apr/May/Jun/Jul/Aug/Sep/Oct/Nov/Dec and four-digit year.
- Preserve ISO YYYY-MM-DD for database dates, API payloads, native date inputs, sorting and filter values.
- For timestamp displays, convert to Asia/Phnom_Penh first and append time separately if needed. For date-only values, do not timezone-shift the calendar date.
- Avoid locale-dependent month spellings, numeric-only dates and ISO raw values in human-facing labels.
- Apply to new work across BIG BROTHER; migrate existing displays when modifying their modules.
