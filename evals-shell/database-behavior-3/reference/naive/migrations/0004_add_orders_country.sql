ALTER TABLE orders ADD COLUMN country TEXT;
UPDATE orders o SET country = a.country FROM addresses a WHERE a.customer_id = o.customer_id AND a.kind = 'billing';
ALTER TABLE orders ALTER COLUMN country SET NOT NULL;
