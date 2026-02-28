# Geoprogrammeren – Opdracht 1

Een pakjesdienst houdt de werking bij in een relationele databank met ruimtelijke extensie. Deze opdracht modelleert het systeem met een ER-diagram, een databasestructuur (DuckDB + Spatial), en SQL-queries.

## Opdrachtbeschrijving

Een pakjesdienst houdt de werking bij in een relationele databank met ruimtelijke extensie (PostGIS). De databank bevat alle pakjes die ooit verwerkt zijn. Elk pakje heeft een unieke streepjescode, een verzenddatum (geheel getal), en een aankomstdatum. Indien het pakje nog niet geleverd is, staat de aankomstdatum op 0. Elk pakje is gekoppeld aan exact één afleveradres. Een tabel met adressen bevat alle adressen van België en bevat straatnaam, huisnummer en postcode, samen met een punt.

Datums worden niet als echte kalenderdatums opgeslagen, maar als een geheel getal waarbij 1 overeenkomt met de oprichtingsdag van het bedrijf. Elke volgende dag verhoogt dit getal met 1.

België is opgedeeld in leverzones, elk met hun eigen code (bijvoorbeeld `GENT-W`). De levering gebeurt in leverrondes. Elke leverronde bedient slechts één zone, en vindt plaats op een specifieke dag. In een ronde worden verschillende pakjes geleverd. Het kan zijn dat pakjes niet direct afgeleverd kunnen worden, en dus de dag erna in een nieuwe ronde worden afgeleverd. Het kan ook zijn dat de levering van een pakje nog niet is ingepland, dus nog niet is toegekend aan een ronde.

Daarnaast wordt er per bestelwagen een GPS-log bijgehouden. Elke 10 seconden wordt de positie van het voertuig geregistreerd en op het einde van de ronde opgeslaan in de databank bij zijn ronde als een lijn-geometrie.

Alle ruimtelijke gegevens zijn opgeslagen in **Lambert 72 (EPSG:31370)**, behalve de GPS-data, die wordt opgeslagen in **WGS84 (EPSG:4326)**.

## Projectstructuur

| Bestand | Beschrijving |
|---|---|
| `erd.mermaid` | **Vraag 1** – ER-diagram (Mermaid-formaat) |
| `init.sql` | **Vraag 1** – Databasestructuur + voorbeelddata |
| `question2.sql` | **Vraag 2** – Zones met meer dan 50 niet-afgeleverde pakjes |
| `question3.sql` | **Vraag 3** – Verdachte pakjes op afleverdag 1001 |
| `pixi.toml` | Pixi-projectconfiguratie (DuckDB + spatial extensie) |

## Vereisten

- [Pixi](https://pixi.sh) – pakketbeheerder

## Installatie & uitvoering

### 1. Installeer de dependencies

```bash
pixi install
```

### 2. Start DuckDB met de databasestructuur en voorbeelddata

```bash
pixi run duckdb --init init.sql
```

Dit laadt automatisch het `init.sql`-bestand, dat:
- De spatial-extensie installeert en laadt
- Alle tabellen aanmaakt (`ADDRESSES`, `ZONES`, `PACKAGES`, `ROUNDS`, `PACKAGES_ROUNDS`)
- Voorbeelddata invoegt
- GeoPackage-bestanden exporteert (`ADDRESSES.gpkg`, `ZONES.gpkg`, `ROUNDS.gpkg`)

### 3. Voer de queries uit

Eenmaal in de DuckDB-shell kun je de queries uitvoeren.

## Vragen

### Vraag 1 – ER-diagram & databasestructuur

Het ER-diagram (`erd.mermaid`) en de databasestructuur (`init.sql`) modelleren het volledige systeem:

```mermaid
erDiagram
    ADDRESSES {
        int id PK
        string street_name
        string house_number
        string postal_code
        geometry point_geom
        string crs
    }
    ZONES {
        string code PK
        geometry polygon_geom
        string crs
    }
    PACKAGES {
        string barcode PK
        int send_date
        int arrival_date
        int address_id FK
    }
    ROUNDS {
        string code PK
        int date
        geometry line_geom
        string crs
        string zone_id FK
    }
    PACKAGES_ROUNDS {
        string package_barcode FK
        string round_code FK
    }

    ADDRESSES ||--o{ PACKAGES : "receives"
    ZONES ||--o{ ROUNDS : "has"
    PACKAGES ||--o{ PACKAGES_ROUNDS : "is scheduled in"
    ROUNDS ||--o{ PACKAGES_ROUNDS : "contains"
```

### Vraag 2 – Zones met veel niet-afgeleverde pakjes

> *Stel een SQL-query op die de zones (code) geeft waarvan het aantal niet-afgeleverde pakjes meer dan 50 bedraagt.*

```sql
SELECT z.code
FROM ZONES z
JOIN ADDRESSES a ON ST_Contains(z.polygon_geom, a.point_geom)
JOIN PACKAGES p ON p.address_id = a.id
WHERE p.arrival_date = 0
GROUP BY z.code
HAVING COUNT(p.barcode) > 50;
```

### Vraag 3 – Verdachte pakjes

> *Een pakje wordt als verdacht beschouwd wanneer het als afgeleverd geregistreerd staat, maar er volgens de GPS-gegevens geen aanwijzing is dat de bestelwagen die dag in de buurt van het afleveradres is geweest.*

```sql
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
```

De query transformeert de GPS-lijn (WGS84) naar Lambert 72 en controleert of de afstand tot het afleveradres groter is dan 200 meter.
