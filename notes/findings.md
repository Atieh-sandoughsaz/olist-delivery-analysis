# Findings log

Running notes on the Olist data. These feed the README later.

## Data quality

- **775 orders (0.8%) have no items.** 603 are `unavailable`, 164 are `canceled`, and 8 are `created` (5), `invoiced` (2) or `shipped` (1). The first two groups never became real sales. The last 8 are odd and not worth chasing. Found with a LEFT JOIN from `orders` to `order_items`, filtered to `oi.order_id IS NULL`.
- **2,965 orders have no delivery date** (`order_delivered_customer_date IS NULL`). They can't be measured for lateness, so they are excluded from the delivery analysis.
- **`order_items` has more rows than `orders`** (112,650 vs 99,441) because one order can have several items. A join to `order_items` returns one row per item, so count `DISTINCT order_id` when counting orders.
- **Every item has a matching product and seller.** The 5-table inner join (orders, customers, order_items, products, sellers) returned 112,650 rows, the same as `order_items`, so nothing was lost.
- **768 orders have no review.** Inner join `orders` to `order_reviews` returns 99,224 rows. The left join returns 99,992. The difference is the unreviewed orders.
- **Some orders have more than one review.** The left join returned more rows (99,992) than there are orders (99,441), so a join to `order_reviews` can repeat an order.
- **97.0% of orders are `delivered`** (96,478 of 99,441). The rest are `shipped` (1,107), `canceled` (625), `unavailable` (609), `invoiced` (314), `processing` (301), `created` (5) and `approved` (2).
- **8 orders are `delivered` but have no delivery date.** They can't be measured for lateness and are excluded.
- **About 6 orders have a delivery date but are not `delivered`** (96,476 orders have a date; 96,478 - 8 = 96,470 delivered with a date). For the delay metric, filter on both `order_status = 'delivered'` and a non-empty delivery date.

## Results

- **Overall late rate is 6.77%.** Of 96,470 delivered orders with a delivery date, 6,534 arrived after the estimated day. **Late = delivery date later than estimated date, ignoring the time of day.** The estimated date is stored as midnight, so comparing full timestamps counted same-day deliveries as late (7,826 orders, 8.11%). 1,292 orders were affected. Orders in scope: `order_status = 'delivered'` and a non-empty delivery date.
- **Headline: late orders get much lower review scores.** On-time orders average 4.29 (89,944 review rows), late orders average 2.27 (6,409 review rows), a gap of about 2 points. First-pass result used an inner join to `order_reviews`. **Confirmed with a CTE** that averages the reviews to one score per order and left joins from delivered orders: on time 4.29 (89,443 of 89,936 orders have a review), late 2.27 (6,381 of 6,534). The result did not change, so it is robust. 646 delivered orders have no review. This shows a link, not proof of cause.
- **Late rate varies a lot by customer state.** Worst: AL 21.41%, MA 17.43%, SE 15.22%, PI 13.87%, CE 13.76%, all in the north-east. RJ is 12.11% on 12,350 orders. SP, the biggest state, is 4.49% on 40,494 orders. Best: AM 2.76%, RO 2.88%, AP 2.99%, AC 3.75%, but these have few orders (AP 67, AC 80), so apply a minimum order count (for example 100) in rankings.
- **Late rate by product category is much more even than by state.** Categories with at least 100 orders range from 2.52% (construction_tools_safety) to 11.78% (audio). Next worst: home_confort 9.44%, fashion_underwear_beach 9.40%, books_technical 8.20%. The biggest categories sit near the average: health_beauty 7.51% (8,647 orders), bed_bath_table 7.43% (9,272), sports_leisure 6.57% (7,529). Region explains late delivery better than category. 1,412 orders (7.22% late) have no category or no English translation. An order with items in several categories counts once per category, so category order counts add up to more than 96,470.
- **Some sellers have very high late rates.** Among sellers with at least 30 delivered orders, the worst 20 range from 17.14% to 32.56% (worst: seller `ede0c036...`, SP, 14 of 43 orders late). Most of the worst 20 are in SP, but SP also has most sellers, so compare share of sellers with share of worst sellers before drawing a conclusion. One seller stands out for volume: `06a2c3af...` in MA, 389 orders, 19.02% late. Rates on 30 to 50 orders are noisy.
- **Worst sellers within each state (window function).** Ranking sellers with at least 30 orders inside each state (`RANK() OVER (PARTITION BY seller_state ...)`) covers 13 states. The worst seller per state ranges from 3.56% (PE) to 32.56% (SP). MA has a single qualifying seller (389 orders, 19.02% late). Some large sellers are reliable: BA 348 orders at 3.45%, PE 337 orders at 3.56%.
- **Late orders are concentrated in a small group of sellers.** Ranking sellers by number of late orders and adding a running total (`SUM() OVER`): the top 20 sellers account for 24.61% of late orders, the top 50 for 38.11%, and the top 100 (about 3% of roughly 3,000 sellers) for 50.45%. Caution: this ranks by count, so big sellers rank high simply because they ship a lot. The top 100 also ship 41.96% of all seller orders (top 20: 20.50%), so their 50.45% share of late orders is mostly because they are big, and only moderately because they are worse.

## Things to check later


- Why do remote northern states (AM, AC, RO) have low late rates? Possible hypothesis: Olist sets longer estimated delivery dates there. Check the average gap between purchase and estimated date by state.

- Decide how to handle orders with more than one review (for example, keep only the latest review per order) before averaging scores. Plan to do this with a CTE in Week 2.

## Checks that came back clean

- No delivered order has a delivery date earlier than its purchase date.

## More data quality

- **`order_reviews.review_id` is not unique.** 99,224 rows but only 98,410 distinct review IDs, so 814 rows repeat an ID. That is why the table has no primary key.
