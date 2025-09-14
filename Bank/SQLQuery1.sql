use BankDB
select * from BankDB.dbo.Accounts
select * from BankDB.dbo.Branches
select * from BankDB.dbo.Customers
select * from BankDB.dbo.Employees

select * from BankDB.dbo.LoanPayments
select * from BankDB.dbo.Loans
select * from BankDB.dbo.Transactions

--1.Hər filial üzrə işçi sayı,orta maaşı, minimum maaş və maximum maaşı tapaq

select b.BranchName,
       count(e.EmployeeID) isci_sayi,
	   cast(AVG(e.salary) as int) ortalama_maas,
	   cast(max(e.salary) as int) maximum_maas,
	   cast(min(e.salary) as int) minimum_maas
	   from Employees e
	   join Branches b on e.BranchID=b.BranchID 
	   group by b.BranchName
       order by ortalama_maas desc   

---2.Hər müştərinin hesab sayı və toplam balansı

select c.CustomerID,
       c.FirstName +' '+c.LastName Customer,
	   count(a.AccountID) hesab_sayi,
	   sum(a.Balance) toplam_balans
	   from Customers c 
join Accounts a on c.CustomerID=a.CustomerID
group by c.CustomerID,c.FirstName,c.LastName

---3.Son 30 gündə ən aktiv müştəriler.
select c.CustomerID,c.FirstName,c.LastName,
       count(t.TransactionID) transaction_count,
	   sum(t.amount) total_amount from Customers c
join Accounts a on a.CustomerID=c.CustomerID
join Transactions t on t.AccountID=a.AccountID
where t.TransactionDate>=DATEADD(DAY,-30,GETDATE())
group by c.CustomerID,c.FirstName,c.LastName
order by total_amount desc

---4. hər bir müştərinin toplam kreditinin toplam balansina nisbətinin tapılması,kredit ödənişlərinə görə risklərin müəyyən edilməsi

WITH customerstatus AS (
    SELECT 
        c.CustomerID,
        c.FirstName + ' ' + c.LastName AS Customer,
        SUM(a.balance) AS Total_Balance,
        SUM(l.LoanAmount) AS Total_Loan,
        COUNT(t.TransactionID) AS Transaction_Count,
        CASE 
            WHEN SUM(a.balance) = 0 THEN NULL
            ELSE (SUM(l.LoanAmount) * 1.0 / SUM(a.balance)) 
        END AS LoanToBalanceRatio 
    FROM Customers c
    LEFT JOIN Accounts A ON C.CustomerID = A.CustomerID
    LEFT JOIN Loans L ON C.CustomerID = L.CustomerID
    LEFT JOIN Transactions T ON A.AccountID = T.AccountID
    GROUP BY c.CustomerID, c.FirstName, c.LastName
),
customer_risk AS (
    SELECT *,
           NTILE(3) OVER (ORDER BY LoanToBalanceRatio ASC) AS RiskBucket
    FROM customerstatus
)
SELECT *,
       CASE RiskBucket
           WHEN 1 THEN 'low-risk'
           WHEN 2 THEN 'medium-risk'
           ELSE 'high-risk'
       END AS PaymentRiskSegment,
       FORMAT(LoanToBalanceRatio,'N2') + '%' AS LoanToBalanceRatioFormatted 
FROM customer_risk
ORDER BY LoanToBalanceRatio ASC;



--5.en cox kredit veren 3 fillial

with loan_count as(
     select 
	    distinct b.BranchName,
        count(l.LoanID)  AS count_loan
        from Branches b
        left join Loans l on b.BranchID=l.BranchId
        group by b.BranchName),
ranked_loans as (
        select *, 
		DENSE_RANK() over(order by count_loan desc) as rn 
     from loan_count)
select * from  ranked_loans
	 where rn<=3

--6.en cox hansi ayda  kredit goturulur

select Top 1
       Datename(MONTH,l.StartDate) month_name,
       count(l.loanid) as count_loan
	 from Loans l
group by year(l.Startdate),Datename(MONTH,l.StartDate)
order by count_loan desc




---7.tranzaksiya tiplerine gore qruplasdirin. her bir birinin ayrili ayriliqda sayini tap

select t.TransactionType,count(t.TransactionType) Transaction_count
from BankDB.dbo.Transactions t
group by t.TransactionType


---8.her filialda en cox maas alan 5 isci, burada eyni maasi alanlar varsa o da gosterilsin

with ranked_salary as(
select b.BranchName,
       e.FirstName,
       e.LastName,
	   e.Salary,
	   dense_rank() over(partition by b.BranchID order by salary desc) as rn
	   from Employees e
	   left join Branches b on e.BranchID=b.BranchID
	   )
select BranchName,
       CONCAT(FirstName,' ',LastName) Employee_name,
	   Salary,
	   rn
	   from ranked_salary 
	   where rn<=5
	   order by BranchName,rn,Salary desc


---9.her ay ne qeder isci qebul olunub

select  datename(month,e.HireDate) month,
        count(e.EmployeeID) count_employee
        from Employees e

group by datename(month,e.HireDate)
