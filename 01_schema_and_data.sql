
CREATE SCHEMA IF NOT EXISTS dyson_cx;
SET search_path = dyson_cx;

-- Product 
CREATE TABLE products (
    product_id      SERIAL PRIMARY KEY,
    product_code    VARCHAR(20)  NOT NULL UNIQUE,
    product_name    VARCHAR(120) NOT NULL,
    category        VARCHAR(60)  NOT NULL,  -- 'Vacuum', 'Hair Care', 'Air Treatment', 'Lighting'
    sub_category    VARCHAR(60),
    launch_date     DATE,
    price_gbp       NUMERIC(8,2),
    is_flagship     BOOLEAN DEFAULT FALSE
);

-- Markey
CREATE TABLE markets (
    market_id       SERIAL PRIMARY KEY,
    market_code     CHAR(3)      NOT NULL UNIQUE,
    market_name     VARCHAR(80)  NOT NULL,
    region          VARCHAR(40)  NOT NULL,  -- EMEA, APAC, Americas
    currency        CHAR(3)      NOT NULL
);

-- Sales channels
CREATE TABLE channels (
    channel_id      SERIAL PRIMARY KEY,
    channel_name    VARCHAR(60)  NOT NULL UNIQUE,  -- 'dyson.com', 'Retail', 'Amazon', 'John Lewis'
    channel_type    VARCHAR(30)  NOT NULL           -- 'DTC', 'Marketplace', 'Retail Partner'
);

-- Customers 
CREATE TABLE customers (
    customer_id     SERIAL PRIMARY KEY,
    customer_uuid   UUID         NOT NULL UNIQUE DEFAULT gen_random_uuid(),
    market_id       INTEGER      NOT NULL REFERENCES markets(market_id),
    acquisition_ch  INTEGER      REFERENCES channels(channel_id),
    first_purchase  DATE,
    customer_segment VARCHAR(30) -- 'New', 'Returning', 'Loyal', 'Lapsed'
);

-- Core survey / feedback table
CREATE TABLE nps_surveys (
    survey_id           SERIAL PRIMARY KEY,
    customer_id         INTEGER      NOT NULL REFERENCES customers(customer_id),
    product_id          INTEGER      NOT NULL REFERENCES products(product_id),
    channel_id          INTEGER      REFERENCES channels(channel_id),
    survey_date         DATE         NOT NULL,
    nps_score           SMALLINT     NOT NULL CHECK (nps_score BETWEEN 0 AND 10),
    -- Verbatim & sentiment
    verbatim_text       TEXT,
    sentiment           VARCHAR(12)  CHECK (sentiment IN ('positive','neutral','negative')),
    -- Sub-scores (1–5 Likert)
    rating_quality      SMALLINT     CHECK (rating_quality BETWEEN 1 AND 5),
    rating_value        SMALLINT     CHECK (rating_value BETWEEN 1 AND 5),
    rating_design       SMALLINT     CHECK (rating_design BETWEEN 1 AND 5),
    rating_ease_of_use  SMALLINT     CHECK (rating_ease_of_use BETWEEN 1 AND 5),
    rating_support      SMALLINT     CHECK (rating_support BETWEEN 1 AND 5),
    -- Flags
    follow_up_required  BOOLEAN      DEFAULT FALSE,
    follow_up_resolved  BOOLEAN      DEFAULT FALSE,
    -- Derived (computed on insert via trigger or ETL)
    respondent_class    VARCHAR(12) GENERATED ALWAYS AS (
        CASE
            WHEN nps_score >= 9 THEN 'Promoter'
            WHEN nps_score >= 7 THEN 'Passive'
            ELSE 'Detractor'
        END
    ) STORED
);

-- Support tickets linked to surveys
CREATE TABLE support_tickets (
    ticket_id       SERIAL PRIMARY KEY,
    survey_id       INTEGER      REFERENCES nps_surveys(survey_id),
    customer_id     INTEGER      NOT NULL REFERENCES customers(customer_id),
    opened_date     DATE         NOT NULL,
    closed_date     DATE,
    category        VARCHAR(60),   -- 'Product Defect', 'Shipping', 'Usage Query', 'Returns'
    resolution      VARCHAR(40),   -- 'Resolved', 'Escalated', 'Pending'
    csat_score      SMALLINT     CHECK (csat_score BETWEEN 1 AND 5)
);

-- Performance indexes
CREATE INDEX idx_nps_date      ON nps_surveys(survey_date);
CREATE INDEX idx_nps_product   ON nps_surveys(product_id);
CREATE INDEX idx_nps_score     ON nps_surveys(nps_score);
CREATE INDEX idx_nps_class     ON nps_surveys(respondent_class);
CREATE INDEX idx_tickets_date  ON support_tickets(opened_date);


-- SECTION 2: SEED DATA


INSERT INTO markets (market_code, market_name, region, currency) VALUES
('GBR', 'United Kingdom', 'EMEA',     'GBP'),
('USA', 'United States',  'Americas', 'USD'),
('DEU', 'Germany',        'EMEA',     'EUR'),
('JPN', 'Japan',          'APAC',     'JPY'),
('AUS', 'Australia',      'APAC',     'AUD'),
('FRA', 'France',         'EMEA',     'EUR'),
('SGP', 'Singapore',      'APAC',     'SGD'),
('CAN', 'Canada',         'Americas', 'CAD');

INSERT INTO channels (channel_name, channel_type) VALUES
('dyson.com',    'DTC'),
('Amazon',       'Marketplace'),
('John Lewis',   'Retail Partner'),
('Currys',       'Retail Partner'),
('Harvey Norman','Retail Partner'),
('Best Buy',     'Retail Partner');

INSERT INTO products (product_code, product_name, category, sub_category, launch_date, price_gbp, is_flagship) VALUES
('V15-DET',  'Dyson V15 Detect',           'Vacuum',       'Cordless',       '2021-03-22', 649.99, TRUE),
('V12-SLIM', 'Dyson V12 Detect Slim',      'Vacuum',       'Cordless',       '2021-03-22', 499.99, FALSE),
('V8-ORIG',  'Dyson V8 Origin',            'Vacuum',       'Cordless',       '2022-06-01', 299.99, FALSE),
('GEN5-DET', 'Dyson Gen5 Detect',          'Vacuum',       'Cordless',       '2023-09-01', 749.99, TRUE),
('360-VIS',  'Dyson 360 Vis Nav',          'Vacuum',       'Robot',          '2022-03-01', 799.99, TRUE),
('ST-FLOW',  'Dyson Solarcycle Morph',     'Lighting',     'Task Light',     '2020-10-01', 649.99, TRUE),
('AM09-FH',  'Dyson Hot+Cool Fan',         'Air Treatment','Fan Heater',     '2021-04-01', 399.99, FALSE),
('TP09-PUR', 'Dyson Purifier Cool TP09',   'Air Treatment','Purifier Fan',   'zz2022-02-01', 549.99, TRUE),
('HD15-DRY', 'Dyson Supersonic HD15',      'Hair Care',    'Hair Dryer',     '2023-05-01', 449.99, TRUE),
('AH-WRAP',  'Dyson Airwrap Multi-Styler', 'Hair Care',    'Styler',         '2022-09-01', 479.99, TRUE),
('CY-CORS',  'Dyson Corrale Straightener', 'Hair Care',    'Straightener',   '2020-03-01', 399.99, FALSE),
('HP09-PUR', 'Dyson Purifier Hot+Cool',    'Air Treatment','Purifier Heater','2021-09-01', 599.99, FALSE);

-- Fix date 
UPDATE products SET launch_date = '2022-02-01' WHERE product_code = 'TP09-PUR';
