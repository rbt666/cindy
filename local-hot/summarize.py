import csv
import math
import statistics
import sys
from collections import defaultdict

rounds = defaultdict(dict)
with open(sys.argv[1], newline='') as source:
    for row in csv.DictReader(source):
        key = row['build'], int(row['block']), int(row['round_in_block'])
        direction = row['direction']
        assert direction in ('A_to_B', 'B_to_A') and direction not in rounds[key]
        rounds[key][direction] = int(row['message_ms'])
for build in ('baseline', 'optimized'):
    pairs = [pair for (version, _, _), pair in rounds.items() if version == build]
    assert len(pairs) == 10 and all(len(pair) == 2 for pair in pairs)
    values = sorted(ms for pair in pairs for ms in pair.values())
    print(build, 'single median', statistics.median(values),
          'single P95', values[math.ceil(.95 * len(values)) - 1],
          'round-trip median', statistics.median(sum(pair.values()) for pair in pairs))
