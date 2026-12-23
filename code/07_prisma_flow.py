# Figure 1: PRISMA 2020 flow diagram. The counts are read from data/prisma_flow_counts.csv.
# Needs Python 3 with matplotlib. Run it in the folder that holds run_all.R:
#   python code/07_prisma_flow.py
import csv
import re
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.font_manager import fontManager
from matplotlib.patches import FancyBboxPatch, Rectangle
from matplotlib.transforms import Bbox

root = Path(__file__).resolve().parent.parent
with open(root / "data" / "prisma_flow_counts.csv", encoding="utf-8") as file:
    n = {row["item"]: int(row["n"]) for row in csv.DictReader(file)}
number = "{:,}".format

# ---- totals, and checks that every step follows from the one before ----------------------------------------------
databases = sum(n["identified_" + s] for s in ("pubmed", "embase", "central", "scopus", "web_of_science"))
registers = n["identified_clinicaltrials_gov"] + n["identified_who_ictrp"]
duplicates = n["duplicates_databases"] + n["duplicates_registers"]
screened = databases + registers - duplicates
excluded = n["excluded_databases_title_abstract"] + n["excluded_databases_abstract"] + n["excluded_registers"]
sought = (screened - excluded - n["database_records_merged"] + n["database_records_split"]
          - n["register_duplicates_after_screening"] - n["registers_counted_through_databases"])
assessed = sought - n["not_retrieved"]
reasons = [("Not primary research", "excluded_not_primary_research"), ("Non-human or paediatric only", "excluded_non_human_or_paediatric"), ("No VT component", "excluded_no_vt"),
           ("No percutaneous epicardial route", "excluded_no_percutaneous_epicardial_route"), ("Fewer than 20 relevant participants", "excluded_fewer_than_20"),
           ("No relevant outcome", "excluded_no_relevant_outcome"), ("Eligibility could not be confirmed", "excluded_eligibility_not_confirmed"),
           ("Ongoing or without results", "excluded_ongoing_or_without_results")]
excluded_reports = sum(n[item] for _, item in reasons)
assert assessed - excluded_reports == n["included_reports"], "The counts of the flow diagram do not add up"
assert n["other_assessed"] == n["other_excluded"] + n["other_eligibility_not_confirmed"], "The counts of the other sources do not add up"

# ---- text of the boxes -------------------------------------------------------------------------------------------
IN1, IN2 = "    ", "        "
rows = [
    (f"Records identified from:\n{IN1}Databases (n = {number(databases)})\n{IN2}PubMed {number(n['identified_pubmed'])}; Embase {number(n['identified_embase'])}; "
     f"CENTRAL {n['identified_central']}; Scopus {number(n['identified_scopus'])}; Web of Science {number(n['identified_web_of_science'])}\n"
     f"{IN1}Registers (n = {number(registers)})\n{IN2}ClinicalTrials.gov {n['identified_clinicaltrials_gov']}; WHO ICTRP {n['identified_who_ictrp']}",
     f"Records removed before screening:\n{IN1}Duplicate records (n = {number(duplicates)})"),
    (f"Records screened (n = {number(screened)})", f"Records excluded (n = {number(excluded)})"),
    (f"Reports sought for retrieval (n = {number(sought)})*", f"Reports not retrieved (n = {n['not_retrieved']})"),
    (f"Reports assessed for eligibility (n = {number(assessed)})",
     f"Reports excluded (n = {number(excluded_reports)}):\n" + "\n".join(f"{IN1}{label} (n = {n[item]})" for label, item in reasons)),
]
included = (f"Studies included in review (n = {n['included_studies']})\nReports of included studies (n = {n['included_reports']})\n"
            f"{IN1}At most {n['independent_cohorts_at_most']} independent cohorts")
notes = [
    f"* Before retrieval, records that passed screening were matched to reports: {n['database_records_merged']} duplicate database records were merged and {n['database_records_split']} record was "
    f"split into two reports; of the register records, {n['register_duplicates_after_screening']} duplicated another register and {n['registers_counted_through_databases']} were counted through "
    "database records.",
    f"Other sources (conference abstracts, n = {n['other_conference_abstracts']}; citation searching, n = {n['other_citation_searching']}; other, n = {n['other_records']}) yielded "
    f"{n['other_assessed']} reports assessed for eligibility; none was included ({n['other_excluded']} excluded at full-text assessment; eligibility could not be confirmed for "
    f"{n['other_eligibility_not_confirmed']}).",
]

# ---- drawing ------------------------------------------------------------------------------------------------------
installed = {f.name for f in fontManager.ttflist}
plt.rcParams.update({"font.family": next((f for f in ("Liberation Sans", "Arial", "Helvetica") if f in installed), "DejaVu Sans"), "pdf.fonttype": 42})
X_MAX, Y_MIN, Y_MAX = 140.0, -150.0, 140.0
WIDTH = 7.2 * X_MAX / 210.0                                         # inches
fig, ax = plt.subplots(figsize=(WIDTH, WIDTH * (Y_MAX - Y_MIN) / X_MAX))
fig.subplots_adjust(0, 0, 1, 1)
ax.set_xlim(0, X_MAX)
ax.set_ylim(Y_MIN, Y_MAX)
ax.axis("off")
renderer = fig.canvas.get_renderer()
to_data = ax.transData.inverted()
PAD, GAP, LINE = 1.5, 4.5, 0.6
TEXT, NOTE, HEAD = 7.0, 6.3, 8.0                                    # font sizes, points
LEFT, RIGHT, BOX = 8.5, 73.0, 60.0                                  # left edges of the two columns and width of a box


def extent(text):
    box = text.get_window_extent(renderer=renderer)
    return (*to_data.transform((box.x0, box.y0)), *to_data.transform((box.x1, box.y1)))


def text_width(string, size):
    text = ax.text(0, 0, string, fontsize=size)
    x0, _, x1, _ = extent(text)
    text.remove()
    return x1 - x0


def wrap(line, width, size):
    lead = line[:len(line) - len(line.lstrip(" "))]
    words = line.strip(" ").split(" ")
    lines, current = [], lead + words[0]
    for word in words[1:]:
        if text_width(current + " " + word, size) <= width:
            current += " " + word
        else:
            lines.append(current)
            current = lead + ("  " if lead else "") + word
    return lines + [current]


def write(x, top, string):
    """Writes the text of a box and returns the height that the box needs."""
    fixed = [re.sub(r" (\d[\d,]*\**)$", "\u00a0\\1", line.replace("(n = ", "(n\u00a0=\u00a0")) for line in string.split("\n")]
    width = BOX - 2.2 * PAD
    first = ax.text(x + PAD, top - PAD, "\n".join(wrap(fixed[0], width, TEXT)), ha="left", va="top", fontsize=TEXT, linespacing=1.25)
    fig.canvas.draw()
    bottom = extent(first)[1]
    body = "\n".join(part for line in fixed[1:] for part in wrap(line, width, TEXT))
    if body:
        rest = ax.text(x + PAD, bottom - 0.6, body, ha="left", va="top", fontsize=TEXT, linespacing=1.25)
        fig.canvas.draw()
        bottom = extent(rest)[1]
    return top - bottom + PAD


def box(x, top, height):
    ax.add_patch(Rectangle((x, top - height), BOX, height, fc="white", ec="black", lw=LINE, zorder=0))


def arrow(x1, y1, x2, y2):
    ax.annotate("", xy=(x2, y2), xytext=(x1, y1), arrowprops=dict(arrowstyle="-|>", color="black", lw=LINE, mutation_scale=6.5, shrinkA=0, shrinkB=0))


def phase(top, bottom, label):
    ax.add_patch(FancyBboxPatch((0.7, bottom), 4.2, top - bottom, boxstyle="round,pad=0.25,rounding_size=1.2", fc="#A3C3E3", ec="black", lw=LINE))
    ax.text(2.8, (top + bottom) / 2, label, rotation=90, ha="center", va="center", fontsize=HEAD, fontweight="bold")


top = 128.0
ax.add_patch(FancyBboxPatch((LEFT, top + 1.8), RIGHT + BOX - LEFT, 5.2, boxstyle="round,pad=0.25,rounding_size=1.4", fc="#F7C143", ec="#D2A024", lw=LINE))
ax.text(LEFT + (RIGHT + BOX - LEFT) / 2, top + 4.4, "Identification of studies via databases and registers", ha="center", va="center", fontsize=HEAD, fontweight="bold")
drawn = []                                                          # top, height of the left box and of the right box
for left, right in rows:
    heights = write(LEFT, top, left), write(RIGHT, top, right)
    box(LEFT, top, heights[0])
    box(RIGHT, top, heights[1])
    arrow(LEFT + BOX, top - min(heights) / 2, RIGHT, top - min(heights) / 2)
    drawn.append((top, *heights))
    top -= max(heights) + GAP
middle = LEFT + BOX / 2
for (above, height, _), (below, _, _) in zip(drawn[:-1], drawn[1:]):
    arrow(middle, above - height, middle, below)

# the box of the included studies is high enough for the label at its side; its text is centred
before = len(ax.texts)
height = write(LEFT, top, included)
label = ax.text(0, 0, "Included", rotation=90, fontsize=HEAD, fontweight="bold")
fig.canvas.draw()
_, y0, _, y1 = extent(label)
label.remove()
box_height = max(height, y1 - y0 + 3.0)
if box_height > height:
    for text in ax.texts[before:]:
        text.remove()
    write(LEFT, top - (box_height - height) / 2, included)
box(LEFT, top, box_height)
arrow(middle, drawn[-1][0] - drawn[-1][1], middle, top)
phase(drawn[0][0], drawn[0][0] - max(drawn[0][1:]), "Identification")
phase(drawn[1][0], drawn[-1][0] - max(drawn[-1][1:]), "Screening")
phase(top, top - box_height, "Included")
ax.text(LEFT, top - box_height - 2.5, "\n".join(line for note in notes for line in wrap(note, RIGHT + BOX - LEFT - 2.0, NOTE)), ha="left", va="top", fontsize=NOTE, linespacing=1.25)

fig.canvas.draw()
used = Bbox.union([item.get_window_extent(renderer=renderer) for item in list(ax.patches) + list(ax.texts)])
crop = Bbox.from_extents(used.x0 / fig.dpi - 0.05, used.y0 / fig.dpi - 0.05, used.x1 / fig.dpi + 0.05, used.y1 / fig.dpi + 0.05)
folder = root / "output" / "figures"
folder.mkdir(parents=True, exist_ok=True)
fig.savefig(folder / "Figure_1_PRISMA_flow.png", dpi=300, bbox_inches=crop)
fig.savefig(folder / "Figure_1_PRISMA_flow.pdf", bbox_inches=crop)
print("drawn: output/figures/Figure_1_PRISMA_flow (.png, .pdf)")
