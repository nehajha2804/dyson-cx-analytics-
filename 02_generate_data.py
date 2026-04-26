import csv, random, datetime, uuid
from dataclasses import dataclass, field, asdict

random.seed(42)


MARKETS = [
    ("GBR","United Kingdom","EMEA"),("USA","United States","Americas"),
    ("DEU","Germany","EMEA"),       ("JPN","Japan","APAC"),
    ("AUS","Australia","APAC"),     ("FRA","France","EMEA"),
    ("SGP","Singapore","APAC"),     ("CAN","Canada","Americas"),
]
MARKET_WEIGHTS = [0.28, 0.25, 0.12, 0.10, 0.08, 0.07, 0.05, 0.05]

CHANNELS = ["dyson.com","Amazon","John Lewis","Currys","Harvey Norman","Best Buy"]
CHANNEL_WEIGHTS = [0.35, 0.25, 0.15, 0.10, 0.08, 0.07]

PRODUCTS = [
    ("V15-DET",  "Dyson V15 Detect",           "Vacuum",       7.8, 649),
    ("V12-SLIM", "Dyson V12 Detect Slim",      "Vacuum",       7.4, 499),
    ("V8-ORIG",  "Dyson V8 Origin",            "Vacuum",       6.9, 299),
    ("GEN5-DET", "Dyson Gen5 Detect",          "Vacuum",       8.2, 749),
    ("360-VIS",  "Dyson 360 Vis Nav",          "Vacuum",       7.0, 799),
    ("HD15-DRY", "Dyson Supersonic HD15",      "Hair Care",    8.5, 449),
    ("AH-WRAP",  "Dyson Airwrap Multi-Styler", "Hair Care",    8.6, 479),
    ("CY-CORS",  "Dyson Corrale",              "Hair Care",    7.3, 399),
    ("TP09-PUR", "Dyson Purifier Cool TP09",   "Air Treatment",7.6, 549),
    ("AM09-FH",  "Dyson Hot+Cool Fan",         "Air Treatment",7.1, 399),
    ("HP09-PUR", "Dyson Purifier Hot+Cool",    "Air Treatment",7.5, 599),
    ("ST-FLOW",  "Dyson Solarcycle Morph",     "Lighting",     7.2, 649),
]
PRODUCT_WEIGHTS = [0.18,0.12,0.10,0.08,0.05,0.14,0.13,0.06,0.06,0.04,0.02,0.02]

POSITIVE_THEMES = [
    "Absolutely love the suction power, best vacuum I've ever owned.",
    "The Airwrap has transformed my morning routine. Worth every penny.",
    "Battery life on the V15 is incredible. Cleans my whole house on one charge.",
    "Supersonic dries my hair so fast and with zero heat damage. Amazing.",
    "The laser dust detection is genuinely impressive technology.",
    "Gen5 is simply the best cordless vacuum available. No question.",
    "Customer service was brilliant when I had a query. Sorted same day.",
    "Design is stunning. Looks great in my home, not just tucked away.",
    "Far exceeded my expectations. Dyson has earned a lifelong customer.",
    "The purifier genuinely removed allergens — my asthma is much better.",
]
NEUTRAL_THEMES = [
    "Product works as advertised, though the price is quite steep.",
    "Good overall but the charging time could be improved.",
    "Satisfied with the performance. Attachments are a bit fiddly.",
    "Does the job well. App connectivity could be more intuitive.",
    "Decent product. Expected a bit more at this price point.",
    "Works fine. The noise level is higher than I anticipated.",
    "Happy with purchase but the manual is not very clear.",
]
NEGATIVE_THEMES = [
    "Stopped working after 3 months. Disappointed for the price paid.",
    "Customer service took 2 weeks to respond. Unacceptable.",
    "The battery degrades very quickly. Not what I expected from Dyson.",
    "Attachments keep falling off mid-use. Really frustrating design flaw.",
    "Warranty claim process is painfully slow. Still waiting after 6 weeks.",
    "For nearly £500 I expected much better build quality.",
    "Returned the product. Did not perform as shown in the advertising.",
    "Overheating issue that support couldn't resolve. Very disappointing.",
]

SEGMENTS = ["New","Returning","Loyal","Lapsed"]
SEG_WEIGHTS = [0.30, 0.35, 0.25, 0.10]

TICKET_CATS = ["Product Defect","Shipping Delay","Usage Query","Returns","Warranty Claim"]
RESOLUTIONS = ["Resolved","Escalated","Pending"]

def nps_to_class(score):
    if score >= 9: return "Promoter"
    if score >= 7: return "Passive"
    return "Detractor"

def generate_nps_score(base_mean, channel, market, month):
    """Simulate realistic NPS variation."""
    score = random.gauss(base_mean, 1.5)
    # DTC channel slightly higher satisfaction
    if channel == "dyson.com": score += 0.3
    # Seasonal dip in Q3 (summer)
    if month in [7, 8]: score -= 0.4
    # Japan and Germany slightly more critical
    if market in ["JPN","DEU"]: score -= 0.5
    score = max(0, min(10, round(score)))
    return int(score)

def likert(score_nps):
    """Generate correlated sub-scores."""
    base = 2.5 + (score_nps / 10) * 2.5
    return max(1, min(5, round(random.gauss(base, 0.6))))

def random_date(start, end):
    delta = end - start
    return start + datetime.timedelta(days=random.randint(0, delta.days))

START = datetime.date(2022, 1, 1)
END   = datetime.date(2024, 6, 30)

rows = []
for i in range(12000):
    market_code, market_name, region = random.choices(MARKETS, weights=MARKET_WEIGHTS)[0]
    channel = random.choices(CHANNELS, weights=CHANNEL_WEIGHTS)[0]
    prod_code, prod_name, category, base_nps, price = random.choices(PRODUCTS, weights=PRODUCT_WEIGHTS)[0]
    segment = random.choices(SEGMENTS, weights=SEG_WEIGHTS)[0]
    survey_date = random_date(START, END)
    month = survey_date.month
    nps = generate_nps_score(base_nps, channel, market_code, month)
    cls = nps_to_class(nps)
    
    if cls == "Promoter":
        verbatim = random.choice(POSITIVE_THEMES)
        sentiment = "positive"
    elif cls == "Passive":
        verbatim = random.choice(NEUTRAL_THEMES)
        sentiment = "neutral"
    else:
        verbatim = random.choice(NEGATIVE_THEMES)
        sentiment = "negative"

    follow_up = cls == "Detractor" and random.random() < 0.70
    resolved  = follow_up and random.random() < 0.68

    rows.append({
        "survey_id":          i + 1,
        "customer_uuid":      str(uuid.uuid4()),
        "survey_date":        survey_date.isoformat(),
        "market_code":        market_code,
        "market_name":        market_name,
        "region":             region,
        "channel":            channel,
        "product_code":       prod_code,
        "product_name":       prod_name,
        "category":           category,
        "price_gbp":          price,
        "customer_segment":   segment,
        "nps_score":          nps,
        "respondent_class":   cls,
        "verbatim_text":      verbatim,
        "sentiment":          sentiment,
        "rating_quality":     likert(nps),
        "rating_value":       likert(nps - 0.5),
        "rating_design":      likert(nps + 0.2),
        "rating_ease_of_use": likert(nps),
        "rating_support":     likert(nps - 1 if cls == "Detractor" else nps),
        "follow_up_required": follow_up,
        "follow_up_resolved": resolved,
    })

with open("dyson_nps_data.csv", "w", newline="", encoding="utf-8") as f:
    writer = csv.DictWriter(f, fieldnames=rows[0].keys())
    writer.writeheader()
    writer.writerows(rows)

print(f"Generated {len(rows)} records → dyson_nps_data.csv")
print(f"Promoters: {sum(1 for r in rows if r['respondent_class']=='Promoter')}")
print(f"Passives:  {sum(1 for r in rows if r['respondent_class']=='Passive')}")
print(f"Detractors:{sum(1 for r in rows if r['respondent_class']=='Detractor')}")
nps_val = (sum(1 for r in rows if r['respondent_class']=='Promoter') -
           sum(1 for r in rows if r['respondent_class']=='Detractor')) / len(rows) * 100
print(f"Overall NPS: {nps_val:.1f}")
