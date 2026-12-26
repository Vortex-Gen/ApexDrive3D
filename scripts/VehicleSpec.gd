extends RefCounted

const CAR_SPECS := {
    "SEDAN":  {"name": "Sport Sedan",    "model": "sedan",     "mass": 1420.0, "torque": 1540.0, "max_rpm": 7200.0,  "grip": 4.2, "susp": 52.0, "col": Color(0.04, 0.20, 0.50), "met": 0.88},
    "HATCH":  {"name": "City Hatch",     "model": "hatchback", "mass": 1160.0, "torque": 1240.0, "max_rpm": 6800.0,  "grip": 4.4, "susp": 46.0, "col": Color(0.76, 0.14, 0.16), "met": 0.65},
    "SUV":    {"name": "Utility SUV",    "model": "suv",       "mass": 1950.0, "torque": 1980.0, "max_rpm": 6200.0,  "grip": 4.0, "susp": 64.0, "col": Color(0.16, 0.26, 0.22), "met": 0.72},
    "SUPER":  {"name": "Apex Supercar",  "model": "supercar",  "mass": 1290.0, "torque": 2150.0, "max_rpm": 8600.0,  "grip": 4.9, "susp": 62.0, "col": Color(0.92, 0.44, 0.04), "met": 0.92},
}

const BIKE_SPECS := {
    "125CC":  {"name": "Commuter 125",   "model": "commuter",  "mass": 145.0,  "torque": 240.0,  "max_rpm": 9500.0,  "grip": 4.2, "susp": 40.0, "col": Color(0.12, 0.36, 0.72), "thump": true},
    "NAKED":  {"name": "Naked 400",      "model": "naked",     "mass": 178.0,  "torque": 340.0,  "max_rpm": 10800.0, "grip": 4.5, "susp": 46.0, "col": Color(0.18, 0.20, 0.24), "thump": true},
    "CAFE":   {"name": "Cafe Racer",     "model": "caferacer", "mass": 185.0,  "torque": 370.0,  "max_rpm": 10200.0, "grip": 4.6, "susp": 48.0, "col": Color(0.10, 0.38, 0.26), "thump": true},
    "SBK":    {"name": "Superbike 1000", "model": "superbike", "mass": 205.0,  "torque": 470.0,  "max_rpm": 13500.0, "grip": 5.1, "susp": 54.0, "col": Color(0.84, 0.08, 0.12), "thump": false},
}

static func get_car(id: String) -> Dictionary: return CAR_SPECS.get(id, CAR_SPECS["SEDAN"])
static func get_bike(id: String) -> Dictionary: return BIKE_SPECS.get(id, BIKE_SPECS["SBK"])
