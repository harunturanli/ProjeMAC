#!/usr/bin/env python3
# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
"""Writes Sources/ProjeMAC/Resources/Holidays.json from the open-source package "holidays" (MIT).

    python3 -m venv /tmp/h && /tmp/h/bin/pip install holidays==0.111
    /tmp/h/bin/python scripts/generate_holidays.py

Only nationwide public holidays, half days with a known hour and replacement working days go in. Dates the package
calls estimated are left out and listed under "u", so that the app can say for which years something is missing.
"""
import datetime
import json
import pathlib
import re
import sys

import holidays

YEARS = range(2025, 2036)
# Sources disagree about these, so they count as not confirmed: country, first day, last day
DISPUTED = [("TR", "2032-01-13", "2032-01-16")]
ESTIMATED = re.compile(r"\(.*(estimated|tahmini).*\)")
# (from 1pm), (saat 13.00'ten)
FROM_HOUR = re.compile(r"\s*\((?:from (\d+)(am|pm)|saat (\d+)\.00'ten)\)")
# English name: Turkish, German, French. Other names are shown in English.
COMMON = {
    "New Year's Day": ("Yılbaşı", "Neujahr", "Jour de l'an"),
    "New Year's Eve": ("Yılbaşı Gecesi", "Silvester", "Saint-Sylvestre"),
    "Day after New Year's Day": ("Yılbaşının Ertesi Günü", "Tag nach Neujahr", "Lendemain du jour de l'an"),
    "Epiphany": ("Epifani", "Heilige Drei Könige", "Épiphanie"),
    "Maundy Thursday": ("Kutsal Perşembe", "Gründonnerstag", "Jeudi saint"),
    "Good Friday": ("Kutsal Cuma", "Karfreitag", "Vendredi saint"),
    "Holy Saturday": ("Kutsal Cumartesi", "Karsamstag", "Samedi saint"),
    "Easter Sunday": ("Paskalya Pazarı", "Ostersonntag", "Dimanche de Pâques"),
    "Easter Monday": ("Paskalya Pazartesisi", "Ostermontag", "Lundi de Pâques"),
    "Ascension Day": ("İsa'nın Göğe Yükselişi", "Christi Himmelfahrt", "Ascension"),
    "Pentecost": ("Pentekost", "Pfingstsonntag", "Pentecôte"),
    "Pentecost Monday": ("Pentekost Pazartesisi", "Pfingstmontag", "Lundi de Pentecôte"),
    "Corpus Christi": ("Corpus Christi", "Fronleichnam", "Fête-Dieu"),
    "Assumption Day": ("Meryem Ana'nın Göğe Yükselişi", "Mariä Himmelfahrt", "Assomption"),
    "All Saints' Day": ("Azizler Günü", "Allerheiligen", "Toussaint"),
    "All Souls' Day": ("Ölüler Günü", "Allerseelen", "Jour des défunts"),
    "Immaculate Conception": ("Meryem'in Günahsız Gebeliği", "Mariä Empfängnis", "Immaculée Conception"),
    "Christmas Eve": ("Noel Arifesi", "Heiligabend", "Veille de Noël"),
    "Christmas Day": ("Noel", "Weihnachten", "Noël"),
    "Second Day of Christmas": ("Noel'in İkinci Günü", "Zweiter Weihnachtstag", "Lendemain de Noël"),
    "Boxing Day": ("Boxing Day (26 Aralık)", "Zweiter Weihnachtstag", "Lendemain de Noël"),
    "Orthodox Christmas Day": ("Ortodoks Noeli", "Orthodoxes Weihnachten", "Noël orthodoxe"),
    "Carnival Monday": ("Karnaval Pazartesisi", "Rosenmontag", "Lundi de carnaval"),
    "Carnival Tuesday": ("Karnaval Salısı", "Faschingsdienstag", "Mardi gras"),
    "Eid al-Fitr": ("Ramazan Bayramı", "Fest des Fastenbrechens", "Aïd el-Fitr"),
    "Eid al-Fitr Holiday": ("Ramazan Bayramı Tatili", "Fest des Fastenbrechens (Feiertag)", "Aïd el-Fitr (jour férié)"),
    "Eid al-Adha": ("Kurban Bayramı", "Opferfest", "Aïd el-Adha"),
    "Eid al-Adha Holiday": ("Kurban Bayramı Tatili", "Opferfest (Feiertag)", "Aïd el-Adha (jour férié)"),
    "Day of Arafah": ("Arefe Günü", "Tag von Arafat", "Jour d'Arafat"),
    "Islamic New Year": ("Hicri Yılbaşı", "Islamisches Neujahr", "Nouvel an musulman"),
    "Prophet's Birthday": ("Mevlit Kandili", "Geburtstag des Propheten", "Naissance du Prophète"),
    "Isra' and Mi'raj": ("Miraç Kandili", "Himmelfahrt des Propheten", "Voyage nocturne du Prophète"),
    "Ashura": ("Aşure Günü", "Aschura", "Achoura"),
    "Laylat al-Qadr": ("Kadir Gecesi", "Nacht der Bestimmung", "Nuit du Destin"),
    "First Day of Ramadan": ("Ramazan'ın İlk Günü", "Erster Tag des Ramadan", "Premier jour du Ramadan"),
    "Nowruz": ("Nevruz", "Nouruz", "Norouz"),
    "Diwali": ("Diwali", "Diwali", "Diwali"),
    "Vesak Day": ("Vesak Günü", "Vesakh", "Vesak"),
    "Chinese New Year": ("Çin Yeni Yılı", "Chinesisches Neujahr", "Nouvel an chinois"),
    "Lunar New Year": ("Ay Takvimi Yeni Yılı", "Mondneujahr", "Nouvel an lunaire"),
    "Mid-Autumn Festival": ("Güz Ortası Festivali", "Mondfest", "Fête de la mi-automne"),
    "Dragon Boat Festival": ("Ejderha Teknesi Festivali", "Drachenbootfest", "Fête des bateaux-dragons"),
    "Independence Day": ("Bağımsızlık Günü", "Unabhängigkeitstag", "Fête de l'indépendance"),
    "National Independence Day": ("Ulusal Bağımsızlık Günü", "Nationaler Unabhängigkeitstag", "Fête nationale de l'indépendance"),
    "National Day": ("Ulusal Gün", "Nationalfeiertag", "Fête nationale"),
    "Constitution Day": ("Anayasa Günü", "Verfassungstag", "Jour de la Constitution"),
    "Republic Day": ("Cumhuriyet Bayramı", "Tag der Republik", "Fête de la République"),
    "Victory Day": ("Zafer Günü", "Tag des Sieges", "Jour de la Victoire"),
    "Liberation Day": ("Kurtuluş Günü", "Tag der Befreiung", "Fête de la Libération"),
    "Revolution Day": ("Devrim Günü", "Tag der Revolution", "Fête de la Révolution"),
    "Unity Day": ("Birlik Günü", "Tag der Einheit", "Jour de l'Unité"),
    "Martyrs' Day": ("Şehitler Günü", "Tag der Märtyrer", "Jour des Martyrs"),
    "Armed Forces Day": ("Silahlı Kuvvetler Günü", "Tag der Streitkräfte", "Jour des forces armées"),
    "Armistice Day": ("Ateşkes Günü", "Tag des Waffenstillstands", "Armistice"),
    "International Women's Day": ("Dünya Kadınlar Günü", "Internationaler Frauentag", "Journée internationale des femmes"),
    "Women's Day": ("Kadınlar Günü", "Frauentag", "Journée des femmes"),
    "Children's Day": ("Çocuk Bayramı", "Kindertag", "Fête des enfants"),
    "Youth Day": ("Gençlik Günü", "Tag der Jugend", "Fête de la jeunesse"),
    "Mother's Day": ("Anneler Günü", "Muttertag", "Fête des mères"),
    "King's Birthday": ("Kralın Doğum Günü", "Geburtstag des Königs", "Anniversaire du roi"),
    "Thanksgiving Day": ("Şükran Günü", "Thanksgiving", "Action de grâce"),
    "Memorial Day": ("Anma Günü", "Gedenktag", "Jour du Souvenir"),
    "Emancipation Day": ("Özgürleşme Günü", "Tag der Sklavenbefreiung", "Jour de l'émancipation"),
    "Veterans Day": ("Gaziler Günü", "Tag der Veteranen", "Jour des anciens combattants"),
}
for name in ["Labor Day", "International Labor Day", "Workers' Day", "International Workers' Day", "May Day", "International Worker's Day", "Worker's Day"]:
    COMMON[name] = ("İşçi Bayramı", "Tag der Arbeit", "Fête du Travail")
OBSERVED = (" (yerine)", " (Ersatztag)", " (jour de remplacement)")
TURKISH_EVES = {"Republic Day": "Cumhuriyet Bayramı Arifesi", "Eid al-Fitr": "Ramazan Bayramı Arifesi", "Eid al-Adha": "Kurban Bayramı Arifesi"}
TURKISH_EVES_OTHER = {
    "Republic Day": ("Republic Day (Eve)", "Vorabend des Tags der Republik", "Veille de la fête de la République"),
    "Eid al-Fitr": ("Eid al-Fitr (Eve)", "Vorabend des Fests des Fastenbrechens", "Veille de l'Aïd el-Fitr"),
    "Eid al-Adha": ("Eid al-Adha (Eve)", "Vorabend des Opferfests", "Veille de l'Aïd el-Adha"),
}


def days(country, language=None, category="public"):
    return holidays.country_holidays(country, years=YEARS, categories=category, language=language)


def translations(english, own):
    """English, Turkish, German, French and the country's own name; empty when it is the English one."""
    plain = english.removesuffix(" (observed)")
    common = COMMON.get(plain, ("", "", ""))
    if plain != english:
        common = tuple(text + OBSERVED[i] if text else "" for i, text in enumerate(common))
    return [english, *(own.get(l) or common[i] for i, l in enumerate(("tr", "de", "fr"))), ""]


names, countries = {}, {}
for code in sorted(holidays.list_supported_countries(include_aliases=False)):
    base = holidays.country_holidays(code)
    languages = base.supported_languages
    english = next((l for l in ("en_US", "en_GB") if l in languages), None)
    entries, unconfirmed = [], set()
    for category in ("public", "half_day"):
        if category not in base.supported_categories:
            continue
        main = days(code, english, category)
        others = {l: days(code, l, category) for l in ("tr", "de", "fr") if l in languages}
        native = days(code, base.default_language, category)
        for day in sorted(main):
            listed = main.get_list(day)
            for i, name in enumerate(listed):
                disputed = any(c == code and a <= str(day) <= b for c, a, b in DISPUTED)
                if ESTIMATED.search(name) or disputed:
                    unconfirmed.add(day.year)
                    continue
                own = {}
                for l, table in [*others.items(), ("native", native)]:
                    same = table.get_list(day)
                    if len(same) == len(listed):
                        own[l] = same[i]
                until = 0
                if category == "half_day":
                    hour = FROM_HOUR.search(name)
                    if not hour:
                        continue  # the hour is not known
                    until = (int(hour[1]) % 12 + (12 if hour[2] == "pm" else 0)) * 60
                    name = FROM_HOUR.sub("", name)
                    own = {l: FROM_HOUR.sub("", text) for l, text in own.items()}
                row = translations(name, own)
                if code == "TR" and until:
                    row = [TURKISH_EVES_OTHER[name][0], TURKISH_EVES[name], *TURKISH_EVES_OTHER[name][1:], ""]
                elif code != "TR" and own.get("native", name) != name:
                    row[4] = own["native"]
                index = names.setdefault(tuple(row), len(names))
                entries.append([day, index, until])
    merged = []
    for day, index, until in sorted(entries, key=lambda e: (e[1], e[2], e[0])):
        last = merged[-1] if merged else None
        if last and last[1] == index and last[3] == until and last[0] + datetime.timedelta(days=last[2]) == day:
            last[2] += 1
        elif not (last and last[1] == index and last[0] + datetime.timedelta(days=last[2] - 1) == day):
            merged.append([day, index, 1, until])
    packed = [[int(d.strftime("%Y%m%d")), i, n] + ([u] if u else []) for d, i, n, u in sorted(merged)]
    # Ukraine has no days off under martial law (since 2022). It stays in the file, so that the app can say so.
    if not packed and code != "UA":
        continue
    country = {"h": packed}
    if unconfirmed:
        country["u"] = sorted(unconfirmed)
    workdays = sorted(int(d.strftime("%Y%m%d")) for d in getattr(days(code), "weekend_workdays", ()) if d.year in YEARS)
    if workdays:
        country["w"] = workdays
    countries[code] = country

target = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "Sources/ProjeMAC/Resources/Holidays.json")
result = {
    "version": 1, "source": f"holidays {holidays.__version__} (MIT), https://github.com/vacanza/holidays",
    "generated": datetime.date.today().isoformat(), "firstYear": YEARS[0], "lastYear": YEARS[-1],
    "names": [list(n) for n in names], "countries": countries,
}
target.write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":"), sort_keys=True) + "\n")
print(len(countries), "countries,", sum(len(c["h"]) for c in countries.values()), "entries,", len(names), "names,", target.stat().st_size, "bytes")
