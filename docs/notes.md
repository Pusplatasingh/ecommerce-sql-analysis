# Project Notes — E-commerce Sales and Customer Analysis
### (Concepts, Reasoning, and Interview Prep)

This document explains **why** every decision in this project was made, what every
SQL concept used actually means, and how to talk about it in an interview.
Read it once fully, then use it as a reference before interviews.

---

## 1. The Problem-Solving Approach (the story of this project)

If an interviewer asks "walk me through this project," this is the shape of the answer:

1. **Started with raw, messy data.** The Online Retail dataset is a single flat CSV —
   541,909 transaction rows, no separate customer or product tables, inconsistent
   date formats, and missing values.
2. **Loaded it into MySQL and hit real import errors** — wrong datetime format,
   empty strings where integers were expected. Fixed each one properly instead of
   deleting rows blindly (see Section 9 — this is a great interview story on its own).
3. **Normalized the data.** A real relational database wouldn't store customer
   country and product description repeated on every single transaction row — that's
   flat-file thinking. So `customers` and `products` tables were built from the
   flat file to remove that repetition and make joins meaningful.
4. **Asked realistic business questions** — who are our best customers, which
   products sell best in which countries, is revenue growing month over month,
   who hasn't purchased recently — and answered each with the right SQL tool
   (aggregate, subquery, or window function).
5. **Filtered out noise before analyzing** — cancelled orders and returns
   (`Quantity <= 0`) were excluded from revenue calculations, because counting a
   return as "revenue" would overstate the real number. This is a data-quality
   judgment call, not just syntax.

**The core skill being demonstrated isn't "I know SQL syntax."** It's "I can take
messy real-world data, clean it, structure it, and answer business questions with
it, the way an analyst on day one at a company would have to."

---

## 2. Why Normalize a Flat File? (customers / products tables)

**The problem:** In `online_retail`, every single row repeats the customer's
country and the product's description. If Customer 17850 bought 200 different
products, their country "United Kingdom" is stored 200 times. That's wasteful
and, more importantly, it's not how relational databases are supposed to work.

**The fix:** Pull out the things that don't change per-transaction
(CustomerID → Country, StockCode → Description) into their own tables. Now
`online_retail` acts as a **fact table** (the transactions/events) and
`customers` / `products` act as **dimension tables** (descriptive info about
the entities involved). This is a simplified version of a **star schema**,
a very standard data-warehousing pattern — mentioning that term in an
interview signals you understand *why* real databases are shaped this way.

**Why `ROW_NUMBER() ... WHERE rn = 1`?** A customer appears on many rows, each
possibly with slightly different data (rare, but possible in messy exports).
`ROW_NUMBER()` numbers each customer's rows in order, and keeping only `rn = 1`
guarantees exactly one row per customer in the new table — a clean, safe way
to deduplicate.

---

## 3. JOINs — what they are and every type

A JOIN combines rows from two tables based on a matching column (here, `CustomerID`
or `StockCode`).

| Join type | What it returns | Used in this project? |
|---|---|---|
| **INNER JOIN** | Only rows that match in *both* tables | Yes — this is what plain `JOIN` means by default |
| **LEFT JOIN** | All rows from the left table, plus matches from the right (unmatched right side = NULL) | Not used here, but good to know |
| **RIGHT JOIN** | All rows from the right table, plus matches from the left | Rare in practice — usually people just flip the tables and use LEFT JOIN instead |
| **FULL OUTER JOIN** | All rows from both tables, matched where possible | MySQL doesn't support this directly — you simulate it with `LEFT JOIN UNION RIGHT JOIN` |
| **SELF JOIN** | A table joined to itself (e.g., comparing an employee to their manager, both stored in the same table) | Not needed here — this is the star of Project 2 |
| **CROSS JOIN** | Every row from table A paired with every row from table B (no matching condition) | Not used — rare, mostly for generating combinations |

**In this project:** `JOIN online_retail o ON o.CustomerID = c.CustomerID` is an
INNER JOIN. It only keeps transaction rows where the CustomerID actually exists
in the `customers` table — which is fine here, since `customers` was built
*from* `online_retail` in the first place, so every match exists.

**Likely interview question:** *"Why INNER JOIN and not LEFT JOIN here?"*
Answer: Because `customers` was derived from `online_retail`, every CustomerID
in the fact table already has a matching row in `customers` — there's nothing
to "lose" with an INNER JOIN. If `customers` had come from a separate system
(like a CRM) where some transaction customers might be missing, a LEFT JOIN
would be the safer choice so you don't silently drop transactions.

---

## 4. GROUP BY and Aggregate Functions

`GROUP BY` collapses many rows into one row per unique value (or combination of
values) in the specified column(s). It's almost always paired with an
**aggregate function** — something that takes many rows and returns one number:

- `SUM()` — total (used for revenue)
- `COUNT()` / `COUNT(DISTINCT ...)` — how many rows / how many unique values
- `AVG()` — average
- `MIN()` / `MAX()` — smallest / largest (used for first/last purchase date)

**Rule that trips people up:** every column in the `SELECT` list that is *not*
inside an aggregate function must appear in the `GROUP BY` clause. That's why
`GROUP BY c.CustomerID, c.Country` includes both — `CustomerID` and `Country`
are selected as plain columns, `total_revenue` is the aggregate.

**WHERE vs HAVING** (classic interview question):
- `WHERE` filters rows **before** grouping happens (e.g., `WHERE Quantity > 0`
  removes bad rows first).
- `HAVING` filters groups **after** aggregation (e.g., "only show customers
  with total_revenue > 1000" would need `HAVING`, since `total_revenue` doesn't
  exist until after `SUM()` runs).

This project doesn't use `HAVING`, but expect this exact question in interviews.

---

## 5. Subqueries

A subquery is a query nested inside another query. This project uses one to
find customers who spent more than the average customer:

```sql
WHERE total_revenue > (SELECT AVG(total_revenue) FROM (...) )
```

**Why not just calculate the average manually?** Because the average needs to
be calculated *from the same grouped data* (revenue per customer), and SQL
can't reference an aggregate result directly in a `WHERE` clause on the same
level — the subquery calculates that number first, then the outer query
compares against it.

**Correlated vs. non-correlated subqueries** (interview term to know):
- **Non-correlated** (what's used here): the inner query runs once,
  independently, and produces a single value or table the outer query uses.
- **Correlated**: the inner query references a column from the outer query
  and re-runs once *per row* of the outer query (slower, but sometimes
  necessary). None used in this project — if asked, you can say you used
  non-correlated subqueries here because the average didn't depend on any
  per-row value from the outer query.

---

## 6. CTEs (WITH clauses)

A CTE (Common Table Expression) is a **named, temporary result set** you define
with `WITH name AS (...)` and then use like a table in the rest of the query.

```sql
WITH customer_revenue AS (
    SELECT CustomerID, Country, SUM(Quantity * UnitPrice) AS total_revenue
    FROM online_retail
    WHERE CustomerID IS NOT NULL AND Quantity > 0
    GROUP BY CustomerID, Country
)
SELECT ... FROM customer_revenue ...
```

**Why use a CTE instead of a subquery?** Purely readability and structure.
You could write the same logic as a nested subquery, but once you're applying
a window function *on top of* an aggregated result (like ranking customers by
their already-summed revenue), a CTE makes the query far easier to read and
debug step by step — this is exactly why interview guides call out CTEs as a
sign of clean SQL writing, not just correct SQL writing.

---

## 7. Window Functions — the deepest concept in this project

**The core idea:** A window function calculates something *across a set of
rows related to the current row*, without collapsing those rows into one
(unlike `GROUP BY`, which merges rows together). Every input row still
appears in the output — you just get an extra calculated column alongside it.

General syntax:
```sql
SOME_FUNCTION() OVER (PARTITION BY column ORDER BY column)
```

- **`PARTITION BY`** — splits the data into groups (like a mini GROUP BY), and
  the function restarts/recalculates separately within each group. E.g.,
  `PARTITION BY Country` means ranking restarts at #1 for every country.
- **`ORDER BY`** (inside the `OVER()`) — controls the order rows are
  processed in for ranking or running totals. This is separate from any
  `ORDER BY` at the end of the whole query.

### Window functions used in this project:

| Function | What it does | Where used |
|---|---|---|
| `ROW_NUMBER()` | Gives each row a unique sequential number (1, 2, 3, 4...) with no ties | Deduplicating customers/products in `02_normalize.sql` |
| `RANK()` | Ranks rows, but **ties get the same rank, and a gap follows** (1, 2, 2, 4) | Ranking customers by revenue within their country |
| `DENSE_RANK()` | Ranks rows, ties get the same rank, but **no gap follows** (1, 2, 2, 3) | Ranking top products per country |
| `NTILE(n)` | Splits rows into `n` equal-sized buckets | Segmenting customers into 4 spend quartiles |
| `SUM() OVER (ORDER BY ...)` | A **running/cumulative total** — sums everything up to and including the current row | Monthly running total revenue |

**RANK vs DENSE_RANK — the #1 window function interview question.**
If three customers tie for 2nd place:
- `RANK()` gives them all rank 2, and the next customer gets rank **5** (2, 2, 2, 5 — it counts the tied rows as taken slots).
- `DENSE_RANK()` gives them all rank 2, and the next customer gets rank **3** (2, 2, 2, 3 — no gap).

Know this cold — it's asked constantly.

**Why window functions instead of GROUP BY for ranking?** Because `GROUP BY`
would collapse rows and lose the individual customer detail — you'd only get
one row per country, not one row per customer *with* their rank inside that
country. Window functions let you keep the detail *and* add the aggregate-like
calculation next to it.

---

## 8. Date Logic

`DATEDIFF(date1, date2)` returns the number of days between two dates — used
here to calculate "days since last purchase" for each customer, a core metric
in customer recency analysis (the "R" in RFM analysis — Recency, Frequency,
Monetary value — a framework worth knowing by name).

`DATE_FORMAT(InvoiceDate, '%Y-%m')` truncates a full datetime down to just
year-month, which is how daily transactions get grouped into monthly buckets
for the trend analysis.

---

## 9. The Data Import Problems You Actually Solved (great interview material)

Don't hide these — they're one of the best parts of this project to talk about,
because they show real debugging, not just copy-pasted syntax:

1. **Datetime format mismatch** — the CSV had UK-style `DD-MM-YYYY HH:MM`, but
   MySQL's `DATETIME` type expects `YYYY-MM-DD HH:MM:SS`. Solved using
   `STR_TO_DATE()` with an explicit format pattern during import instead of
   letting MySQL guess (which fails).
2. **Empty CustomerID values breaking an INT column** — solved with
   `NULLIF(@CustomerID, '')` to correctly convert blank text into a true
   `NULL`, rather than forcing a `0` or a fake value, which would have
   silently corrupted the "how many customers do we have" analysis.

**If asked "what was the hardest part of this project,"** this import stage is
a genuinely honest, specific answer — much stronger than "learning window
functions," which every candidate says.

---

## 10. A Consistency Bug Found and Fixed (also great interview material)

Early on, the country ranking query pulled `Country` directly from the raw
`online_retail` table instead of from the `customers` dimension table, while
the revenue-per-customer query correctly joined to `customers` for country.
A small number of CustomerIDs in this dataset have more than one country
recorded against them across different orders, a known quirk in the raw file.
Left unfixed, that inconsistency would have silently split a single
customer's revenue across two different countries in the ranking query,
while treating them as one customer with one country everywhere else.

The fix was to join to the `customers` table for country in every query that
reports it, not just some of them, so the canonical, first-seen country is
always used consistently across the whole project.

**This was later confirmed empirically, not just theorized.** Grouping revenue
by `CustomerID` and `Country` together returns 4347 rows, while grouping by
`CustomerID` alone (as in the NTILE quartile query and the recency query)
returns 4339 rows. That 8 row gap is exactly the multi-country customer quirk
described above, made visible in the actual row counts rather than just
predicted in theory.

**Why this is worth mentioning in an interview:** it is not a syntax error,
the query ran fine and returned a plausible-looking result either way. It is
a data consistency bug, the kind that does not throw an error and does not
get caught by just checking that a query "runs," only by checking that the
same entity is treated the same way across every query that touches it. Being
able to describe catching this, and why it mattered, is a stronger signal
than reciting window function syntax.

---

## 11. Likely Interview Questions on This Project (with how to answer)

**Q: Why did you exclude Quantity <= 0?**
A: Negative quantities represent returns, and cancelled orders (InvoiceNo
starting with 'C') represent voided transactions. Including them in `SUM()`
would understate or misrepresent actual revenue, so they're filtered out
before any revenue calculation.

**Q: What's the difference between a window function and GROUP BY?**
A: GROUP BY collapses multiple rows into one summary row per group. Window
functions calculate an aggregate-like value *per row* while still returning
every individual row — you get the detail and the summary together.

**Q: Why use a CTE instead of a subquery, or vice versa?**
A: They can do the same thing, but CTEs are more readable, especially when
chaining multiple steps (like this project's product-ranking query, which
aggregates first, then ranks on top of that aggregate). Subqueries are fine
for simpler, single-purpose lookups like the "average customer spend"
comparison.

**Q: How would you find the second-highest spending customer overall?**
A: Wrap `RANK() OVER (ORDER BY total_revenue DESC)` in a CTE, then filter
`WHERE rank = 2` in the outer query. (Good to actually try this yourself
before an interview.)

**Q: This dataset has ~135,000 rows with no CustomerID. What would you do
about that?**
A: Depends on the question being asked. For "total revenue," you'd keep
them (a guest checkout is still real revenue). For "how many unique
customers do we have" or any customer-level analysis, you'd exclude them
(as this project does with `WHERE CustomerID IS NOT NULL`), since they
can't be attributed to a specific person.

**Q: Tell me about a bug you found in your own work.**
A: The country consistency issue in Section 10 above is a genuinely good,
specific answer to this exact question.

**Q: What would you add if you had more time?**
A good, honest answer: cohort/retention analysis (which is exactly what
Project 3 covers), or a proper `FULL OUTER JOIN` simulation, or handling
the small number of negative `UnitPrice` rows that exist in this dataset
(worth checking — some exist and represent bad debt write-offs, not real
transactions).

---

## 12. Quick Reference — Every Keyword Used, Plain English

| Keyword | Plain-English meaning |
|---|---|
| `JOIN` | Combine matching rows from two tables |
| `GROUP BY` | Collapse rows into one summary row per unique value |
| `WHERE` | Filter individual rows, before grouping |
| `HAVING` | Filter groups, after aggregation |
| `SUM() / AVG() / COUNT() / MIN() / MAX()` | Aggregate functions — turn many rows into one number |
| `ORDER BY` | Sort the final output |
| `WITH ... AS (...)` | Define a temporary named result (CTE) to reuse below |
| `OVER (PARTITION BY ... ORDER BY ...)` | Turns a function into a window function — calculate per-row without collapsing rows |
| `RANK() / DENSE_RANK() / ROW_NUMBER()` | Different ways of numbering/ranking rows |
| `NTILE(n)` | Split ranked rows into n equal buckets |
| `NULLIF(a, b)` | Return NULL if a equals b, else return a — used to clean blank strings |
| `STR_TO_DATE()` | Convert a text string into a real DATE/DATETIME value using a format pattern |
| `DATEDIFF()` | Number of days between two dates |
| `DATE_FORMAT()` | Reformat a date/datetime into a different display pattern (e.g., year-month only) |
