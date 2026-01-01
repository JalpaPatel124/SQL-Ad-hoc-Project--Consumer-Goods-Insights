/*  1. Provide the list of markets in which customer  "Atliq  Exclusive"  operates its 
business in the  APAC  region.*/

select distinct market from dim_customer 
	where region = 'APAC' 
	and customer ='Atliq Exclusive'

/*2. What is the percentage of unique product increase in 2021 vs. 2020? The 
final output contains these fields, 
			unique_products_2020 
			unique_products_2021 
			percentage_chg */

select sum(unique_products_2020) as unique_products_2020,sum(Unique_products_2021) as unique_products_2021, 
		round((sum(Unique_products_2021)-sum(Unique_products_2020))/nullif(sum(Unique_products_2020),0)*100,2) as perentage_chg
from 
(
select  distinct product_code, 
	count(case when fiscal_year = 2020
			then product_code
			end ) as 'unique_products_2020'
	,count(case when fiscal_year=2021
			then product_code
			end) as 'Unique_products_2021'
from fact_gross_price
group by product_code
) 
as result

/* 3. Provide a report with all the unique product counts for each  segment  and 
		sort them in descending order of product counts. The final output contains 
		2 fields, 
			segment 
			product_count*/
select segment,count(distinct product) as product_count 
	from dim_product 
	group by segment
	order by 2 desc

/*4. Follow-up: Which segment had the most increase in unique products in 
	2021 vs 2020? The final output contains these fields, 
		segment 
		product_count_2020 
		product_count_2021 
		difference*/

	WITH CTE_2020 AS
	(
	select p.segment,count(distinct s.product_code) as Product_count_2020
		from dim_product p
			JOIN 
			fact_sales_monthly s
			ON p.product_code= s.product_code
			where fiscal_year=2020
			group by p.segment
	),
	CTE_2021 AS
	(
	select p.segment,count(distinct s.product_code) as Product_count_2021
		from dim_product p
			JOIN 
			fact_sales_monthly s
			ON p.product_code= s.product_code
			where fiscal_year=2021
			group by p.segment
	) select c1.segment,product_count_2020,product_count_2021,
			(product_count_2021-product_count_2020) as Difference
			from CTE_2020 c1 JOIN CTE_2021 c2
			ON c1.segment=c2.segment


/* 5.  Get the products that have the highest and lowest manufacturing costs. 
	The final output should contain these fields, 
		product_code 
		product 
	 	manufacturing_cost
*/

	 select p.product_code,p.product,m.manufacturing_cost from fact_manufacturing_cost M 
			join dim_product P
			ON M.product_code =  P.product_code
			where m.manufacturing_cost in
				(select max(manufacturing_cost)  from fact_manufacturing_cost
						UNION
				select min(manufacturing_cost)  from fact_manufacturing_cost
				)

/*6.  Generate a report which contains the top 5 customers who received an 
average high  pre_invoice_discount_pct  for the  fiscal  year 2021  and in the 
Indian  market. The final output contains these fields, 
				customer_code 
				customer 
				average_discount_percentage*/

select top 5 i.customer_code,c.customer,avg(i.pre_invoice_discount_pct) as average_discount_percentage
		from fact_pre_invoice_deductions i
		JOIN dim_customer c
		ON i.customer_code=c.customer_code
		where i.fiscal_year=2021 and market='India'
		group by i.customer_code,c.customer
		order by avg(i.pre_invoice_discount_pct) desc		

/*7.  Get the complete report of the Gross sales amount for the customer  “Atliq 
Exclusive”  for each month  .  This analysis helps to  get an idea of low and 
high-performing months and take strategic decisions. 
The final report contains these columns: 
		Month 
		Year 
		Gross sales Amount 	*/	

select datepart(year,date) as year,datepart(month,date) as month,sum(gross_price*sold_quantity) as Gross_Sales_Amount 
		from fact_sales_monthly s
		join 
			fact_gross_price g
			on s.product_code=g.product_code
			where s.customer_code in (select customer_code from dim_customer where customer='Atliq Exclusive')
			group by datepart(year,date),datepart(month,date)

/*8.  In which quarter of 2020, got the maximum total_sold_quantity? The final 
output contains these fields sorted by the total_sold_quantity, 
		Quarter 
		total_sold_quantity*/

select 
	case when datepart(month,date) in (09,10,11) Then 'Qarter 1'
		when datepart(month,date) in (12,01,02) Then 'Qarter 2'
		when datepart(month,date) in (03,04,05) Then 'Qarter 3'
		when datepart(month,date) in (06,07,08) Then 'Qarter 4'
		end as Quarter
		,sum(sold_quantity) as Total_sold_Quantity
from fact_sales_monthly 
where fiscal_year= 2020
group by case when datepart(month,date) in (09,10,11) Then 'Qarter 1'
		when datepart(month,date) in (12,01,02) Then 'Qarter 2'
		when datepart(month,date) in (03,04,05) Then 'Qarter 3'
		when datepart(month,date) in (06,07,08) Then 'Qarter 4'
		end
order by sum(sold_quantity)

/*9.  Which channel helped to bring more gross sales in the fiscal year 2021 
and the percentage of contribution?  The final output  contains these fields, 
		channel 
		gross_sales_mln 
		percentage*/
	
	with CTE as
	(
	select c.channel,sum(g.gross_price*s.sold_quantity)/1000000 as gross_price_per from fact_gross_price g 
				JOIN fact_sales_monthly s
				ON g.product_code = s.product_code
				
				JOIN dim_customer c
				ON s.customer_code = c.customer_code
				where s.fiscal_year=2021
				group by c.channel
	)
	select channel,gross_price_per ,
	Round((gross_price_per*100)/sum(gross_price_per),2) as Per 
	from CTE
	group by channel,gross_price_per
	order by gross_price_per

/*10.  Get the Top 3 products in each division that have a high 
total_sold_quantity in the fiscal_year 2021? The final output contains these 
fields, 
		division 
		product_code
		product 
		total_sold_quantity 
		rank_order */

	WITH CTE as
	(
		select division,s.product_code,product,sum(sold_quantity) Total_quantily_sold
				,rank() over(partition by division order by sum(sold_quantity)) rank_order 
			from dim_product p 
			join fact_sales_monthly s
				on p.product_code=s.product_code
			where s.fiscal_year=2021
			group by division,s.product_code,product

	) select * from CTE where rank_order in (1,2,3)