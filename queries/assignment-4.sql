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
