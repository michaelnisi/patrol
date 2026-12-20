import json
import sys


def literal(value):
    return json.dumps(value, ensure_ascii=False)


places = json.load(sys.stdin)

print("import DomainTypes")
print()
print("extension PatrolServer {")
print("    public static let bundledPlaces: [Place] = [")

def coordinate_argument(place):
    coordinate = place.get("coordinate")

    if coordinate is None:
        return ""

    return (
        ", coordinate: Coordinate("
        f"latitude: {literal(coordinate['latitude'])}, "
        f"longitude: {literal(coordinate['longitude'])}"
        ")"
    )


for place in places:
    print(
        "        Place("
        f"pluginID: {literal(place['pluginID'])}, "
        f"key: {literal(place['key'])}, "
        f"name: {literal(place['name'])}, "
        f"icon: {literal(place['icon'])}"
        f"{coordinate_argument(place)}"
        "),"
    )

print("    ]")
print("}")
