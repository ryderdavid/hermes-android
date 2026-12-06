/// Scripts from the approved mocks in
/// `openspec/changes/chat-review-and-compose/assets/`: the original source
/// (the mock's `#exact` block) and the formatted view it approves at 40
/// columns (the mock's `#source` block).
library;

const String pythonMockOriginal = '''import csv
from collections import Counter
from pathlib import Path

SOURCE = Path("outbox")
REPORT = Path("inventory.csv")


def count_types(folder):
    counts = Counter()
    for path in folder.iterdir():
        if path.is_symlink():
            continue
        if path.is_file():
            suffix = path.suffix.lower()
            counts[suffix or "(none)"] += 1
    return counts


def write_report(counts, target):
    # Exclusive create: never replace a report.
    with target.open(
        "x", newline="", encoding="utf-8"
    ) as stream:
        writer = csv.writer(stream)
        writer.writerow(["extension", "files"])
        for row in counts.most_common():
            writer.writerow(row)


if __name__ == "__main__":
    counts = count_types(SOURCE)
    write_report(counts, REPORT)
''';

const String pythonMockFormatted = '''import csv
from collections import Counter
from pathlib import Path

SOURCE = Path("outbox")
REPORT = Path("inventory.csv")


def count_types(folder):
    counts = Counter()
    for path in folder.iterdir():
        if path.is_symlink():
            continue
        if path.is_file():
            suffix = path.suffix.lower()
            counts[
                suffix or "(none)"
            ] += 1
    return counts


def write_report(counts, target):
    # Exclusive create:
    # never replace a report.
    with target.open(
        "x",
        newline="",
        encoding="utf-8"
    ) as stream:
        writer = csv.writer(stream)
        writer.writerow([
            "extension", "files"
        ])
        for row in counts.most_common():
            writer.writerow(row)


if __name__ == "__main__":
    counts = count_types(SOURCE)
    write_report(counts, REPORT)
''';

const String rMockOriginal = r'''# Mean mileage by cylinder count
mileage <- aggregate(mpg ~ cyl, data = mtcars, FUN = function(x) {
  round(mean(x), digits = 1)
})

mileage <- mileage[order(mileage$mpg, decreasing = TRUE), ]
print(mileage, row.names = FALSE)
''';

const String rMockFormatted = r'''# Mean mileage by cylinder count
mileage <- aggregate(
  mpg ~ cyl,
  data = mtcars,
  FUN = function(x) {
    round(mean(x), digits = 1)
  }
)

mileage <- mileage[
  order(mileage$mpg, decreasing = TRUE),
]
print(mileage, row.names = FALSE)
''';
