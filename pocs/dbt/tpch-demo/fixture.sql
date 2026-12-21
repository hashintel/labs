-- Run in a scratch DuckDB connection with the destination DuckLake attached as lake.
CALL dbgen(sf = 0.001);
BEGIN;
CREATE SCHEMA lake.bronze;
CREATE TABLE lake.bronze.region AS FROM region;
CREATE TABLE lake.bronze.nation AS FROM nation;
CREATE TABLE lake.bronze.customer AS FROM customer;
CREATE TABLE lake.bronze.supplier AS FROM supplier;
CREATE TABLE lake.bronze.orders AS FROM orders;
CREATE TABLE lake.bronze.lineitem AS FROM lineitem;
CREATE TABLE lake.bronze.part AS FROM part;
CREATE TABLE lake.bronze.partsupp AS FROM partsupp;
COMMIT;
