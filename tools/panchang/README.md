# Panchang generator

Works out the yearly panchang (tithi, nakshatra, yoga, karana, sunrise and
moonrise, lunar month, Vikram and Shaka samvat, moon phases) and the
festival and vrat list for each city in `cities.json`.

- Engine: Swiss Ephemeris (`pyswisseph`), Lahiri ayanamsa, Drik method.
- Runs on our side only. The app never includes Swiss Ephemeris (AGPL); it
  just reads the JSON files this script writes.
- Festivals the script is unsure about carry a `flag` and every festival
  starts with `reviewed: false`, for checking in the admin site.

```
python -m venv venv && venv/bin/pip install pyswisseph
venv/bin/python generate.py --from 2024 --to 2028 --cities cities.json --out out/
```

Output: `out/<city>/<year>.json` (about 0.5 MB each).

Known limits: festival rules are simplified (the tithi must cover a set part
of the day: sunrise, madhyahna, pradosh, nishita, moonrise...). Bhadra is only
checked for Holika Dahan and Raksha Bandhan. Ekadashi follows the Smarta rule.
