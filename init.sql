-- Make sure the spatial extension is installed and loaded
INSTALL spatial;
LOAD spatial;

CREATE TABLE ADDRESSES (
    id INTEGER PRIMARY KEY,
    street_name VARCHAR,
    house_number VARCHAR,
    postal_code VARCHAR,
    point_geom GEOMETRY,
    crs VARCHAR DEFAULT 'EPSG:31370'
);

CREATE TABLE ZONES (
    code VARCHAR PRIMARY KEY,
    polygon_geom GEOMETRY,
    crs VARCHAR DEFAULT 'EPSG:31370'
);

CREATE TABLE PACKAGES (
    barcode VARCHAR PRIMARY KEY,
    send_date INTEGER,
    arrival_date INTEGER,
    address_id INTEGER,
    FOREIGN KEY (address_id) REFERENCES ADDRESSES(id)
);

CREATE TABLE ROUNDS (
    code VARCHAR PRIMARY KEY,
    date INTEGER,
    line_geom GEOMETRY,
    crs VARCHAR DEFAULT 'EPSG:4326',
    zone_id VARCHAR,
    FOREIGN KEY (zone_id) REFERENCES ZONES(code)
);

CREATE TABLE PACKAGES_ROUNDS (
    package_barcode VARCHAR,
    round_code VARCHAR,
    PRIMARY KEY (package_barcode, round_code),
    FOREIGN KEY (package_barcode) REFERENCES PACKAGES(barcode),
    FOREIGN KEY (round_code) REFERENCES ROUNDS(code)
);

-- 1. ZONES (simplified rectangles in Lambert 72)
INSERT INTO ZONES (code, polygon_geom, crs) VALUES
('BRUSSEL', ST_GeomFromText('POLYGON((140000 160000, 160000 160000, 160000 180000, 140000 180000, 140000 160000))'), 'EPSG:31370'),
('GENT', ST_GeomFromText('POLYGON((94000 182000, 114000 182000, 114000 202000, 94000 202000, 94000 182000))'), 'EPSG:31370'),
('ANTWERPEN', ST_GeomFromText('POLYGON((142000 202000, 162000 202000, 162000 222000, 142000 222000, 142000 202000))'), 'EPSG:31370');

-- 2. ADDRESSES in Lambert 72
INSERT INTO ADDRESSES (id, street_name, house_number, postal_code, point_geom, crs) VALUES
(1, 'Nieuwstraat', '1', '1000', ST_GeomFromText('POINT(148000 172000)'), 'EPSG:31370'), -- Center of Brussels
(2, 'Wetstraat', '16', '1000', ST_GeomFromText('POINT(150500 170500)'), 'EPSG:31370'), -- Also in Brussels
(3, 'Veldstraat', '10', '9000', ST_GeomFromText('POINT(104000 192000)'), 'EPSG:31370'); -- In Ghent

-- 3. Add PACKAGES
INSERT INTO PACKAGES (barcode, send_date, arrival_date, address_id) VALUES
('0000000000001', 998, 1001, 1), -- Normal package, delivered on day 1001
('0000000000002', 999, 1001, 2), -- Suspicious package, delivered on day 1001 (for Question 3)
('0000000000003', 1005, 0, 1),
('0000000000004', 1005, 0, 2),
('0000000000005', 1005, 0, 1),
('0000000000006', 1005, 0, 2),
('0000000000007', 1005, 0, 1),
('0000000000008', 1005, 0, 2),
('0000000000009', 1005, 0, 1),
('0000000000010', 1005, 0, 2),
('0000000000011', 1006, 0, 1),
('0000000000012', 1006, 0, 2),
('0000000000013', 1006, 0, 1),
('0000000000014', 1006, 0, 2),
('0000000000015', 1006, 0, 1),
('0000000000016', 1006, 0, 2),
('0000000000017', 1006, 0, 1),
('0000000000018', 1006, 0, 2),
('0000000000019', 1006, 0, 1),
('0000000000020', 1006, 0, 2),
('0000000000021', 1007, 0, 1),
('0000000000022', 1007, 0, 2),
('0000000000023', 1007, 0, 1),
('0000000000024', 1007, 0, 2),
('0000000000025', 1007, 0, 1),
('0000000000026', 1007, 0, 2),
('0000000000027', 1007, 0, 1),
('0000000000028', 1007, 0, 2),
('0000000000029', 1007, 0, 1),
('0000000000030', 1007, 0, 2),
('0000000000031', 1008, 0, 1),
('0000000000032', 1008, 0, 2),
('0000000000033', 1008, 0, 1),
('0000000000034', 1008, 0, 2),
('0000000000035', 1008, 0, 1),
('0000000000036', 1008, 0, 2),
('0000000000037', 1008, 0, 1),
('0000000000038', 1008, 0, 2),
('0000000000039', 1008, 0, 1),
('0000000000040', 1008, 0, 2),
('0000000000041', 1009, 0, 1),
('0000000000042', 1009, 0, 2),
('0000000000043', 1009, 0, 1),
('0000000000044', 1009, 0, 2),
('0000000000045', 1009, 0, 1),
('0000000000046', 1009, 0, 2),
('0000000000047', 1009, 0, 1),
('0000000000048', 1009, 0, 2),
('0000000000049', 1009, 0, 1),
('0000000000050', 1009, 0, 2),
('0000000000051', 1010, 0, 1),
('0000000000052', 1010, 0, 2),
('0000000000053', 1010, 0, 1); -- 51 undelivered packages in Brussels (for Question 2)

-- 4. Add ROUNDS (GPS data in WGS84)
INSERT INTO ROUNDS (code, date, line_geom, crs, zone_id) VALUES
('RND_1001_BXL', 1001, ST_GeomFromText('LINESTRING(4.34 50.86, 4.36 50.88)'), 'EPSG:4326', 'BRUSSEL'), -- GPS track near address 1
('RND_1001_GNT', 1001, ST_GeomFromText('LINESTRING(3.72 51.05, 3.73 51.06)'), 'EPSG:4326', 'GENT');    -- GPS track in Ghent

-- 5. Fill JUNCTION TABLE
INSERT INTO PACKAGES_ROUNDS (package_barcode, round_code) VALUES
('0000000000001', 'RND_1001_BXL'), -- Correct, delivery van was in the area
('0000000000002', 'RND_1001_GNT'); -- Suspicious: Package delivered in Brussels, but linked to a round in Ghent!

-- 6. Export layers with geometry to GeoPackage
-- ADDRESSES (EPSG:31370 – Belgian Lambert 72)
COPY ADDRESSES
TO 'ADDRESSES.gpkg'
WITH (FORMAT GDAL, DRIVER 'GPKG', SRS 'EPSG:31370');

-- ZONES (EPSG:31370 – Belgian Lambert 72)
COPY ZONES
TO 'ZONES.gpkg'
WITH (FORMAT GDAL, DRIVER 'GPKG', SRS 'EPSG:31370');

-- ROUNDS (EPSG:4326 – WGS 84)
COPY ROUNDS
TO 'ROUNDS.gpkg'
WITH (FORMAT GDAL, DRIVER 'GPKG', SRS 'EPSG:4326');