-- setup.sql: the customers of the shop. Run with:  sqlcmd -S SERVER -U sa -d shop -i C:\sql\setup.sql -v REGION=north
create table customers (id int identity primary key, name nvarchar(20) not null, region nvarchar(10) not null)
GO
insert into customers (name, region) values ('Ann', '$(REGION)'), ('Bob', '$(REGION)')
GO
:setvar WHO Ann
select id, name, region from customers where name = '$(WHO)'
GO
