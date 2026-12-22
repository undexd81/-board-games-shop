-- PostgreSQL: запускать в новой пустой базе данных.
BEGIN;
CREATE TABLE customers (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 full_name varchar(200) NOT NULL,
 phone varchar(30) UNIQUE,
 email varchar(254),
 created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE employees (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 full_name varchar(200) NOT NULL,
 role varchar(30) NOT NULL CHECK (role IN ('менеджер', 'кладовщик')),
 phone varchar(30)
);
CREATE TABLE games (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 title varchar(200) NOT NULL,
 publisher varchar(150), genre varchar(100),
 age_limit smallint NOT NULL CHECK (age_limit >= 0),
 players_from smallint NOT NULL CHECK (players_from > 0),
 players_to smallint NOT NULL CHECK (players_to >= players_from),
 price numeric(12,2) NOT NULL CHECK (price >= 0),
 stock_quantity integer NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
 reserved_quantity integer NOT NULL DEFAULT 0 CHECK (reserved_quantity >= 0 AND reserved_quantity <= stock_quantity),
 sku varchar(50) NOT NULL UNIQUE
);
CREATE TABLE suppliers (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 name varchar(200) NOT NULL UNIQUE,
 phone varchar(30), email varchar(254)
);
CREATE TABLE orders (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 customer_id bigint REFERENCES customers(id),
 employee_id bigint NOT NULL REFERENCES employees(id),
 status varchar(20) NOT NULL CHECK (status IN ('создан', 'оплачен', 'выдан', 'отменён')),
 created_at timestamptz NOT NULL DEFAULT now(),
 paid_at timestamptz, issued_at timestamptz,
 total_amount numeric(12,2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
 CHECK (paid_at IS NULL OR paid_at >= created_at),
 CHECK (issued_at IS NULL OR (paid_at IS NOT NULL AND issued_at >= paid_at)),
 CHECK ((status = 'создан' AND paid_at IS NULL AND issued_at IS NULL)
     OR (status = 'оплачен' AND paid_at IS NOT NULL AND issued_at IS NULL)
     OR (status = 'выдан' AND paid_at IS NOT NULL AND issued_at IS NOT NULL)
     OR (status = 'отменён' AND paid_at IS NULL AND issued_at IS NULL))
);
CREATE TABLE order_items (
 order_id bigint NOT NULL REFERENCES orders(id),
 game_id bigint NOT NULL REFERENCES games(id),
 quantity integer NOT NULL CHECK (quantity > 0),
 unit_price numeric(12,2) NOT NULL CHECK (unit_price >= 0),
 PRIMARY KEY (order_id, game_id)
);
CREATE TABLE deliveries (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 supplier_id bigint NOT NULL REFERENCES suppliers(id),
 employee_id bigint NOT NULL REFERENCES employees(id),
 status varchar(20) NOT NULL CHECK (status IN ('создана', 'принята')),
 received_at timestamptz,
 invoice_number varchar(100) UNIQUE,
 CHECK ((status = 'создана' AND received_at IS NULL) OR (status = 'принята' AND received_at IS NOT NULL))
);
CREATE TABLE delivery_items (
 delivery_id bigint NOT NULL REFERENCES deliveries(id),
 game_id bigint NOT NULL REFERENCES games(id),
 quantity integer NOT NULL CHECK (quantity > 0),
 unit_cost numeric(12,2) NOT NULL CHECK (unit_cost >= 0),
 PRIMARY KEY (delivery_id, game_id)
);
COMMIT;
