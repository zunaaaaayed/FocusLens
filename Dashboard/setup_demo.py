"""Create a sample schedule for a new checkout; never overwrite existing plans."""
from datetime import date, timedelta
import json
from pathlib import Path

root = Path(__file__).resolve().parent
paths = [root / "schedule.json", root / "schedule.js"]
if any(path.exists() for path in paths):
    raise SystemExit("A schedule already exists. Nothing changed.")
start = date.today()
days = []
for offset, subject, title, exam in [
    (0, "MI", "Review concepts", False),
    (1, "IR", "Practice exercises", False),
    (2, "XAI", "Review notes", False),
    (7, "EXAM", "Sample exam", True),
]:
    day = str(start + timedelta(days=offset))
    days.append({"date": day, "phase": "Exam" if exam else "Study", "blocks": [{
        "id": f"demo-{offset}", "subject": subject, "title": title, "start": "09:00",
        "end": "10:30", "points": ["Review key ideas", "Practice", "Reflect"], "noCheck": exam,
    }]})
data = json.dumps(days, ensure_ascii=False, indent=2)
paths[0].write_text(data + "\n")
paths[1].write_text("window.STUDY_SCHEDULE = " + data + ";\n")
print("Created a sample plan for FocusLens.")
