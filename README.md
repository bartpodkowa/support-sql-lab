# SQL for support: ISP helpdesk analysis

A practice lab: I built a small ISP helpdesk database (customers, engineers, tickets; 20 tickets from 1 to 14 December 2026) in SQLite using DB Browser for SQLite, and answered real support questions with SQL. It is a learning database I created myself, not production data.

## What is in this repo
- `practice-queries.sql`: every query I ran (steps 11 to 39), with comments saying what each answers.
- `screenshots/`: results from the lab, named by step.

## Questions answered
- Open, unassigned and ageing tickets (`WHERE`, `IS NULL`, date maths)
- Engineer workload, including engineers with no tickets (`LEFT JOIN`, `GROUP BY`)
- Repeat outages per customer (`JOIN`, `HAVING`)
- Average time to fix per fault category (`AVG`, `julianday`)
- Escalation flags (`CASE`) and customers with no tickets (subquery)

## Changing data safely
- Run the `WHERE` as a `SELECT` first, then `UPDATE`.
- A deliberate `UPDATE` with no `WHERE` closed every ticket. I saved it by mistake, so Revert Changes could not undo it, and I repaired it by restoring the known-good statuses with targeted `UPDATE` statements. Lesson: check first, always use `WHERE`, and use a transaction on SQL Server.
- A reusable view, `open_queue`, for the unfinished tickets.

## SQLite vs SQL Server
The lab ran on SQLite. Differences I studied for SQL Server but did not run: `TOP` vs `LIMIT`, `GETDATE()` vs `date('now')`, `DATEDIFF(day, a, b)` vs `julianday`, and `BEGIN TRANSACTION` / `ROLLBACK`.
