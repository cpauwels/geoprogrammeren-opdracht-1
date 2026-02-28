SELECT z.code
FROM ZONES z
JOIN ADDRESSES a ON ST_Contains(z.polygon_geom, a.point_geom)
JOIN PACKAGES p ON p.address_id = a.id
WHERE p.arrival_date = 0
GROUP BY z.code
HAVING COUNT(p.barcode) > 50;