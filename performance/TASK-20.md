# Task 20 — Developer A vs. Developer B

Measured on SQL Server 2025 Developer Edition (compatibility level 150), SSMS 20, LmsTrainingLab with 419,597 students and 2,038,870 enrollments.

## 1. Same result?

Rows returned by A: 419,597   Rows returned by B: 419,597   How I proved they are identical: `A EXCEPT B` returns 0 rows and `B EXCEPT A` returns 0 rows, and both counts are equal (last query in `assignment-4.sql`). The counts matter too, because EXCEPT alone ignores duplicates.

In this database every student has at least one enrollment, so both queries return all the students.

## 2. Actual execution plans

![Developer A plan](screenshots/01-dev-a-actual-plan.png)
![Developer B plan](screenshots/02-dev-b-actual-plan.png)

Both plans have the same operators, in the same order, with the same estimated cost (19.6343). The queries are written differently, but SQL Server runs them the same way.

## 3. Operators

The logical operator is *what* has to be done, the physical operator is *how* SQL Server does it. The table is from right to left (the order the data moves) and is the same for A and B.

| Physical operator | Logical operator | What it does | Why SQL Server chose it |
|---|---|---|---|
| Index Scan on `Enrollments` (`IX_Enrollments_StudentStatus`) | Index Scan | Reads the StudentId of all 2,038,870 enrollments | There is no filter, so all rows are needed. This index starts with StudentId and is smaller than the clustered index |
| Stream Aggregate | Aggregate | Each thread removes the repeated StudentIds it reads: 2,038,870 rows become about 419,670 | The index is already ordered by StudentId, so repeated values are next to each other and no hash or sort is needed |
| Parallelism | Repartition Streams | Sends rows with the same StudentId to the same thread | One student can be read by two threads, so the rows must be brought together before the final aggregate |
| Hash Match | Aggregate | Removes the last repeated StudentIds: exactly 419,597 rows remain | After the repartition the rows are not ordered any more, so a hash table is used |
| Bitmap | Bitmap Create | Builds a small filter from the StudentIds | Lets the other side skip students without enrollments early. Here it removes nothing, because every student has one |
| Index Scan on `StudentProfiles` (`UQ_StudentProfiles_StudentNumber`) | Index Scan | Reads StudentNumber and Id of all 419,597 students | This index has both columns (Id is the clustered key, so it is stored in every nonclustered index) and is smaller than the table |
| Parallelism | Repartition Streams | Sends the students to the same threads as their StudentIds | Needed for a parallel hash join |
| Hash Match | Inner Join | Joins the unique StudentIds with the students | Two big inputs that are not in the same order |
| Sort | Sort | Orders by StudentNumber | The hash join does not keep the order. Id is not needed in the sort because StudentNumber is unique |
| Parallelism | Gather Streams | Joins the 8 threads into one ordered result | The client needs one stream |

The Sort and the Hash Match (Aggregate) have a yellow warning in both plans: they spilled to tempdb. SQL Server estimated 116,375 students and got 419,597, so it asked for too little memory.

## 4. Duplicate enrollments

- **Developer A** asks for a join, which gives one row per enrollment, and then DISTINCT removes the duplicates.
- **Developer B** asks only if an enrollment exists, so it never creates duplicates.

That is how they are written, but it is not how they run. In both plans the duplicates are removed **before the join**, on the Enrollments side: first by the Stream Aggregate (inside each thread), then by the Hash Match (Aggregate).

SQL Server can do this for A because `s.Id` is the primary key. DISTINCT on Id and StudentNumber means "each student once", which is the same question as EXISTS. For the same reason B shows an Inner Join and not a Left Semi Join: after the StudentIds are unique, an inner join cannot repeat a student.

## 5. Seek / Scan / Sort / Aggregate

| Operator | Seen? | Where |
|---|---|---|
| Index Seek | No | No filter on specific values, so all rows are read |
| Index Scan | Yes, 2 | `Enrollments` (`IX_Enrollments_StudentStatus`) and `StudentProfiles` (`UQ_StudentProfiles_StudentNumber`) |
| Table Scan | No | Both tables have a clustered index, and smaller indexes were enough |
| Sort | Yes, 1 | On the join result, for the ORDER BY |
| Aggregate | Yes, 2 | Stream Aggregate and Hash Match (Aggregate), both on `Enrollments` |

This is the same for A and B.

## 6. STATISTICS IO and TIME

![Developer A statistics](screenshots/03-dev-a-statistics-io-time.png)
![Developer B statistics](screenshots/04-dev-b-statistics-io-time.png)

| | Developer A | Developer B |
|---|---|---|
| Enrollments logical reads | 18,541 | 18,541 |
| StudentProfiles logical reads | 2,343 | 2,343 |
| Workfile logical reads (hash spill) | 384 | 384 |
| Physical reads on the two tables | 0 | 0 |
| Workfile physical reads (tempdb) | 16 | 16 |
| CPU time | 545 ms | 746 ms |
| Elapsed time | 2,747 ms | 2,771 ms |

These are warm runs with the actual plan turned off, because collecting the plan adds time. The CPU time of one run changes a lot, so the five runs below are more useful.

## 7. Five runs after warm-up

| Run | Order  | A elapsed (ms) | B elapsed (ms) |
|-----|--------|----------------|----------------|
| 1   | A → B  | 2750           | 2717           |
| 2   | B → A  | 2692           | 2694           |
| 3   | A → B  | 2695           | 2681           |
| 4   | B → A  | 2697           | 2699           |
| 5   | A → B  | 2750           | 2758           |
| Avg |        | 2716.8         | 2709.8         |

![Five runs](screenshots/05-five-runs-results.png)

Elapsed time is `SYSDATETIME()` before and after each query, and CPU time is the change of `cpu_time` in `sys.dm_exec_sessions`.

Most of the 2.7 seconds is SSMS receiving and showing 419,597 rows. In the actual plans the last operator finished after 0.299 s (A) and 0.216 s (B). I also ran the same script with `sqlcmd`, which is a lighter client: A averaged 595.4 ms and B 581.8 ms, so the result is the same.

## 8. Comparison

| Metric                    | Developer A | Developer B |
|---------------------------|-------------|-------------|
| Returned rows             | 419,597 | 419,597 |
| Logical reads             | 21,268 | 21,268 |
| Physical reads            | 0 on the tables, 16 in tempdb | 0 on the tables, 16 in tempdb |
| Average CPU time (ms)     | 740.0 | 832.0 |
| Average elapsed time (ms) | 2716.8 | 2709.8 |
| Main logical operators    | Index Scan, Aggregate, Inner Join, Sort | Index Scan, Aggregate, Inner Join, Sort |
| Main physical operators   | Index Scan, Stream Aggregate, Hash Match, Sort, Parallelism | Index Scan, Stream Aggregate, Hash Match, Sort, Parallelism |
| Estimated subtree cost    | 19.6343 | 19.6343 |
| Final conclusion          | Same speed | Same speed |

## 9. Conclusion

**Which one is faster?** Neither. B is 7 ms faster on average, which is 0.3%, and the winner changes between runs (B won 2, A won 3). A used less CPU here (740 against 832 ms), but with `sqlcmd` the averages were almost equal (737.6 and 731.2 ms), so that is noise too. The reads are identical.

**Why?** Both queries get the same plan. Id is the primary key, so SQL Server knows that DISTINCT over the join and EXISTS are the same question, and it removes the duplicates before the join in both.

**Could it flip?** I did not measure these cases, this is what I expect from the plans:

- **More data:** if the plans stay the same, both get slower together. More enrollments per student does not hurt A more, because the duplicates are removed before the join.
- **Losing the unique key:** if SQL Server did not know that `s.Id` is unique, A would have to join first and then remove the duplicates from the bigger result. EXISTS would not need that, so B would win.
- **More columns or tables in A:** selecting a column from `Enrollments`, or joining more tables, makes DISTINCT work on more rows and it can also change the result. B stays simple.
- **Without `IX_Enrollments_StudentStatus`:** both would have to read a bigger index and could not use the Stream Aggregate on ordered data. Both get slower, not only one.
- **Few students with a filter:** both could change to an Index Seek with Nested Loops. EXISTS can stop at the first enrollment, so B has the advantage if A does not get the same plan.

I would choose **Developer B**. It is not faster today, but it says exactly what the manager asked for, and its speed does not depend on SQL Server being able to simplify a DISTINCT.
