import json
import sys


def literal(value):
    return json.dumps(value, ensure_ascii=False)


places = json.load(sys.stdin)

print("import DomainTypes")
print()
print("extension PatrolServer {")
print("    public static let bundledPlaces: [Place] = [")

for place in places:
    print(
        "        Place("
        f"pluginID: {literal(place['pluginID'])}, "
        f"key: {literal(place['key'])}, "
        f"name: {literal(place['name'])}, "
        f"icon: {literal(place['icon'])}"
        "),"
    )

print("    ]")
print("}")
