# ibrahemrefai2023-Database-Assignment-4-Joins-And-Subqueries
Assignment repo for assignment/1-14 (Database-Assignment-4 - Joins And Subqueries)

- Student: Ibrahem Salah Refai
- ID: 3
- Group: 3
- Track: Backend .NET

## How to run

1. Open `queries/assignment-4.sql` in SSMS and connect to the server that has `LmsTrainingLab`.
2. Press F5. The script only reads data, so it can be run more than once.

Or from the command line:

```
sqlcmd -S <server> -E -C -i queries/assignment-4.sql -o results.txt
```

Tasks 3, 5, 6, 8, 11 and 20 return hundreds of thousands of rows (up to 2 million), so it is easier in SSMS to select one task and run it alone.

The Task 20 report is in `performance/TASK-20.md`.

## Notes

- `identity` is a reserved word, so the schema is written as `[identity]`, also in the Task 20 queries.
- Task 6: pending and failed payments have no `PaidAtUtc`, so they are not counted as payments.
- Task 12: only the statuses with `CountsTowardCapacity = 1` hold a seat (Enrolled).
- Task 13 returns no rows on my copy, because no course has an average of 85 or more.
