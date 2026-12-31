import sys
from pathlib import Path

here = Path(__file__).parent
for m in ["kit", "barn", "village", "wagon", "marquee", "goats", "art"]:
    if (here / (m + ".py")).is_file():
        exec(compile((here / (m + ".py")).read_text(encoding="utf8"), m, "exec"))
save()
