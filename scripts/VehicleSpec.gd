extends RefCounted

const CAR_ORDER := ["HATCH", "SEDAN", "SUV", "PICKUP", "DRIFT", "POLICE", "LUXURY", "SUPER"]
const BIKE_ORDER := ["125CC", "SCOOT", "NAKED", "CAFE", "ADV", "SBK"]

const CAR_SPECS := {
    "HATCH":  {"name": "City Hatch",       "model": "hatchback", "mass": 1160.0, "torque": 1240.0, "max_rpm": 6800.0, "grip": 4.4, "susp": 46.0, "col": Color(0.76, 0.14, 0.16), "met": 0.65, "price": 0},
    "SEDAN":  {"name": "Sport Sedan",      "model": "sedan",     "mass": 1420.0, "torque": 1560.0, "max_rpm": 7200.0, "grip": 4.3, "susp": 52.0, "col": Color(0.04, 0.20, 0.50), "met": 0.88, "price": 0},
    "SUV":    {"name": "Utility SUV",      "model": "suv",       "mass": 1920.0, "torque": 1980.0, "max_rpm": 6200.0, "grip": 4.1, "susp": 64.0, "col": Color(0.16, 0.26, 0.22), "met": 0.72, "price": 600},
    "PICKUP": {"name": "Ranger 4x4",       "model": "pickup",    "mass": 2100.0, "torque": 2250.0, "max_rpm": 5800.0, "grip": 4.3, "susp": 68.0, "col": Color(0.28, 0.32, 0.36), "met": 0.55, "price": 950},
    "DRIFT":  {"name": "Apex Drift Coupe", "model": "coupe",     "mass": 1240.0, "torque": 1940.0, "max_rpm": 8000.0, "grip": 3.7, "susp": 56.0, "col": Color(0.58, 0.10, 0.68), "met": 0.85, "price": 1400},
    "POLICE": {"name": "Highway Patrol",   "model": "police",    "mass": 1540.0, "torque": 2100.0, "max_rpm": 7600.0, "grip": 4.6, "susp": 58.0, "col": Color(0.08, 0.12, 0.24), "met": 0.75, "price": 1800, "siren": true},
    "LUXURY": {"name": "Sovereign GT",     "model": "luxury",    "mass": 1680.0, "torque": 2280.0, "max_rpm": 7400.0, "grip": 4.7, "susp": 54.0, "col": Color(0.08, 0.09, 0.11), "met": 0.94, "price": 2500},
    "SUPER":  {"name": "Apex Supercar",    "model": "supercar",  "mass": 1280.0, "torque": 2480.0, "max_rpm": 8800.0, "grip": 5.0, "susp": 64.0, "col": Color(0.94, 0.42, 0.04), "met": 0.92, "price": 4000},
}

const BIKE_SPECS := {
    "125CC":  {"name": "Commuter 125",     "model": "commuter",  "mass": 145.0, "torque": 245.0, "max_rpm": 9500.0,  "grip": 4.2, "susp": 40.0, "col": Color(0.12, 0.36, 0.72), "thump": true,  "price": 0},
    "SCOOT":  {"name": "Urban EV Scoot",   "model": "commuter",  "mass": 122.0, "torque": 230.0, "max_rpm": 8800.0,  "grip": 4.3, "susp": 38.0, "col": Color(0.88, 0.88, 0.90), "thump": false, "price": 250},
    "NAKED":  {"name": "Naked 400",        "model": "naked",     "mass": 178.0, "torque": 345.0, "max_rpm": 10800.0, "grip": 4.5, "susp": 46.0, "col": Color(0.18, 0.20, 0.24), "thump": true,  "price": 650},
    "CAFE":   {"name": "Cafe Racer",       "model": "caferacer", "mass": 185.0, "torque": 375.0, "max_rpm": 10200.0, "grip": 4.6, "susp": 48.0, "col": Color(0.10, 0.38, 0.26), "thump": true,  "price": 950},
    "ADV":    {"name": "Ghats Rally 650",  "model": "naked",     "mass": 198.0, "torque": 420.0, "max_rpm": 10400.0, "grip": 4.9, "susp": 58.0, "col": Color(0.82, 0.62, 0.12), "thump": true,  "price": 1500},
    "SBK":    {"name": "Superbike 1000",   "model": "superbike", "mass": 205.0, "torque": 485.0, "max_rpm": 13500.0, "grip": 5.2, "susp": 54.0, "col": Color(0.84, 0.08, 0.12), "thump": false, "price": 2800},
}

const PAINTS := [
    {"name": "COBALT", "col": Color(0.05, 0.22, 0.58), "met": 0.88},
    {"name": "CRIMSON","col": Color(0.78, 0.08, 0.10), "met": 0.84},
    {"name": "ORANGE", "col": Color(0.95, 0.40, 0.04), "met": 0.90},
    {"name": "EMERALD","col": Color(0.08, 0.42, 0.24), "met": 0.82},
    {"name": "MATTE",  "col": Color(0.14, 0.15, 0.17), "met": 0.15},
    {"name": "PEARL",  "col": Color(0.90, 0.92, 0.95), "met": 0.72},
]

static func get_car(id: String) -> Dictionary: return CAR_SPECS.get(id, CAR_SPECS["SEDAN"])
static func get_bike(id: String) -> Dictionary: return BIKE_SPECS.get(id, BIKE_SPECS["SBK"])
