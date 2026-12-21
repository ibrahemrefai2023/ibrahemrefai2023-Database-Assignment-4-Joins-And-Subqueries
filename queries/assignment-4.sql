USE LmsTrainingLab;
GO

-- Task 01
SELECT  c.Code                     AS Code,
        UPPER(c.Title)             AS Course,
        d.Name                     AS Department,
        CAST(c.CreditHours AS INT) AS CreditHours,
        c.Price                    AS Price
FROM    academic.Courses AS c
INNER JOIN academic.Departments AS d ON d.Id = c.DepartmentId
WHERE   c.IsActive = 1
ORDER BY c.Price DESC, c.Code ASC;
GO

-- Task 02
SELECT  d.Code                                   AS DeptCode,
        d.Name                                   AS Department,
        c.Code                                   AS CourseCode,
        ISNULL(c.Title, N'No Courses Available') AS Course
FROM    academic.Departments AS d
LEFT JOIN academic.Courses AS c ON c.DepartmentId = d.Id
ORDER BY d.Name ASC, c.Title ASC, d.Code ASC;
GO

-- Task 03
SELECT  s.StudentNumber                                     AS StudentNo,
        CONCAT(u.FirstName, N' ', u.LastName)               AS FullName,
        u.Email                                             AS Email,
        ISNULL(u.PhoneNumber, N'Not Provided')              AS Phone,
        s.AdmissionDate                                     AS Admitted,
        DATEDIFF(DAY, s.AdmissionDate, SYSUTCDATETIME())    AS DaysSinceAdmission,
        s.CurrentGpa                                        AS Gpa
FROM    [identity].StudentProfiles AS s
INNER JOIN [identity].Users AS u ON u.Id = s.UserId
ORDER BY s.AdmissionDate DESC, s.StudentNumber ASC;
GO

-- Task 04
SELECT  c.Code                     AS Code,
        c.Title                    AS Course,
        CAST(c.CreditHours AS INT) AS CreditHours,
        c.Price                    AS Price
FROM    academic.Courses AS c
WHERE   c.IsActive = 1
  AND   NOT EXISTS (SELECT 1 FROM content.CourseModules AS m WHERE m.CourseId = c.Id)
ORDER BY c.CreditHours DESC, c.Title ASC;
GO

-- Task 05
SELECT  s.StudentNumber                                  AS StudentNo,
        i.InvoiceNumber                                  AS Invoice,
        i.TotalAmount                                    AS Total,
        i.PaidAmount                                     AS Paid,
        i.TotalAmount - i.PaidAmount                     AS Remaining,
        CONVERT(CHAR(16), i.DueAtUtc, 120)               AS DueUtc,
        DATEDIFF(DAY, SYSUTCDATETIME(), i.DueAtUtc)      AS DaysUntilDue
FROM    finance.Invoices AS i
INNER JOIN [identity].StudentProfiles AS s ON s.Id = i.StudentId
WHERE   i.PaidAmount < i.TotalAmount
ORDER BY Remaining DESC, i.InvoiceNumber ASC;
GO

-- Task 06
-- The payment conditions are in ON, not WHERE, so invoices without a large payment stay.
-- PaidAtUtc IS NOT NULL skips pending and failed payments: that money never arrived.
SELECT  i.InvoiceNumber                        AS Invoice,
        i.TotalAmount                          AS InvoiceTotal,
        ISNULL(p.Amount, 0)                    AS Payment,
        CONVERT(CHAR(16), p.PaidAtUtc, 120)    AS PaidAtUtc,
        CASE WHEN p.Id IS NULL THEN 'No Qualifying Payment'
             ELSE 'Payment Recorded' END       AS Status
FROM    finance.Invoices AS i
LEFT JOIN finance.Payments AS p
       ON  p.InvoiceId = i.Id
       AND p.Amount >= 500
       AND p.PaidAtUtc IS NOT NULL
ORDER BY i.InvoiceNumber ASC, p.PaidAtUtc DESC;
GO

-- Task 07
SELECT  c.Title                                     AS Course,
        CONCAT(c.Code, '-', sec.SectionCode)        AS Section,
        t.Name                                      AS Term,
        sec.Capacity                                AS Seats,
        DATEDIFF(DAY, t.StartDate, t.EndDate)       AS TermLengthDays
FROM    delivery.Sections AS sec
INNER JOIN academic.Courses AS c        ON c.Id = sec.CourseId
INNER JOIN delivery.AcademicTerms AS t  ON t.Id = sec.TermId
WHERE   c.IsActive = 1
ORDER BY t.StartDate DESC, Section ASC;
GO

-- Task 08
SELECT  s.StudentNumber                          AS StudentNo,
        CONCAT(u.FirstName, N' ', u.LastName)    AS FullName,
        sec.SectionCode                          AS Section,
        CONVERT(CHAR(16), e.EnrolledAtUtc, 120)  AS EnrolledAtUtc,
        e.FinalScore                             AS FinalScore,
        ISNULL(e.FinalGrade, 'Pending')          AS Grade
FROM    delivery.Enrollments AS e
INNER JOIN delivery.Sections AS sec           ON sec.Id = e.SectionId
INNER JOIN [identity].StudentProfiles AS s    ON s.Id = e.StudentId
INNER JOIN [identity].Users AS u              ON u.Id = s.UserId
ORDER BY e.FinalScore DESC, s.StudentNumber ASC;
GO

-- Task 09
SELECT  c.Title                          AS Course,
        m.Title                          AS Module,
        l.Title                          AS Lesson,
        ISNULL(l.EstimatedMinutes, 0)    AS Minutes,
        CASE WHEN m.Id IS NULL      THEN 'Module Missing'
             WHEN l.Id IS NULL      THEN 'Lesson Missing'
             WHEN l.IsPublished = 0 THEN 'Draft'
             ELSE 'Ready' END            AS Status
FROM    academic.Courses AS c
LEFT JOIN content.CourseModules AS m ON m.CourseId = c.Id
LEFT JOIN content.Lessons AS l       ON l.ModuleId = m.Id
ORDER BY c.Title ASC, m.SortOrder ASC, l.SortOrder ASC;
GO

-- Task 10
SELECT  ip.EmployeeNumber                                   AS EmployeeNo,
        CONCAT(u.FirstName, N' ', u.LastName)               AS Instructor,
        ip.AcademicTitle                                    AS Title,
        c.Title                                             AS Course,
        sec.SectionCode                                     AS Section,
        DATEDIFF(MONTH, ip.HireDate, SYSUTCDATETIME())      AS MonthsOfService,
        CASE si.IsPrimary WHEN 1 THEN 'Lead Instructor'
                          WHEN 0 THEN 'Supporting Instructor' END AS Responsibility
FROM    [identity].InstructorProfiles AS ip
INNER JOIN [identity].Users AS u              ON u.Id = ip.UserId
LEFT JOIN delivery.SectionInstructors AS si   ON si.InstructorId = ip.Id
LEFT JOIN delivery.Sections AS sec            ON sec.Id = si.SectionId
LEFT JOIN academic.Courses AS c               ON c.Id = sec.CourseId
ORDER BY ip.HireDate ASC, Instructor ASC, ip.EmployeeNumber, c.Title, sec.SectionCode;
GO

-- Task 11
SELECT  s.StudentNumber                          AS StudentNo,
        CONCAT(u.FirstName, N' ', u.LastName)    AS Name,
        c.Code                                   AS Code,
        c.Title                                  AS Course,
        sec.SectionCode                          AS Section,
        c.PassingScore                           AS PassMark,
        e.FinalScore                             AS Score,
        e.FinalScore - c.PassingScore            AS Difference,
        CASE WHEN e.FinalScore IS NULL           THEN 'Pending'
             WHEN e.FinalScore >= c.PassingScore THEN 'Passed'
             ELSE 'Failed' END                   AS Result
FROM    delivery.Enrollments AS e
INNER JOIN delivery.Sections AS sec           ON sec.Id = e.SectionId
INNER JOIN academic.Courses AS c              ON c.Id = sec.CourseId
INNER JOIN [identity].StudentProfiles AS s    ON s.Id = e.StudentId
INNER JOIN [identity].Users AS u              ON u.Id = s.UserId
ORDER BY c.Title ASC, e.FinalScore DESC;
GO

-- Task 12
-- ref.EnrollmentStatuses says which statuses hold a seat (CountsTowardCapacity).
-- NULLIF turns a capacity of 0 into NULL, so there is no divide by zero.
SELECT  c.Title                          AS Course,
        sec.SectionCode                  AS Section,
        sec.Capacity                     AS Capacity,
        COUNT(*)                         AS SeatsTaken,
        sec.Capacity - COUNT(*)          AS SeatsLeft,
        CAST(COUNT(*) * 100.0 / NULLIF(sec.Capacity, 0) AS DECIMAL(9, 2)) AS OccupancyPercent
FROM    delivery.Sections AS sec
INNER JOIN academic.Courses AS c          ON c.Id = sec.CourseId
INNER JOIN delivery.Enrollments AS e      ON e.SectionId = sec.Id
INNER JOIN ref.EnrollmentStatuses AS es   ON es.Id = e.EnrollmentStatusId
WHERE   c.IsActive = 1
  AND   es.CountsTowardCapacity = 1
GROUP BY sec.Id, c.Title, sec.SectionCode, sec.Capacity
HAVING  COUNT(*) >= 20
ORDER BY OccupancyPercent DESC, sec.SectionCode ASC;
GO

-- Task 13
SELECT  c.Code                                       AS Code,
        c.Title                                      AS Course,
        COUNT(*)                                     AS Graded,
        MAX(e.FinalScore)                            AS Highest,
        MIN(e.FinalScore)                            AS Lowest,
        CAST(AVG(e.FinalScore) AS DECIMAL(5, 2))     AS Average,
        SUM(CASE WHEN e.FinalScore >= c.PassingScore THEN 1 ELSE 0 END) AS Passed,
        SUM(CASE WHEN e.FinalScore <  c.PassingScore THEN 1 ELSE 0 END) AS Failed
FROM    academic.Courses AS c
INNER JOIN delivery.Sections AS sec    ON sec.CourseId = c.Id
INNER JOIN delivery.Enrollments AS e   ON e.SectionId = sec.Id
WHERE   c.IsActive = 1
  AND   e.FinalScore IS NOT NULL
GROUP BY c.Id, c.Code, c.Title
HAVING  COUNT(*) >= 10
   AND  AVG(e.FinalScore) >= 85
ORDER BY Average DESC, c.Code ASC;
GO

-- Task 14
SELECT  YEAR(e.EnrolledAtUtc)                AS [Year],
        MONTH(e.EnrolledAtUtc)               AS MonthNumber,
        DATENAME(MONTH, MIN(e.EnrolledAtUtc)) AS [Month],
        COUNT(*)                             AS Enrollments,
        COUNT(DISTINCT e.StudentId)          AS Students,
        COUNT(DISTINCT sec.CourseId)         AS Courses
FROM    delivery.Enrollments AS e
INNER JOIN delivery.Sections AS sec ON sec.Id = e.SectionId
WHERE   e.EnrolledAtUtc >= DATEFROMPARTS(YEAR(SYSUTCDATETIME()), 1, 1)
  AND   e.EnrolledAtUtc <  DATEFROMPARTS(YEAR(SYSUTCDATETIME()) + 1, 1, 1)
GROUP BY YEAR(e.EnrolledAtUtc), MONTH(e.EnrolledAtUtc)
HAVING  COUNT(*) >= 20
ORDER BY [Year] ASC, MonthNumber ASC;
GO

-- Task 15
SELECT  c.Code   AS Code,
        c.Title  AS Course,
        c.Price  AS Price
FROM    academic.Courses AS c
WHERE   c.IsActive = 1
  AND   c.Price > (SELECT AVG(o.Price) FROM academic.Courses AS o WHERE o.IsActive = 1)
ORDER BY c.Price DESC, c.Code ASC;
GO

-- Task 16
-- TOP (2) is taken from the distinct credit levels, not from the courses.
SELECT  c.Code                     AS Code,
        c.Title                    AS Course,
        CAST(c.CreditHours AS INT) AS CreditHours,
        c.Price                    AS Price
FROM    academic.Courses AS c
WHERE   c.IsActive = 1
  AND   c.CreditHours IN (SELECT DISTINCT TOP (2) o.CreditHours
                          FROM   academic.Courses AS o
                          WHERE  o.IsActive = 1
                          ORDER BY o.CreditHours DESC)
ORDER BY c.CreditHours DESC, c.Price DESC, c.Code ASC;
GO

-- Task 17
SELECT  c.Code                     AS Code,
        c.Title                    AS Course,
        CAST(c.CreditHours AS INT) AS CreditHours,
        c.Price                    AS Price
FROM    academic.Courses AS c
WHERE   c.IsActive = 1
  AND   c.Price = (SELECT MAX(o.Price)
                   FROM   academic.Courses AS o
                   WHERE  o.IsActive = 1
                     AND  o.Price < (SELECT MAX(x.Price)
                                     FROM   academic.Courses AS x
                                     WHERE  x.IsActive = 1))
ORDER BY c.CreditHours DESC, c.Title ASC, c.Code ASC;
GO

-- Task 18
SELECT  UPPER(d.Name)  AS Department,
        c.Code         AS Code,
        c.Title        AS Course,
        c.Price        AS Price
FROM    academic.Courses AS c
INNER JOIN academic.Departments AS d ON d.Id = c.DepartmentId
WHERE   c.IsActive = 1
  AND   c.Price = (SELECT MAX(o.Price)
                   FROM   academic.Courses AS o
                   WHERE  o.DepartmentId = c.DepartmentId
                     AND  o.IsActive = 1)
ORDER BY d.Name ASC, c.Title ASC, c.Code ASC;
GO

-- Task 19
SELECT  d.Name                                          AS Department,
        COUNT(*)                                        AS GradedCourses,
        CAST(AVG(ca.CourseAverage) AS DECIMAL(5, 2))    AS DepartmentAverage
FROM    (SELECT c.DepartmentId, AVG(e.FinalScore) AS CourseAverage
         FROM   academic.Courses AS c
         INNER JOIN delivery.Sections AS sec    ON sec.CourseId = c.Id
         INNER JOIN delivery.Enrollments AS e   ON e.SectionId = sec.Id
         WHERE  e.FinalScore IS NOT NULL
         GROUP BY c.Id, c.DepartmentId) AS ca
INNER JOIN academic.Departments AS d ON d.Id = ca.DepartmentId
GROUP BY d.Id, d.Name
ORDER BY DepartmentAverage DESC, d.Name ASC;
GO

-- Task 20
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- Developer A
SELECT DISTINCT
    s.Id,
    s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
    ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;
GO

-- Developer B
SELECT
    s.Id,
    s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS
(
    SELECT 1
    FROM delivery.Enrollments AS e
    WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- 20.1 Same rows? Both differences must be 0.
WITH A AS
(
    SELECT DISTINCT s.Id, s.StudentNumber
    FROM [identity].StudentProfiles AS s
    INNER JOIN delivery.Enrollments AS e ON e.StudentId = s.Id
),
B AS
(
    SELECT s.Id, s.StudentNumber
    FROM [identity].StudentProfiles AS s
    WHERE EXISTS (SELECT 1 FROM delivery.Enrollments AS e WHERE e.StudentId = s.Id)
)
SELECT  (SELECT COUNT(*) FROM A) AS RowsA,
        (SELECT COUNT(*) FROM B) AS RowsB,
        (SELECT COUNT(*) FROM (SELECT * FROM A EXCEPT SELECT * FROM B) AS x) AS InANotInB,
        (SELECT COUNT(*) FROM (SELECT * FROM B EXCEPT SELECT * FROM A) AS y) AS InBNotInA;
GO
