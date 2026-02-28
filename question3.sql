SELECT p.barcode, ST_Distance(
      a.point_geom,
      ST_Transform(ST_FlipCoordinates(r.line_geom), r.crs, a.crs)
  ) as distance
FROM PACKAGES p
JOIN ADDRESSES a ON p.address_id = a.id
JOIN PACKAGES_ROUNDS pr ON p.barcode = pr.package_barcode
JOIN ROUNDS r ON pr.round_code = r.code
WHERE p.arrival_date = 1001
  AND r.date = 1001
  AND ST_Distance(
      a.point_geom,
      ST_Transform(ST_FlipCoordinates(r.line_geom), r.crs, a.crs)
  ) > 200;
  