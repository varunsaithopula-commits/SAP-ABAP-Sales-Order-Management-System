# ABAP Dictionary (DDIC) Specifications

## 1. Domains (`ZD_*`)

| Domain | Data Type | Length | Decimals | Case-Sensitive | Notes |
| :--- | :--- | :---: | :---: | :---: | :--- |
| `ZD_CUST_ID` | `CHAR` | 10 | 0 | No | Customer ID |
| `ZD_PROD_ID` | `CHAR` | 10 | 0 | No | Product ID |
| `ZD_ORDER_ID` | `CHAR` | 10 | 0 | No | Sales Order ID (matches `ZSO_ID`) |
| `ZD_ITEM_NO` | `NUMC` | 6 | 0 | No | Item number (`000010`, `000020`, ...) |
| `ZD_NAME60` | `CHAR` | 60 | 0 | Yes | Customer / Product name |
| `ZD_EMAIL` | `CHAR` | 100 | 0 | Yes | Email address |
| `ZD_PHONE` | `CHAR` | 20 | 0 | No | Phone number |
| `ZD_ADDRESS` | `CHAR` | 120 | 0 | Yes | Street address |
| `ZD_CITY` | `CHAR` | 40 | 0 | Yes | City name |
| `ZD_DESC255` | `CHAR` | 255 | 0 | Yes | Product description |
| `ZD_PRICE` | `CURR` | 13 | 2 | No | Unit price |
| `ZD_AMOUNT` | `CURR` | 15 | 2 | No | Item / Order total amount |
| `ZD_QUANTITY` | `QUAN` | 13 | 3 | No | Stock / Order quantity |
| `ZD_ORDER_STATUS` | `CHAR` | 10 | 0 | No | Fixed values: `NEW`, `CONFIRMED`, `CANCELLED`, `COMPLETED` |

## 2. Data Elements (`ZDE_*`)
- `ZDE_CUST_ID` -> `ZD_CUST_ID`
- `ZDE_CUST_NAME` -> `ZD_NAME60`
- `ZDE_EMAIL` -> `ZD_EMAIL`
- `ZDE_PHONE` -> `ZD_PHONE`
- `ZDE_ADDRESS` -> `ZD_ADDRESS`
- `ZDE_CITY` -> `ZD_CITY`
- `ZDE_PROD_ID` -> `ZD_PROD_ID`
- `ZDE_PROD_NAME` -> `ZD_NAME60`
- `ZDE_PROD_DESC` -> `ZD_DESC255`
- `ZDE_PRICE` -> `ZD_PRICE`
- `ZDE_STOCK_QTY` -> `ZD_QUANTITY`
- `ZDE_ORDER_ID` -> `ZD_ORDER_ID`
- `ZDE_ITEM_NO` -> `ZD_ITEM_NO`
- `ZDE_ORDER_QTY` -> `ZD_QUANTITY`
- `ZDE_ITEM_TOTAL` -> `ZD_AMOUNT`
- `ZDE_TOTAL_AMT` -> `ZD_AMOUNT`
- `ZDE_ORDER_STATUS` -> `ZD_ORDER_STATUS`
- `ZDE_ORDER_DATE` -> `DATUM` (standard domain)
- `ZDE_CREATED_ON` -> `DATUM` (standard domain)

## 3. Lock Objects (`SE11`)
- `EZ_PRODUCT` — Primary table `ZPRODUCT`, Lock Mode `E` (Exclusive, cumulative).
- `EZ_SALES_ORDER` — Primary table `ZSALES_ORDER`, Lock Mode `E` (Exclusive, cumulative).

## 4. Number Range (`SNRO`)
- Object: `ZSO_ID`, Domain: `ZD_ORDER_ID`, Interval `01`: `0000000001` to `9999999999` (Internal).

## 5. Message Class (`ZMSG_SALES`)
- `001`–`004`: Customer validation & success messages
- `010`–`015`: Product & stock validation messages
- `020`–`032`: Sales order, status, locking, number range & DB error messages
