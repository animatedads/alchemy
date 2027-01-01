-- the payroll of the shop. Architecture: Tom Dyer. Model: Claude (Opus 5.6)
CREATE DATABASE Payroll
GO
USE Payroll
CREATE TABLE Staff (Id INT NOT NULL PRIMARY KEY, Name NVARCHAR(30) NOT NULL, Department NVARCHAR(20) NOT NULL)
CREATE TABLE Pay (Id INT NOT NULL PRIMARY KEY, Amount DECIMAL(9,2) NOT NULL, Paid DATETIME)
INSERT INTO Staff (Id, Name, Department) VALUES (1, 'ann', 'Finance'), (2, 'ben', 'Sales'), (3, 'priya', 'Finance')
INSERT INTO Pay (Id, Amount, Paid) VALUES (1, 2100.00, '2026-11-30 12:00:00'), (2, 1850.50, '2026-11-30 12:00:00'), (3, 2400.00, NULL)
GO
CREATE LOGIN [SHOP\GG-Finance] FROM WINDOWS
CREATE LOGIN [SHOP\Domain Users] FROM WINDOWS
CREATE USER [SHOP\GG-Finance]
CREATE USER [SHOP\Domain Users]
ALTER ROLE db_datareader ADD MEMBER [SHOP\GG-Finance]
GRANT SELECT ON Staff TO [SHOP\Domain Users]
