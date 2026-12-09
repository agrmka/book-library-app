#!/usr/bin/env python3
"""Granthalaya panchang generator.

Works out a year-by-year Hindu panchang (Drik method) for a list of cities
and writes one JSON file per city per Gregorian year, plus a festival list
whose doubtful entries are flagged for human review.

Engine: Swiss Ephemeris (pyswisseph, built-in Moshier ephemeris), Lahiri
ayanamsa, sunrise = upper limb of the sun with refraction.

This script runs on our side only (laptop or GitHub Actions). The app never
contains Swiss Ephemeris; it only reads the JSON this script writes.

Usage:
  python generate.py --from 2024 --to 2028 --cities cities.json --out out/
"""
import argparse
import json
import math
import os
from datetime import datetime, timedelta, timezone

import swisseph as swe

FLAGS = swe.FLG_MOSEPH
SID = swe.FLG_MOSEPH | swe.FLG_SIDEREAL
swe.set_sid_mode(swe.SIDM_LAHIRI)

# ---------------------------------------------------------------- names
TITHI_EN = ["Pratipada", "Dwitiya", "Tritiya", "Chaturthi", "Panchami", "Shashthi",
            "Saptami", "Ashtami", "Navami", "Dashami", "Ekadashi", "Dwadashi",
            "Trayodashi", "Chaturdashi"]
TITHI_HI = ["प्रतिपदा", "द्वितीया", "तृतीया", "चतुर्थी", "पंचमी", "षष्ठी", "सप्तमी",
            "अष्टमी", "नवमी", "दशमी", "एकादशी", "द्वादशी", "त्रयोदशी", "चतुर्दशी"]
NAK_EN = ["Ashwini", "Bharani", "Krittika", "Rohini", "Mrigashira", "Ardra", "Punarvasu",
          "Pushya", "Ashlesha", "Magha", "Purva Phalguni", "Uttara Phalguni", "Hasta",
          "Chitra", "Swati", "Vishakha", "Anuradha", "Jyeshtha", "Mula", "Purva Ashadha",
          "Uttara Ashadha", "Shravana", "Dhanishta", "Shatabhisha", "Purva Bhadrapada",
          "Uttara Bhadrapada", "Revati"]
NAK_HI = ["अश्विनी", "भरणी", "कृत्तिका", "रोहिणी", "मृगशिरा", "आर्द्रा", "पुनर्वसु", "पुष्य",
          "आश्लेषा", "मघा", "पूर्वाफाल्गुनी", "उत्तराफाल्गुनी", "हस्त", "चित्रा", "स्वाती",
          "विशाखा", "अनुराधा", "ज्येष्ठा", "मूल", "पूर्वाषाढ़ा", "उत्तराषाढ़ा", "श्रवण",
          "धनिष्ठा", "शतभिषा", "पूर्वाभाद्रपद", "उत्तराभाद्रपद", "रेवती"]
YOGA_EN = ["Vishkambha", "Priti", "Ayushman", "Saubhagya", "Shobhana", "Atiganda",
           "Sukarma", "Dhriti", "Shula", "Ganda", "Vriddhi", "Dhruva", "Vyaghata",
           "Harshana", "Vajra", "Siddhi", "Vyatipata", "Variyana", "Parigha", "Shiva",
           "Siddha", "Sadhya", "Shubha", "Shukla", "Brahma", "Indra", "Vaidhriti"]
YOGA_HI = ["विष्कुम्भ", "प्रीति", "आयुष्मान", "सौभाग्य", "शोभन", "अतिगण्ड", "सुकर्मा",
           "धृति", "शूल", "गण्ड", "वृद्धि", "ध्रुव", "व्याघात", "हर्षण", "वज्र", "सिद्धि",
           "व्यतीपात", "वरीयान", "परिघ", "शिव", "सिद्ध", "साध्य", "शुभ", "शुक्ल", "ब्रह्म",
           "इन्द्र", "वैधृति"]
KAR_MOV_EN = ["Bava", "Balava", "Kaulava", "Taitila", "Gara", "Vanija", "Vishti"]
KAR_MOV_HI = ["बव", "बालव", "कौलव", "तैतिल", "गर", "वणिज", "विष्टि (भद्रा)"]
MONTH_EN = ["Chaitra", "Vaishakha", "Jyeshtha", "Ashadha", "Shravana", "Bhadrapada",
            "Ashwin", "Kartika", "Margashirsha", "Pausha", "Magha", "Phalguna"]
MONTH_HI = ["चैत्र", "वैशाख", "ज्येष्ठ", "आषाढ़", "श्रावण", "भाद्रपद", "आश्विन", "कार्तिक",
            "मार्गशीर्ष", "पौष", "माघ", "फाल्गुन"]
VAAR_EN = ["Ravivar", "Somvar", "Mangalvar", "Budhvar", "Guruvar", "Shukravar", "Shanivar"]
VAAR_HI = ["रविवार", "सोमवार", "मंगलवार", "बुधवार", "गुरुवार", "शुक्रवार", "शनिवार"]
RASHI_EN = ["Mesha", "Vrishabha", "Mithuna", "Karka", "Simha", "Kanya", "Tula",
            "Vrishchika", "Dhanu", "Makara", "Kumbha", "Meena"]
RASHI_HI = ["मेष", "वृषभ", "मिथुन", "कर्क", "सिंह", "कन्या", "तुला", "वृश्चिक", "धनु",
            "मकर", "कुंभ", "मीन"]

# Ekadashi names by amanta month and paksha (krishna of amanta month M is
# krishna of purnimanta month M+1).
EKADASHI = {
    (0, "S"): ("Kamada", "कामदा"), (0, "K"): ("Varuthini", "वरूथिनी"),
    (1, "S"): ("Mohini", "मोहिनी"), (1, "K"): ("Apara", "अपरा"),
    (2, "S"): ("Nirjala", "निर्जला"), (2, "K"): ("Yogini", "योगिनी"),
    (3, "S"): ("Devshayani", "देवशयनी"), (3, "K"): ("Kamika", "कामिका"),
    (4, "S"): ("Shravana Putrada", "श्रावण पुत्रदा"), (4, "K"): ("Aja", "अजा"),
    (5, "S"): ("Parivartini", "परिवर्तिनी"), (5, "K"): ("Indira", "इन्दिरा"),
    (6, "S"): ("Papankusha", "पापांकुशा"), (6, "K"): ("Rama", "रमा"),
    (7, "S"): ("Devutthana", "देवउठनी"), (7, "K"): ("Utpanna", "उत्पन्ना"),
    (8, "S"): ("Mokshada", "मोक्षदा"), (8, "K"): ("Saphala", "सफला"),
    (9, "S"): ("Pausha Putrada", "पौष पुत्रदा"), (9, "K"): ("Shattila", "षटतिला"),
    (10, "S"): ("Jaya", "जया"), (10, "K"): ("Vijaya", "विजया"),
    (11, "S"): ("Amalaki", "आमलकी"), (11, "K"): ("Papamochani", "पापमोचनी"),
    ("adhik", "S"): ("Padmini", "पद्मिनी"), ("adhik", "K"): ("Parama", "परमा"),
}

# Festivals: (id, amanta month 0=Chaitra, tithi 1-30, kaal, English, Hindi)
# kaal = the part of the day the tithi must cover; the day with most overlap
# wins, and a doubtful choice is flagged for review.
FESTIVALS = [
    ("nav_varsh", 0, 1, "sunrise", "Hindu New Year (Vikram Samvat) / Chaitra Navratri begins", "हिंदू नववर्ष (विक्रम संवत) / चैत्र नवरात्रि प्रारंभ"),
    ("ram_navami", 0, 9, "madhyahna", "Ram Navami", "राम नवमी"),
    ("hanuman_jayanti", 0, 15, "sunrise", "Hanuman Jayanti", "हनुमान जयंती"),
    ("akshaya_tritiya", 1, 3, "purvahna", "Akshaya Tritiya", "अक्षय तृतीया"),
    ("buddha_purnima", 1, 15, "sunrise", "Buddha Purnima", "बुद्ध पूर्णिमा"),
    ("guru_purnima", 3, 15, "sunrise", "Guru Purnima", "गुरु पूर्णिमा"),
    ("hariyali_teej", 4, 3, "sunrise", "Hariyali Teej", "हरियाली तीज"),
    ("nag_panchami", 4, 5, "purvahna", "Nag Panchami", "नाग पंचमी"),
    ("raksha_bandhan", 4, 15, "aparahna", "Raksha Bandhan", "रक्षाबंधन"),
    ("janmashtami", 4, 23, "nishita", "Krishna Janmashtami", "श्री कृष्ण जन्माष्टमी"),
    ("hartalika_teej", 5, 3, "purvahna", "Hartalika Teej", "हरतालिका तीज"),
    ("ganesh_chaturthi", 5, 4, "madhyahna", "Ganesh Chaturthi", "गणेश चतुर्थी"),
    ("anant_chaturdashi", 5, 14, "sunrise", "Anant Chaturdashi", "अनंत चतुर्दशी"),
    ("sarva_pitru_amavasya", 5, 30, "aparahna", "Sarva Pitru Amavasya", "सर्वपितृ अमावस्या"),
    ("sharad_navratri", 6, 1, "sunrise", "Sharad Navratri begins", "शारदीय नवरात्रि प्रारंभ"),
    ("durga_ashtami", 6, 8, "sunrise", "Durga Ashtami", "दुर्गा अष्टमी"),
    ("maha_navami", 6, 9, "sunrise", "Maha Navami", "महानवमी"),
    ("dussehra", 6, 10, "aparahna", "Dussehra (Vijayadashami)", "दशहरा (विजयादशमी)"),
    ("sharad_purnima", 6, 15, "pradosh", "Sharad Purnima", "शरद पूर्णिमा"),
    ("karwa_chauth", 6, 19, "moonrise", "Karwa Chauth", "करवा चौथ"),
    ("ahoi_ashtami", 6, 23, "pradosh", "Ahoi Ashtami", "अहोई अष्टमी"),
    ("dhanteras", 6, 28, "pradosh", "Dhanteras", "धनतेरस"),
    ("narak_chaturdashi", 6, 29, "sunrise", "Narak Chaturdashi (Chhoti Diwali)", "नरक चतुर्दशी (छोटी दीवाली)"),
    ("diwali", 6, 30, "pradosh", "Diwali (Lakshmi Puja)", "दीपावली (लक्ष्मी पूजा)"),
    ("govardhan", 7, 1, "sunrise", "Govardhan Puja", "गोवर्धन पूजा"),
    ("bhai_dooj", 7, 2, "aparahna", "Bhai Dooj", "भाई दूज"),
    ("chhath", 7, 6, "sunrise", "Chhath Puja", "छठ पूजा"),
    ("kartik_purnima", 7, 15, "sunrise", "Kartik Purnima / Dev Deepawali", "कार्तिक पूर्णिमा / देव दीपावली"),
    ("gita_jayanti", 8, 11, "sunrise", "Gita Jayanti", "गीता जयंती"),
    ("vasant_panchami", 10, 5, "purvahna", "Vasant Panchami", "वसंत पंचमी"),
    ("maha_shivaratri", 10, 29, "nishita", "Maha Shivaratri", "महाशिवरात्रि"),
    ("holika_dahan", 11, 15, "pradosh", "Holika Dahan", "होलिका दहन"),
]

IST = 5.5


# ---------------------------------------------------------------- astronomy
def sun_trop(jd):
    return swe.calc_ut(jd, swe.SUN, FLAGS)[0][0]


def moon_trop(jd):
    return swe.calc_ut(jd, swe.MOON, FLAGS)[0][0]


def sun_sid(jd):
    return swe.calc_ut(jd, swe.SUN, SID)[0][0]


def moon_sid(jd):
    return swe.calc_ut(jd, swe.MOON, SID)[0][0]


def elong(jd):
    return (moon_trop(jd) - sun_trop(jd)) % 360


def tithi_at(jd):          # 1..30
    return int(elong(jd) // 12) + 1


def karana_at(jd):         # 0..59
    return int(elong(jd) // 6)


def nak_at(jd):            # 0..26
    return int(moon_sid(jd) // (360 / 27))


def yoga_at(jd):           # 0..26
    return int(((sun_sid(jd) + moon_sid(jd)) % 360) // (360 / 27))


def rashi_sun(jd):
    return int(sun_sid(jd) // 30)


def timeline(fn, jd0, jd1, step):
    """All (start, end, value) spans of a stepped function between jd0, jd1."""
    out = []
    t, v = jd0, fn(jd0)
    start = None  # unknown real start of first span
    while t < jd1:
        t2 = t + step
        v2 = fn(t2)
        if v2 != v:
            lo, hi = t, t2
            while hi - lo > 1 / 86400:     # 1-second precision
                mid = (lo + hi) / 2
                if fn(mid) == v:
                    lo = mid
                else:
                    hi = mid
            out.append((start, hi, v))
            start, v = hi, fn(hi + 1e-6)
            t = hi + 1e-6
            continue
        t = t2
    out.append((start, None, v))
    return out


def rise(jd, body, kind, geo):
    flag = swe.CALC_RISE if kind == "rise" else swe.CALC_SET
    res, tret = swe.rise_trans(jd, body, flag, geo, 1013.25, 25, FLAGS)
    return tret[0] if res == 0 else None


def jd_of(d, hour_ist=0.0):
    return swe.julday(d.year, d.month, d.day, hour_ist - IST)


def to_ist(jd):
    if jd is None:
        return None
    y, m, d, h = swe.revjul(jd)
    base = datetime(y, m, d, tzinfo=timezone.utc) + timedelta(hours=h + IST)
    return base.replace(tzinfo=None).isoformat(timespec="minutes")


def spans_in(tl, a, b):
    return [s for s in tl if (s[1] is None or s[1] > a) and (s[0] is None or s[0] < b)]


def overlap(span, a, b):
    s = span[0] if span[0] is not None else a
    e = span[1] if span[1] is not None else b
    return max(0.0, min(e, b) - max(s, a))


# ---------------------------------------------------------------- lunar months
def lunar_months(new_moons):
    """Amanta months between consecutive new moons, with adhik detection."""
    months = []
    for a, b in zip(new_moons, new_moons[1:]):
        ra, rb = rashi_sun(a + 1e-4), rashi_sun(b - 1e-4)
        idx = (ra + 1) % 12
        months.append({"start": a, "end": b, "idx": idx, "adhik": ra == rb})
    return months


def month_of(months, jd):
    for m in months:
        if m["start"] <= jd < m["end"]:
            return m
    return None


# ---------------------------------------------------------------- per city
def build_city(city, y0, y1):
    geo = (city["lon"], city["lat"], city.get("alt", 0))
    first = datetime(y0, 1, 1).date() - timedelta(days=400)   # room for VS start
    last = datetime(y1, 12, 31).date() + timedelta(days=40)
    j0, j1 = jd_of(first), jd_of(last)

    tl_tithi = timeline(tithi_at, j0, j1, 1 / 24)
    tl_nak = timeline(nak_at, j0, j1, 1 / 24)
    tl_yoga = timeline(yoga_at, j0, j1, 1 / 24)
    tl_kar = timeline(karana_at, j0, j1, 1 / 48)
    tl_rashi = timeline(rashi_sun, j0, j1, 1)

    new_moons = [s[1] for s in tl_tithi if s[2] == 30 and s[1] is not None]
    full_moons = [s[1] for s in tl_tithi if s[2] == 15 and s[1] is not None]
    months = lunar_months(new_moons)

    # quarter moons for moon-phase markers
    quarters = [(s[1], "first_quarter") for s in tl_tithi if s[2] == 7 and s[1]] + \
               [(s[1], "last_quarter") for s in tl_tithi if s[2] == 22 and s[1]]
    phases = sorted([(t, "new_moon") for t in new_moons] + [(t, "full_moon") for t in full_moons] + quarters)

    # Chaitradi and Kartikadi year starts (non-adhik month start)
    chaitra_starts = [m["start"] for m in months if m["idx"] == 0 and not m["adhik"]]
    kartik_starts = [m["start"] for m in months if m["idx"] == 7 and not m["adhik"]]

    def vs_year(jd, starts):
        prev = [s for s in starts if s <= jd]
        if not prev:
            return None
        return swe.revjul(prev[-1] + IST / 24)[0] + 57

    days = []
    d = datetime(y0, 1, 1).date() - timedelta(days=1)
    end = datetime(y1, 12, 31).date() + timedelta(days=1)
    while d <= end:
        jd_mid = jd_of(d)
        sr = rise(jd_mid, swe.SUN, "rise", geo)
        ss = rise(sr, swe.SUN, "set", geo)
        sr_next = rise(ss, swe.SUN, "rise", geo)
        mr = rise(jd_mid, swe.MOON, "rise", geo)
        ms = rise(jd_mid, swe.MOON, "set", geo)
        if mr and mr >= jd_mid + 1:
            mr = None
        if ms and ms >= jd_mid + 1:
            ms = None
        m = month_of(months, sr)
        t = tithi_at(sr)
        paksha = "S" if t <= 15 else "K"
        purn_idx = m["idx"] if paksha == "S" or m["adhik"] else (m["idx"] + 1) % 12
        day_len = ss - sr
        night = sr_next - ss

        def named(tl, names_en, names_hi, mapper=lambda v: v):
            out = []
            for s in spans_in(tl, sr, sr_next):
                i = mapper(s[2])
                out.append({"en": names_en[i], "hi": names_hi[i], "ends": to_ist(s[1])})
            return out

        tithis = []
        for s in spans_in(tl_tithi, sr, sr_next):
            v = s[2]
            if v == 15:
                en, hi = "Purnima", "पूर्णिमा"
            elif v == 30:
                en, hi = "Amavasya", "अमावस्या"
            else:
                en, hi = TITHI_EN[(v - 1) % 15], TITHI_HI[(v - 1) % 15]
            tithis.append({"n": v, "paksha": "S" if v <= 15 else "K", "en": en, "hi": hi, "ends": to_ist(s[1])})

        def kar_name(v):
            if v == 0:
                return ("Kimstughna", "किंस्तुघ्न")
            if v >= 57:
                return [("Shakuni", "शकुनि"), ("Chatushpada", "चतुष्पद"), ("Naga", "नाग")][v - 57]
            return (KAR_MOV_EN[(v - 1) % 7], KAR_MOV_HI[(v - 1) % 7])

        karanas = [{"en": kar_name(s[2])[0], "hi": kar_name(s[2])[1], "ends": to_ist(s[1])}
                   for s in spans_in(tl_kar, sr, sr_next)]

        day_phases = [{"type": p, "at": to_ist(tj)} for tj, p in phases if jd_mid <= tj < jd_mid + 1]

        days.append({
            "date": d.isoformat(),
            "vaar": {"en": VAAR_EN[(d.weekday() + 1) % 7], "hi": VAAR_HI[(d.weekday() + 1) % 7]},
            "sunrise": to_ist(sr), "sunset": to_ist(ss),
            "moonrise": to_ist(mr), "moonset": to_ist(ms),
            "tithi": tithis,
            "nakshatra": named(tl_nak, NAK_EN, NAK_HI),
            "yoga": named(tl_yoga, YOGA_EN, YOGA_HI),
            "karana": karanas,
            "paksha": paksha,
            "month_amanta": {"en": MONTH_EN[m["idx"]], "hi": MONTH_HI[m["idx"]], "adhik": m["adhik"]},
            "month_purnimanta": {"en": MONTH_EN[purn_idx], "hi": MONTH_HI[purn_idx], "adhik": m["adhik"]},
            "sun_rashi": {"en": RASHI_EN[rashi_sun(sr)], "hi": RASHI_HI[rashi_sun(sr)]},
            "moon_rashi": {"en": RASHI_EN[int(moon_sid(sr) // 30)], "hi": RASHI_HI[int(moon_sid(sr) // 30)]},
            "vikram_samvat": vs_year(sr, chaitra_starts),
            "vikram_samvat_kartikadi": vs_year(sr, kartik_starts),
            "shaka_samvat": (vs_year(sr, chaitra_starts) or 0) - 135,
            "moon_phase": day_phases,
            "_jd": {"sr": sr, "ss": ss, "srn": sr_next, "mid": jd_mid, "len": day_len, "night": night,
                    "mr_any": rise(sr, swe.MOON, "rise", geo), "month": m},
        })
        d += timedelta(days=1)

    festivals = find_festivals(days, tl_tithi, tl_rashi, months, tl_kar)
    return days, festivals


# ---------------------------------------------------------------- festivals
def windows(day):
    j = day["_jd"]
    sr, ss, L, N = j["sr"], j["ss"], j["len"], j["night"]
    return {
        "sunrise": (sr, sr + 1 / 1440),
        "purvahna": (sr, sr + L * 2 / 5),
        "madhyahna": (sr + L * 2 / 5, sr + L * 3 / 5),
        "aparahna": (sr + L * 3 / 5, sr + L * 4 / 5),
        "pradosh": (ss, ss + N / 5),
        "nishita": (ss + N / 2 - N / 30, ss + N / 2 + N / 30),
        "moonrise": (j["mr_any"], j["mr_any"] + 1 / 1440) if j["mr_any"] and j["mr_any"] < j["srn"] else None,
    }


def candidates(days, tl_tithi, tithi, kaal, month_ok):
    """Days whose kaal window overlaps the wanted tithi, with overlap size."""
    res = []
    for i, day in enumerate(days):
        w = windows(day).get(kaal)
        if not w:
            continue
        for s in spans_in(tl_tithi, *w):
            if s[2] != tithi:
                continue
            mid = (s[0] + s[1]) / 2 if s[0] and s[1] else day["_jd"]["sr"]
            if not month_ok(mid):
                continue
            res.append((i, overlap(s, *w), s))
    return res


def pick(days, tl_tithi, tithi, kaal, month_ok):
    c = candidates(days, tl_tithi, tithi, kaal, month_ok)
    groups = {}
    for i, ov, s in c:
        groups.setdefault(s[0], []).append((i, ov))
    out = []
    for key, lst in groups.items():
        lst.sort(key=lambda x: (-x[1], x[0]))
        flag = None
        if len(lst) > 1:
            flag = "Tithi covers this time on two days; check which day your calendar uses."
        out.append((lst[0][0], flag))
    # tithi that touches no window at all (kshaya) -> day it begins, flagged
    found = set(groups.keys())
    for s in tl_tithi:
        if s[2] == tithi and s[0] and s[0] not in found and s[1]:
            mid = (s[0] + s[1]) / 2
            if not month_ok(mid):
                continue
            for i, day in enumerate(days):
                if day["_jd"]["sr"] <= s[0] < day["_jd"]["srn"]:
                    out.append((i, "Tithi does not cover the usual time on any day (kshaya); check."))
                    break
    return sorted(out)


def find_festivals(days, tl_tithi, tl_rashi, months, tl_kar):
    fest = []

    def bhadra_flag(i, kaal):
        w = windows(days[i]).get(kaal)
        if w and any(((s[2] - 1) % 7 == 6 and 1 <= s[2] <= 56) for s in spans_in(tl_kar, *w)):
            return "Bhadra (Vishti karana) falls in this time; calendars often move or shorten the muhurat. Check."
        return None

    def add(i, fid, en, hi, kind, flag=None):
        fest.append({"date": days[i]["date"], "id": fid, "en": en, "hi": hi, "kind": kind,
                     "flag": flag, "reviewed": False})

    def in_month(idx):
        def ok(jd):
            m = month_of(months, jd)
            return m is not None and m["idx"] == idx and not m["adhik"]
        return ok

    for fid, mi, t, kaal, en, hi in FESTIVALS:
        for i, flag in pick(days, tl_tithi, t, kaal, in_month(mi)):
            if fid in ("holika_dahan", "raksha_bandhan"):
                flag = flag or bhadra_flag(i, kaal)
            if fid == "raksha_bandhan" and bhadra_flag(i, kaal) and i + 1 < len(days):
                # Purnima still lasts 3+ muhurtas after next sunrise -> next day
                nj = days[i + 1]["_jd"]
                for sp in spans_in(tl_tithi, nj["sr"], nj["sr"] + 1e-4):
                    if sp[2] == 15 and sp[1] and sp[1] - nj["sr"] >= nj["len"] * 3 / 15:
                        i, flag = i + 1, "Moved to next day because of Bhadra; check."
            if fid == "janmashtami" and i + 1 < len(days) and tithi_at(days[i + 1]["_jd"]["sr"]) == 23:
                flag = flag or "Ashtami also at next sunrise: Smarta and Vaishnava (ISKCON) dates may differ."
            add(i, fid, en, hi, "festival", flag)
            if fid == "holika_dahan" and i + 1 < len(days):
                add(i + 1, "holi", "Holi (Dhulandi)", "होली (धुलंडी)", "festival", flag)

    anym = lambda jd: True
    # Ekadashi (Smarta rule: day with Ekadashi at sunrise; first day if two)
    for t in (11, 26):
        for i, flag in pick(days, tl_tithi, t, "sunrise", anym):
            m = days[i]["_jd"]["month"]
            key = ("adhik" if m["adhik"] else m["idx"], "S" if t == 11 else "K")
            n_en, n_hi = EKADASHI[key]
            add(i, "ekadashi", f"{n_en} Ekadashi", f"{n_hi} एकादशी", "vrat", flag)
    for t, fid, en, hi, kaal in [
        (15, "purnima", "Purnima", "पूर्णिमा", "sunrise"),
        (30, "amavasya", "Amavasya", "अमावस्या", "sunrise"),
        (13, "pradosh", "Pradosh Vrat", "प्रदोष व्रत", "pradosh"),
        (28, "pradosh", "Pradosh Vrat", "प्रदोष व्रत", "pradosh"),
        (19, "sankashti", "Sankashti Chaturthi", "संकष्टी चतुर्थी", "moonrise"),
        (29, "masik_shivaratri", "Masik Shivaratri", "मासिक शिवरात्रि", "nishita"),
    ]:
        for i, flag in pick(days, tl_tithi, t, kaal, anym):
            add(i, fid, en, hi, "vrat", flag)

    # Sankrantis (sun enters a sidereal sign); after sunset -> next day
    for s in tl_rashi:
        if s[0] is None:
            continue
        r = s[2]
        for i, day in enumerate(days):
            j = day["_jd"]
            if j["mid"] <= s[0] < j["mid"] + 1:
                k = i if s[0] < j["ss"] else min(i + 1, len(days) - 1)
                name_en = {9: "Makar Sankranti", 0: "Mesha Sankranti (Baisakhi)"}.get(r, f"{RASHI_EN[r]} Sankranti")
                name_hi = {9: "मकर संक्रांति", 0: "मेष संक्रांति (बैसाखी)"}.get(r, f"{RASHI_HI[r]} संक्रांति")
                add(k, "sankranti", name_en, name_hi, "festival" if r in (9, 0) else "sankranti")
                break
    fest.sort(key=lambda f: f["date"])
    return fest


# ---------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--from", dest="y0", type=int, required=True)
    ap.add_argument("--to", dest="y1", type=int, required=True)
    ap.add_argument("--cities", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    cities = json.load(open(a.cities, encoding="utf-8"))
    for c in cities:
        days, fest = build_city(c, a.y0, a.y1)
        for y in range(a.y0, a.y1 + 1):
            ys = str(y)
            dd = [{k: v for k, v in d.items() if k != "_jd"} for d in days if d["date"].startswith(ys)]
            ff = [f for f in fest if f["date"].startswith(ys)]
            path = os.path.join(a.out, c["id"], f"{y}.json")
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                json.dump({"city": c, "year": y, "engine": f"Swiss Ephemeris {swe.version} (Moshier), Lahiri",
                           "days": dd, "festivals": ff}, fh, ensure_ascii=False, separators=(",", ":"))
        print(c["id"], "done")


if __name__ == "__main__":
    main()
