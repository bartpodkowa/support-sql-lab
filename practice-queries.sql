-- Support SQL lab: ISP helpdesk database (SQLite, DB Browser for SQLite)
-- Tables: customers, engineers, tickets. Data: 20 tickets, 1-14 Dec 2026.
-- Part B: answering support questions (steps 11-29)

-- 11. How many tickets are there? (expect 20)
SELECT COUNT(*) FROM tickets;

-- 12. Which tickets are still open? (expect 103,109,110,114,116,119,120)
SELECT ticket_id, category, priority
FROM tickets
WHERE status = 'Open'
ORDER BY ticket_id;

-- 13. High-priority tickets that are not closed (expect 107,110,114,117)
SELECT ticket_id
FROM tickets
WHERE priority = 'High' AND status <> 'Closed'
ORDER BY ticket_id;

-- 14. The 5 newest tickets (expect 120,119,118,117,116)
SELECT ticket_id, opened
FROM tickets
ORDER BY opened DESC, ticket_id DESC
LIMIT 5;

-- 15. Tickets per status (expect Closed 9, Open 7, In progress 4)
SELECT status, COUNT(*) AS tickets
FROM tickets
GROUP BY status
ORDER BY tickets DESC;

-- 16. What customers contact us about most
SELECT category, COUNT(*) AS tickets
FROM tickets
GROUP BY category
ORDER BY tickets DESC, category;

-- 17. Customers with 3 or more tickets (HAVING filters groups, WHERE filters rows)
SELECT customer_id, COUNT(*) AS tickets
FROM tickets
GROUP BY customer_id
HAVING COUNT(*) >= 3;

-- 18. Tickets not yet closed, with customer name and town (JOIN)
SELECT t.ticket_id, c.name, c.town, t.category, t.status
FROM tickets t
JOIN customers c ON c.customer_id = t.customer_id
WHERE t.status <> 'Closed'
ORDER BY t.ticket_id;

-- 19. Tickets nobody has picked up (IS NULL, never = NULL)
SELECT t.ticket_id, c.name, t.category, t.priority
FROM tickets t
JOIN customers c ON c.customer_id = t.customer_id
WHERE t.engineer_id IS NULL
ORDER BY t.ticket_id;

-- 20. Each engineer's current workload (LEFT JOIN keeps engineers with no tickets)
SELECT e.name, COUNT(t.ticket_id) AS open_tickets
FROM engineers e
LEFT JOIN tickets t
  ON t.engineer_id = e.engineer_id AND t.status <> 'Closed'
GROUP BY e.name
ORDER BY open_tickets DESC, e.name;

-- 21. Which towns raise the most tickets
SELECT c.town, COUNT(*) AS tickets
FROM tickets t
JOIN customers c ON c.customer_id = t.customer_id
GROUP BY c.town
ORDER BY tickets DESC, c.town;

-- 22. Days each closed ticket took (julianday turns a date into a number)
SELECT ticket_id, category,
       julianday(closed) - julianday(opened) AS days_to_close
FROM tickets
WHERE status = 'Closed'
ORDER BY days_to_close DESC, ticket_id;

-- 23. Average time to fix per category
SELECT category,
       ROUND(AVG(julianday(closed) - julianday(opened)), 1) AS avg_days
FROM tickets
WHERE status = 'Closed'
GROUP BY category
ORDER BY avg_days DESC, category;

-- 24. Unfinished tickets more than 3 days old (taking 14 Dec 2026 as today)
-- In real life replace '2026-12-14' with 'now'.
SELECT ticket_id, opened,
       julianday('2026-12-14') - julianday(opened) AS age_days
FROM tickets
WHERE status <> 'Closed'
  AND julianday('2026-12-14') - julianday(opened) > 3
ORDER BY age_days DESC, ticket_id;

-- 25. Flag what needs escalating (CASE = if/then)
SELECT ticket_id, priority, status,
       CASE WHEN priority = 'High' THEN 'Escalate' ELSE 'OK' END AS action
FROM tickets
WHERE status <> 'Closed'
ORDER BY ticket_id;

-- 26. Repeat outages: customers with more than one "No connection" ticket
SELECT c.name, COUNT(*) AS outages
FROM tickets t
JOIN customers c ON c.customer_id = t.customer_id
WHERE t.category = 'No connection'
GROUP BY c.name
HAVING COUNT(*) > 1;

-- 27. Are router or Wi-Fi problems linked to one router model?
SELECT c.router, COUNT(*) AS tickets
FROM tickets t
JOIN customers c ON c.customer_id = t.customer_id
WHERE t.category IN ('Router fault', 'Wi-Fi coverage')
GROUP BY c.router
ORDER BY tickets DESC, c.router;

-- 28. Find a customer from part of the name (% = anything)
SELECT name FROM customers WHERE name LIKE '%son%';

-- 29. Customers who have never raised a ticket (subquery, expect no rows)
SELECT name, town
FROM customers
WHERE customer_id NOT IN (SELECT customer_id FROM tickets);

-- ============================================================
-- Part C: changing data safely (steps 31-39)
-- Golden rule: run the WHERE as a SELECT first, always use WHERE.
-- ============================================================

-- 31. Look before you change
SELECT * FROM tickets WHERE ticket_id = 114;

-- 32. Assign ticket 114 to Lisa Brown (engineer 1) and mark it in progress
UPDATE tickets
SET engineer_id = 1, status = 'In progress'
WHERE ticket_id = 114;

-- 33. Close ticket 107 (packet-loss fault fixed)
UPDATE tickets
SET status = 'Closed', closed = '2026-12-14'
WHERE ticket_id = 107;

-- 34. Log a new call: Emma Collins (customer 9) has no connection
INSERT INTO tickets (ticket_id, customer_id, engineer_id, category, priority, status, opened, closed)
VALUES (121, 9, NULL, 'No connection', 'High', 'Open', '2026-12-14', NULL);

-- 34 check (expect 107 Closed, 114 engineer 1 In progress, 121 no engineer Open)
SELECT ticket_id, engineer_id, status FROM tickets WHERE ticket_id IN (107, 114, 121);

-- 35. The classic disaster, done on purpose: UPDATE with no WHERE
-- (Do NOT run this on real data. Every ticket became Closed: count was 21.)
-- UPDATE tickets SET status = 'Closed';
-- SELECT COUNT(*) FROM tickets WHERE status = 'Closed';

-- 36. Repair after the bad update was saved by mistake: restore known-good statuses
-- (Revert Changes only works before Write Changes. Once saved, rebuild from known values.)
-- UPDATE tickets SET status = 'Open' WHERE ticket_id IN (103, 109, 110, 116, 119, 120, 121);
-- UPDATE tickets SET status = 'In progress' WHERE ticket_id IN (106, 112, 114, 117);
-- Check (expect 10 closed):
SELECT COUNT(*) FROM tickets WHERE status = 'Closed';

-- SQL Server equivalent protection (T-SQL, not run here):
-- BEGIN TRANSACTION;
-- UPDATE tickets SET status = 'Closed' WHERE ticket_id = 116;
-- -- check the result, then either COMMIT; or ROLLBACK;

-- 37. Saved view the team can reuse
CREATE VIEW open_queue AS
SELECT t.ticket_id, c.name, t.category, t.priority, t.status, t.opened
FROM tickets t
JOIN customers c ON c.customer_id = t.customer_id
WHERE t.status <> 'Closed';

-- 37 check (expect High 4, Low 4, Medium 3)
SELECT priority, COUNT(*) AS tickets FROM open_queue GROUP BY priority;

-- 38. Amelia Hart phones in angry: full history before you speak
SELECT t.ticket_id, t.opened, t.category, t.status
FROM tickets t
JOIN customers c ON c.customer_id = t.customer_id
WHERE c.name = 'Amelia Hart'
ORDER BY t.opened;

-- 39. Tickets opened per day (for a manager's report)
SELECT opened, COUNT(*) AS tickets
FROM tickets
GROUP BY opened
ORDER BY opened;
