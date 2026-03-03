"""
Build demo-presentation.pptx  –  CP Zone View Test Automation
Run: python docs/build_pptx.py
Output: docs/demo-presentation.pptx
"""

from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.util import Inches, Pt
from pptx.enum.dml import MSO_THEME_COLOR
import copy, os

OUT = os.path.join(os.path.dirname(__file__), "demo-presentation.pptx")

# ── colour constants ──────────────────────────────────────────────────────────
INTEL_DARK   = RGBColor(0x00, 0x28, 0x5A)
INTEL_BLUE   = RGBColor(0x00, 0x71, 0xC5)
INTEL_ACCENT = RGBColor(0x00, 0xC7, 0xFD)
INTEL_LIGHT  = RGBColor(0xE8, 0xF4, 0xFD)
WHITE        = RGBColor(0xFF, 0xFF, 0xFF)
LIGHT_GREY   = RGBColor(0xF4, 0xF7, 0xFC)
MID_GREY     = RGBColor(0x44, 0x44, 0x44)
RED          = RGBColor(0xDC, 0x35, 0x45)
AMBER        = RGBColor(0xFF, 0xC1, 0x07)
AMBER_DARK   = RGBColor(0x85, 0x64, 0x04)
GREEN        = RGBColor(0x27, 0x67, 0x49)
GREEN_LIGHT  = RGBColor(0xC6, 0xF6, 0xD5)
PASS_DARK    = RGBColor(0x22, 0x54, 0x3D)
PURPLE       = RGBColor(0x7C, 0x3A, 0xED)
TEAL         = RGBColor(0x31, 0x97, 0x95)

SLIDE_W = Inches(13.33)
SLIDE_H = Inches(7.5)

prs = Presentation()
prs.slide_width  = SLIDE_W
prs.slide_height = SLIDE_H

BLANK = prs.slide_layouts[6]   # completely blank


# ── helpers ───────────────────────────────────────────────────────────────────

def add_rect(slide, l, t, w, h, fill=None, line_color=None, line_w=Pt(0)):
    shape = slide.shapes.add_shape(1, l, t, w, h)   # MSO_SHAPE_TYPE.RECTANGLE=1
    shape.line.width = int(line_w)
    if fill:
        shape.fill.solid()
        shape.fill.fore_color.rgb = fill
    else:
        shape.fill.background()
    if line_color:
        shape.line.color.rgb = line_color
    else:
        shape.line.fill.background()
    return shape


def txb(slide, text, l, t, w, h,
        font_size=Pt(12), bold=False, color=MID_GREY,
        align=PP_ALIGN.LEFT, wrap=True, italic=False, font_name="Segoe UI"):
    tb = slide.shapes.add_textbox(l, t, w, h)
    tf = tb.text_frame
    tf.word_wrap = wrap
    p  = tf.paragraphs[0]
    p.alignment = align
    run = p.add_run()
    run.text = text
    run.font.size      = font_size
    run.font.bold      = bold
    run.font.italic    = italic
    run.font.color.rgb = color
    run.font.name      = font_name
    return tb


def header_bar(slide, tag, title, tag_color=INTEL_ACCENT, tag_text_color=INTEL_DARK):
    """Intel-style dark header bar across the top."""
    add_rect(slide, 0, 0, SLIDE_W, Inches(0.85), fill=INTEL_DARK)
    add_rect(slide, 0, Inches(0.85), SLIDE_W, Inches(0.04), fill=INTEL_ACCENT)
    # tag pill
    add_rect(slide, Inches(0.35), Inches(0.18), Inches(1.3), Inches(0.32), fill=tag_color)
    txb(slide, tag, Inches(0.35), Inches(0.17), Inches(1.3), Inches(0.35),
        font_size=Pt(9), bold=True, color=tag_text_color, align=PP_ALIGN.CENTER)
    txb(slide, title, Inches(1.85), Inches(0.13), Inches(11.0), Inches(0.6),
        font_size=Pt(20), bold=True, color=WHITE)


def bullet_block(slide, items, l, t, w, h, title=None,
                 bullet_color=INTEL_BLUE, text_color=MID_GREY, font_size=Pt(11),
                 bg=WHITE, border=None, title_color=INTEL_DARK):
    """Rounded card with optional title and bullet list."""
    add_rect(slide, l, t, w, h, fill=bg, line_color=border or RGBColor(0xDD,0xDD,0xDD))
    cy = t + Inches(0.18)
    if title:
        txb(slide, title, l + Inches(0.18), cy, w - Inches(0.36), Inches(0.35),
            font_size=Pt(13), bold=True, color=title_color)
        cy += Inches(0.38)
    for item in items:
        # bullet char
        txb(slide, "▸", l + Inches(0.15), cy, Inches(0.22), Inches(0.28),
            font_size=font_size, bold=True, color=bullet_color)
        txb(slide, item, l + Inches(0.38), cy, w - Inches(0.55), Inches(0.28),
            font_size=font_size, color=text_color, wrap=True)
        cy += Inches(0.30)


def code_box(slide, code_lines, l, t, w, h, font_size=Pt(9)):
    add_rect(slide, l, t, w, h, fill=RGBColor(0x1E,0x1E,0x1E))
    tb = slide.shapes.add_textbox(l + Inches(0.15), t + Inches(0.12),
                                  w - Inches(0.3), h - Inches(0.24))
    tf = tb.text_frame
    tf.word_wrap = False
    first = True
    for line in code_lines:
        p = tf.paragraphs[0] if first else tf.add_paragraph()
        first = False
        run = p.add_run()
        run.text = line
        run.font.size  = font_size
        run.font.name  = "Consolas"
        run.font.color.rgb = RGBColor(0xD4, 0xD4, 0xD4)


def stat_box(slide, number, label, l, t, w=Inches(2.8), h=Inches(1.2)):
    add_rect(slide, l, t, w, h, fill=WHITE, line_color=RGBColor(0xDD,0xDD,0xDD))
    txb(slide, number, l, t + Inches(0.12), w, Inches(0.55),
        font_size=Pt(36), bold=True, color=INTEL_BLUE, align=PP_ALIGN.CENTER)
    txb(slide, label,  l, t + Inches(0.65), w, Inches(0.3),
        font_size=Pt(10), color=MID_GREY, align=PP_ALIGN.CENTER)


def two_col_cards(slide, left_items, right_items,
                  left_title, right_title,
                  top=Inches(1.0), height=Inches(5.8)):
    """Two side-by-side bullet cards."""
    W = Inches(6.2)
    bullet_block(slide, left_items,  Inches(0.3),  top, W, height, title=left_title)
    bullet_block(slide, right_items, Inches(6.85), top, W, height, title=right_title)


def table_shape(slide, headers, rows, l, t, w, h,
                hdr_fill=INTEL_DARK, row_fill=WHITE, alt_fill=LIGHT_GREY,
                font_size=Pt(10)):
    cols = len(headers)
    nrows = len(rows) + 1
    tbl = slide.shapes.add_table(nrows, cols, l, t, w, h).table
    col_w = w // cols
    for i in range(cols):
        tbl.columns[i].width = col_w

    # header row
    for j, hdr in enumerate(headers):
        cell = tbl.cell(0, j)
        cell.fill.solid(); cell.fill.fore_color.rgb = hdr_fill
        p = cell.text_frame.paragraphs[0]
        p.alignment = PP_ALIGN.LEFT
        run = p.add_run(); run.text = hdr
        run.font.bold = True; run.font.size = font_size
        run.font.color.rgb = WHITE; run.font.name = "Segoe UI"
        cell.margin_left = cell.margin_right = Inches(0.06)
        cell.margin_top  = cell.margin_bottom = Inches(0.04)

    for i, row in enumerate(rows):
        fill = alt_fill if i % 2 else row_fill
        for j, val in enumerate(row):
            cell = tbl.cell(i+1, j)
            cell.fill.solid(); cell.fill.fore_color.rgb = fill
            p = cell.text_frame.paragraphs[0]
            p.alignment = PP_ALIGN.LEFT
            run = p.add_run(); run.text = val
            run.font.size = font_size; run.font.name = "Segoe UI"
            run.font.color.rgb = MID_GREY
            cell.margin_left = cell.margin_right = Inches(0.06)
            cell.margin_top  = cell.margin_bottom = Inches(0.04)
    return tbl


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 1 — Title
# ══════════════════════════════════════════════════════════════════════════════
s1 = prs.slides.add_slide(BLANK)

# Full background gradient-like fill (two rects)
add_rect(s1, 0, 0, SLIDE_W, SLIDE_H, fill=INTEL_DARK)
add_rect(s1, 0, Inches(5.5), SLIDE_W, Inches(2.0), fill=RGBColor(0x00,0x3D,0x8F))

# Accent bottom strip
add_rect(s1, 0, Inches(7.3), SLIDE_W, Inches(0.2), fill=INTEL_ACCENT)

# "intel" brand top-left
txb(s1, "intel", Inches(0.4), Inches(0.25), Inches(1.5), Inches(0.5),
    font_size=Pt(24), bold=True, color=INTEL_ACCENT, font_name="Segoe UI")

# Eyebrow
txb(s1, "R3 RELEASE  ·  CP ZONE  ·  ITC1  ·  AZURE DATABRICKS",
    Inches(1.0), Inches(1.6), Inches(11.3), Inches(0.4),
    font_size=Pt(11), bold=True, color=INTEL_ACCENT, align=PP_ALIGN.CENTER,
    font_name="Segoe UI")

# Main title — two-tone: main text + accent word
txb(s1, "DBT Test Engine",
    Inches(0.8), Inches(2.1), Inches(11.7), Inches(0.7),
    font_size=Pt(40), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
txb(s1, "powered by AI",
    Inches(0.8), Inches(2.8), Inches(11.7), Inches(0.6),
    font_size=Pt(34), bold=True, color=INTEL_ACCENT, align=PP_ALIGN.CENTER)

# Subtitle
txb(s1, "Intelligent, self-diagnosing data quality validation for CP zone Databricks views\n"
        "— schema compliance · null checks · uniqueness · source-to-target count verification",
    Inches(1.2), Inches(3.5), Inches(11.0), Inches(0.9),
    font_size=Pt(14), color=RGBColor(0xCC,0xDD,0xFF), align=PP_ALIGN.CENTER)

# Meta pill row
meta = ["🗄  Azure Databricks (Unity Catalog)",
        "⚙  dbt Core 1.10 + Databricks Adapter 1.11",
        "📦  6 Views · 3 Domains",
        "📧  Auto-email via Outlook"]
x = Inches(0.5)
for m in meta:
    w = Inches(2.9)
    add_rect(s1, x, Inches(4.55), w, Inches(0.42),
             fill=RGBColor(0x00,0x50,0x90),
             line_color=RGBColor(0x00,0x90,0xC0))
    txb(s1, m, x + Inches(0.08), Inches(4.56), w - Inches(0.1), Inches(0.4),
        font_size=Pt(10), color=RGBColor(0xCC,0xEE,0xFF), align=PP_ALIGN.CENTER)
    x += Inches(3.1)

txb(s1, "Prepared by: Brindha Gopu   |   February 2026",
    Inches(0), Inches(7.1), SLIDE_W, Inches(0.3),
    font_size=Pt(10), color=RGBColor(0x88,0xAA,0xCC), align=PP_ALIGN.CENTER)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 2 — The Challenge
# ══════════════════════════════════════════════════════════════════════════════
s2 = prs.slides.add_slide(BLANK)
add_rect(s2, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s2, "CONTEXT", "The Challenge — What We Were Doing Before")

bullet_block(s2,
    ["Manually writing and running spot-check SQL queries against Databricks after each deployment",
     "No systematic validation of every column across all 6 views",
     "Count comparisons done by hand — querying source and CP view separately",
     "No consistent record of what was tested, when, or what the result was",
     "Issues discovered late — often by downstream consumers, not the data team"],
    Inches(0.3), Inches(1.05), Inches(6.2), Inches(2.85),
    title="❌  Manual / Ad-hoc Testing",
    bg=RGBColor(0xFF,0xF5,0xF5), border=RED,
    title_color=RED)

bullet_block(s2,
    ["No automated notification when a view had a data quality issue",
     "No structured report to share with the team or stakeholders",
     "Teams manually sent messages with test results — inconsistent and error-prone"],
    Inches(0.3), Inches(4.05), Inches(6.2), Inches(2.3),
    title="❌  Communication Gaps",
    bg=RGBColor(0xFF,0xF5,0xF5), border=RED,
    title_color=RED)

bullet_block(s2,
    ["Repeatable — same tests, same standards, every run",
     "Comprehensive — schema, nulls, uniqueness, counts — all in one pass",
     "Self-diagnosing — report says what failed, why, and what to do next",
     "Source-aware — count checks wired to actual upstream lineage per view",
     "Zero friction — one command, no manual steps, auto-delivered to inbox"],
    Inches(6.85), Inches(1.05), Inches(6.15), Inches(2.85),
    title="✅  What We Needed",
    bg=INTEL_LIGHT, border=INTEL_BLUE,
    title_color=INTEL_DARK)

bullet_block(s2,
    ["6 CP zone views across 3 business domains: Supplier, Customer, Location",
     "Served via Databricks SQL, consumed by downstream analytics and BI tools",
     "Each view has a distinct upstream lineage — some single-source, others UNION ALL"],
    Inches(6.85), Inches(4.05), Inches(6.15), Inches(2.3),
    title="📋  Views to Validate",
    bg=WHITE, border=RGBColor(0xDD,0xDD,0xDD),
    title_color=INTEL_DARK)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 3 — One Command / Solution Overview
# ══════════════════════════════════════════════════════════════════════════════
s3 = prs.slides.add_slide(BLANK)
add_rect(s3, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s3, "SOLUTION", "One Command — Full Coverage")

# Command box
add_rect(s3, Inches(0.3), Inches(1.0), Inches(8.5), Inches(1.5),
         fill=RGBColor(0x0D,0x11,0x17),
         line_color=RGBColor(0x30,0x36,0x3D))
txb(s3, "$  ./run-tests.sh adb_cp_dev1",
    Inches(0.6), Inches(1.1), Inches(8.0), Inches(0.5),
    font_size=Pt(18), bold=True, color=RGBColor(0x58,0xA6,0xFF),
    font_name="Consolas")
txb(s3, "Running dbt tests...   Parsing results...   Fetching count details...   Building report...   ✓ Email sent",
    Inches(0.6), Inches(1.65), Inches(8.0), Inches(0.7),
    font_size=Pt(9.5), color=RGBColor(0x58,0xFF,0x80),
    font_name="Consolas")

# Stat boxes
stat_box(s3, "1", "command to run everything",    Inches(9.1), Inches(1.0))
stat_box(s3, "5", "test types per view",           Inches(9.1), Inches(2.35))
stat_box(s3, "6", "CP views validated end-to-end", Inches(9.1), Inches(3.7))

# Two-col detail
bullet_block(s3,
    ["Runs dbt test --target adb_cp_dev1 on all 6 views",
     "Captures PASS / FAIL / ERROR / WARN from dbt log",
     "Classifies every failure: error type + fix suggestion",
     "For count failures → live Databricks query for Expected / Got figures",
     "Renders styled HTML report from report-template.html",
     "Emails report via Microsoft Outlook COM",
     "Retains last 7 log files; older ones auto-deleted"],
    Inches(0.3), Inches(2.65), Inches(6.2), Inches(4.2),
    title="What the command triggers", bg=WHITE)

table_shape(s3,
    ["Layer", "Technology"],
    [["Orchestration",    "bash  (345 lines)"],
     ["Testing engine",   "dbt Core 1.10  /  databricks-adapter 1.11"],
     ["DB target",        "Azure Databricks (Unity Catalog)"],
     ["Count enrichment", "python3 + Databricks SQL connector"],
     ["Report assembly",  "python3 + HTML/CSS template"],
     ["Email delivery",   "PowerShell + Outlook COM"],
     ["dbt packages",     "dbt_expectations · dbt_utils · dbt_date"]],
    Inches(6.85), Inches(2.65), Inches(6.15), Inches(4.2))


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 4 — Architecture / Pipeline
# ══════════════════════════════════════════════════════════════════════════════
s4 = prs.slides.add_slide(BLANK)
add_rect(s4, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s4, "ARCHITECTURE", "Pipeline — From Command to Inbox")

# Pipeline flow boxes
boxes = [
    ("./run-tests.sh", INTEL_DARK, WHITE),
    ("dbt test\n(Databricks)", INTEL_LIGHT, INTEL_DARK),
    ("Log parser\n(bash)", INTEL_LIGHT, INTEL_DARK),
    ("Count enricher\n(python3)", RGBColor(0xFF,0xF3,0xCD), AMBER_DARK),
    ("Sort + Re-number\n(sort | awk)", INTEL_LIGHT, INTEL_DARK),
    ("Report builder\n(python3)", INTEL_LIGHT, INTEL_DARK),
    ("Outlook email\n(PowerShell)", RGBColor(0xE6,0xFF,0xFA), GREEN),
]
bw = Inches(1.6)
gap = Inches(0.2)
total_w = len(boxes) * bw + (len(boxes)-1) * gap
start_x = (SLIDE_W - total_w) / 2
y = Inches(1.1)
bh = Inches(0.85)
for i, (label, bg, fg) in enumerate(boxes):
    x = start_x + i * (bw + gap)
    add_rect(s4, x, y, bw, bh, fill=bg, line_color=INTEL_BLUE)
    txb(s4, label, x + Inches(0.05), y + Inches(0.08), bw - Inches(0.1), bh - Inches(0.1),
        font_size=Pt(9), bold=True, color=fg, align=PP_ALIGN.CENTER, font_name="Segoe UI")
    if i < len(boxes)-1:
        txb(s4, "→", x + bw, y + Inches(0.22), gap, Inches(0.4),
            font_size=Pt(16), bold=True, color=INTEL_BLUE, align=PP_ALIGN.CENTER)

# Two-col detail
bullet_block(s4,
    ["CLI arg selects dbt target from profiles.yml",
     "Test definitions in models/*/schema.yml",
     "Custom macro: macros/test_source_count_matches.sql",
     "HTML template with {{PLACEHOLDER}} tokens",
     "Rows written to TMP_UNSORTED with VIEW_NAME\\x01<tr> prefix",
     "__BGCOLOR__ and __ROWNUM__ replaced post-sort by awk",
     "Python3 heredoc avoids shell-escaping issues with HTML"],
    Inches(0.3), Inches(2.15), Inches(6.2), Inches(4.9),
    title="Design decisions & inputs", bg=WHITE)

bullet_block(s4,
    ["report.html — full HTML report (also email body)",
     "logs/dbt-test-results-adb_cp_dev1-YYYYMMDD-HHMMSS.txt",
     "Email to brindha.gopu@intel.com with HTML body",
     "Only last 7 logs retained automatically",
     "─────────────────────────────",
     "run-tests.sh  (345 lines — orchestration)",
     "models/*/schema.yml  (3 files — test declarations)",
     "macros/test_source_count_matches.sql  (custom test)",
     "report-template.html  (HTML email template)",
     "dbt_project.yml  (project + schema routing)",
     "profiles.yml  (Databricks connection config)"],
    Inches(6.85), Inches(2.15), Inches(6.15), Inches(4.9),
    title="Outputs & file inventory", bg=WHITE)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 5 — Views Under Test
# ══════════════════════════════════════════════════════════════════════════════
s5 = prs.slides.add_slide(BLANK)
add_rect(s5, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s5, "SCOPE", "6 CP Zone Views — 3 Business Domains")

# Domain pills
pills = [("🟣 Supplier", RGBColor(0xE9,0xD8,0xFD), RGBColor(0x44,0x33,0x7A)),
         ("🔵 Customer", INTEL_LIGHT, INTEL_DARK),
         ("🟢 Location", GREEN_LIGHT, PASS_DARK)]
px = Inches(0.3)
for label, bg, fg in pills:
    add_rect(s5, px, Inches(0.98), Inches(1.55), Inches(0.32), fill=bg)
    txb(s5, label, px + Inches(0.08), Inches(0.99), Inches(1.4), Inches(0.3),
        font_size=Pt(10), bold=True, color=fg)
    px += Inches(1.7)
txb(s5, "Unity Catalog database: cp_master_data",
    Inches(5.5), Inches(1.0), Inches(5.0), Inches(0.3),
    font_size=Pt(10), color=MID_GREY, font_name="Consolas")

views = [
    ("1", "intelcorporate_supplier_business_organization_name",
     "cp_master_data.supplier_cp",
     "source: supplier_stage.supplier_name  (RANK dedup of Reltio + ESD ingest UNION)",
     PURPLE, RGBColor(0xE9,0xD8,0xFD)),
    ("2", "intelcorporate_supplier_certification_detail",
     "cp_master_data.supplier_cp",
     "source: reltio_ingest.SupplierCertificationProgramAssociation",
     PURPLE, RGBColor(0xE9,0xD8,0xFD)),
    ("3", "intelcorporate_direct_customer_profile",
     "cp_master_data.customer_cp",
     "source: customer_stage.direct_customer_profile",
     INTEL_BLUE, INTEL_LIGHT),
    ("4", "intelcorporate_direct_customer_detail",
     "cp_master_data.customer_cp",
     "source: customer_stage.direct_customer_detail",
     INTEL_BLUE, INTEL_LIGHT),
    ("5", "intelcorporate_shipping_point_detail",
     "cp_master_data.location_cp",
     "source: ZDS_ZXI1_SHPT_ATTR_TEXT (S4 MDG, excl. D-records)  ⊕  yds_mdg_yshippnt_attr_text (MDG legacy, excl. plant_code_mapping)",
     GREEN, GREEN_LIGHT),
    ("6", "intelcorporate_storage_location",
     "cp_master_data.location_cp",
     "source: location_stage.storage_location  (aggregates ZDS_LGORT_ATTR_TEXT + YDS_MDG_0STOR_LOC_ATTR_TEXT)",
     GREEN, GREEN_LIGHT),
]
y = Inches(1.42)
for num, name, path, src, acc, bg in views:
    add_rect(s5, Inches(0.2), y, Inches(12.93), Inches(0.79),
             fill=WHITE, line_color=RGBColor(0xEE,0xEE,0xEE))
    add_rect(s5, Inches(0.2), y, Inches(0.06), Inches(0.79), fill=acc)
    txb(s5, num, Inches(0.35), y + Inches(0.06), Inches(0.3), Inches(0.55),
        font_size=Pt(18), bold=True, color=acc)
    txb(s5, name, Inches(0.75), y + Inches(0.06), Inches(9.0), Inches(0.35),
        font_size=Pt(11), bold=True, color=INTEL_DARK, font_name="Consolas")
    txb(s5, path + "   |   " + src,
        Inches(0.75), y + Inches(0.42), Inches(11.2), Inches(0.28),
        font_size=Pt(8.5), color=RGBColor(0x66,0x66,0x66), font_name="Consolas")
    y += Inches(0.85)

add_rect(s5, Inches(0.2), y + Inches(0.05), Inches(12.93), Inches(0.46),
         fill=RGBColor(0xE6,0xFF,0xFA), line_color=TEAL)
txb(s5, "✅  Source lineage verified against actual ADO repo SQL — including UNION ALL multi-source views and filter predicates (e.g. ODQ_CHANGEMODE != 'D')",
    Inches(0.38), y + Inches(0.06), Inches(12.6), Inches(0.36),
    font_size=Pt(10), color=RGBColor(0x23,0x4E,0x52))


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 6 — Test Coverage
# ══════════════════════════════════════════════════════════════════════════════
s6 = prs.slides.add_slide(BLANK)
add_rect(s6, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s6, "TEST COVERAGE", "5 Test Types Applied Across All Views")

test_cards = [
    ("📋", "Column\nCompleteness", "dbt_expectations",
     "All columns in mapping spec must exist in the live view. Catches deployment omissions.",
     PURPLE),
    ("🚫", "NOT NULL /\nMandatory Fields", "dbt built-in",
     "PKs, effective dates, audit fields must never be null. 5-8 critical columns per view.",
     RED),
    ("🔑", "Uniqueness", "dbt built-in",
     "Columns declared as unique keys must have no duplicate values.",
     RGBColor(0xDD,0x6B,0x20)),
    ("🔗", "Referential\nIntegrity", "dbt built-in",
     "FK-style checks — values must exist in a reference dataset.",
     INTEL_BLUE),
    ("🔢", "Source-to-Target\nRow Count", "Custom macro",
     "CP view count must equal upstream source. Detects truncation, duplication, filter drift.",
     GREEN),
]
cw = Inches(2.45)
cx = Inches(0.3)
for icon, name, pkg, desc, col in test_cards:
    add_rect(s6, cx, Inches(1.02), cw, Inches(2.28),
             fill=WHITE, line_color=RGBColor(0xDD,0xDD,0xDD))
    add_rect(s6, cx, Inches(1.02), cw, Inches(0.06), fill=col)
    txb(s6, icon, cx + Inches(0.1), Inches(1.12), cw - Inches(0.2), Inches(0.35),
        font_size=Pt(18), align=PP_ALIGN.CENTER)
    txb(s6, name, cx + Inches(0.1), Inches(1.5), cw - Inches(0.2), Inches(0.5),
        font_size=Pt(11), bold=True, color=INTEL_DARK, align=PP_ALIGN.CENTER)
    txb(s6, pkg, cx + Inches(0.1), Inches(1.98), cw - Inches(0.2), Inches(0.2),
        font_size=Pt(8.5), color=RGBColor(0x88,0x88,0x88), align=PP_ALIGN.CENTER)
    txb(s6, desc, cx + Inches(0.1), Inches(2.2), cw - Inches(0.2), Inches(0.9),
        font_size=Pt(9), color=MID_GREY, wrap=True)
    cx += cw + Inches(0.17)

# Coverage matrix
table_shape(s6,
    ["View (short name)", "Column Check", "NOT NULL", "Unique", "Relationships", "Count Check"],
    [["supplier_business_organization_name", "✅", "✅", "✅", "—", "✅"],
     ["supplier_certification_detail",       "✅", "✅", "—", "—", "✅"],
     ["direct_customer_profile",             "✅", "✅", "✅", "—", "✅"],
     ["direct_customer_detail",              "✅", "✅", "—", "—", "✅"],
     ["shipping_point_detail",               "✅", "✅", "—", "—", "✅ multi-source"],
     ["storage_location",                    "✅", "✅", "—", "—", "✅"]],
    Inches(0.3), Inches(3.42), Inches(12.73), Inches(3.0),
    font_size=Pt(9.5))


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 7 — Custom Macro Deep Dive
# ══════════════════════════════════════════════════════════════════════════════
s7 = prs.slides.add_slide(BLANK)
add_rect(s7, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s7, "DEEP DIVE", "Custom Macro — source_count_matches")

# Left column — description cards
bullet_block(s7,
    ["Counts rows in the CP view (model_row_count)",
     "Counts rows in the upstream source (source_row_count)",
     "CROSS JOINs and computes difference",
     "Test fails (returns rows) if row_difference != 0",
     "Error message embedded: 'Expected: ' || source_row_count || ', Got: ' || model_row_count"],
    Inches(0.3), Inches(1.02), Inches(5.8), Inches(2.1),
    title="What it does", bg=WHITE)

# Mode 1
add_rect(s7, Inches(0.3), Inches(3.25), Inches(5.8), Inches(1.05),
         fill=RGBColor(0xE6,0xFF,0xFA), line_color=TEAL)
txb(s7, "Mode 1 — Single source",
    Inches(0.5), Inches(3.3), Inches(5.4), Inches(0.3),
    font_size=Pt(11), bold=True, color=RGBColor(0x23,0x4E,0x52))
txb(s7, "Pass source_schema + source_table (+ optional where_clause)\n"
        "Used for: customer_profile, customer_detail, supplier_name, storage_location",
    Inches(0.5), Inches(3.62), Inches(5.4), Inches(0.6),
    font_size=Pt(9.5), color=RGBColor(0x37,0x64,0x70))

# Mode 2
add_rect(s7, Inches(0.3), Inches(4.42), Inches(5.8), Inches(1.05),
         fill=RGBColor(0xFF,0xF3,0xCD), line_color=AMBER)
txb(s7, "Mode 2 — Multi-source UNION ALL",
    Inches(0.5), Inches(4.47), Inches(5.4), Inches(0.3),
    font_size=Pt(11), bold=True, color=AMBER_DARK)
txb(s7, "Pass raw source_count_sql — any SQL returning source_row_count\n"
        "Used for: shipping_point_detail (S4 MDG + MDG legacy, different filter predicates)",
    Inches(0.5), Inches(4.79), Inches(5.4), Inches(0.6),
    font_size=Pt(9.5), color=AMBER_DARK)

# schema.yml example
add_rect(s7, Inches(0.3), Inches(5.6), Inches(5.8), Inches(1.7),
         fill=WHITE, line_color=RGBColor(0xDD,0xDD,0xDD))
txb(s7, "schema.yml declaration", Inches(0.48), Inches(5.65), Inches(5.4), Inches(0.28),
    font_size=Pt(10), bold=True, color=INTEL_DARK)
code_box(s7,
    ["- source_count_matches:",
     "    name: count_check_intelcorporate_supplier_...",
     "    meta:",
     "      description: 'Count check between source and target'",
     "      test_category: count_check",
     "    arguments:",
     "      source_schema: 'cp_master_data.supplier_stage'",
     "      source_table: 'supplier_name'"],
    Inches(0.3), Inches(5.95), Inches(5.8), Inches(1.3), font_size=Pt(8.5))

# Right column — SQL code
code_box(s7,
    ["{% test source_count_matches(model,",
     "   source_schema='', source_table='',",
     "   where_clause='', source_count_sql='') %}",
     "",
     "WITH model_count AS (",
     "    SELECT COUNT(*) as model_row_count",
     "    FROM {{ model }}",
     "),",
     "source_count AS (",
     "    {% if source_count_sql %}",
     "    {{ source_count_sql }}",
     "    {% else %}",
     "    SELECT COUNT(*) as source_row_count",
     "    FROM {{ source_schema }}.{{ source_table }}",
     "    {% if where_clause %} WHERE {{ where_clause }} {% endif %}",
     "    {% endif %}",
     "),",
     "comparison AS (",
     "    SELECT m.model_row_count, s.source_row_count,",
     "           m.model_row_count - s.source_row_count",
     "               as row_difference",
     "    FROM model_count m CROSS JOIN source_count s",
     ")",
     "SELECT *, 'Expected: ' || source_row_count",
     "          || ', Got: ' || model_row_count as error_message",
     "FROM comparison",
     "WHERE row_difference != 0   -- fails if counts differ",
     "{% endtest %}"],
    Inches(6.4), Inches(1.02), Inches(6.6), Inches(6.25), font_size=Pt(8.5))


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 8 — Email Report Output
# ══════════════════════════════════════════════════════════════════════════════
s8 = prs.slides.add_slide(BLANK)
add_rect(s8, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s8, "OUTPUT", "HTML Email Report — What the Team Receives")

# Simulated email mock-up — left 60%
add_rect(s8, Inches(0.3), Inches(1.02), Inches(7.8), Inches(6.35),
         fill=WHITE, line_color=RGBColor(0xDD,0xDD,0xDD))
# Email header band
add_rect(s8, Inches(0.3), Inches(1.02), Inches(7.8), Inches(1.1),
         fill=RGBColor(0xFD,0xF6,0xEC), line_color=RGBColor(0xE2,0xC9,0x7E))
txb(s8, "R3 ITC1 Testing — dbt Test Results",
    Inches(0.5), Inches(1.07), Inches(7.4), Inches(0.35),
    font_size=Pt(13), bold=True, color=RGBColor(0x33,0x33,0x33))
txb(s8, "Test Environment: Dev1  |  Target: adb_cp_dev1  |  2026-02-24 10:15:34",
    Inches(0.5), Inches(1.42), Inches(7.4), Inches(0.25),
    font_size=Pt(8.5), color=RGBColor(0x66,0x66,0x66))

badges_data = [("TESTS FAILED", RGBColor(0xFE,0xD7,0xD7), RGBColor(0x74,0x2A,0x2A)),
               ("Total: 48",   RGBColor(0xBE,0xE3,0xF8), INTEL_DARK),
               ("Pass: 44",    GREEN_LIGHT, PASS_DARK),
               ("Errors: 4",   RGBColor(0xFE,0xD7,0xD7), RGBColor(0x74,0x2A,0x2A))]
bx = Inches(0.5)
for btxt, bbg, bfg in badges_data:
    bw2 = Inches(0.85) if len(btxt) < 8 else Inches(1.15)
    add_rect(s8, bx, Inches(1.67), bw2, Inches(0.25), fill=bbg)
    txb(s8, btxt, bx, Inches(1.68), bw2, Inches(0.24),
        font_size=Pt(8), bold=True, color=bfg, align=PP_ALIGN.CENTER)
    bx += bw2 + Inches(0.1)

# Results table inside email mock
table_shape(s8,
    ["#", "View", "Test", "Type", "Description & counts"],
    [["1", "direct_customer_detail",                  "Count check between\nsource and target",    "DATA QUALITY", "1 record failed — Expected: 84210, Got: 84188"],
     ["2", "direct_customer_profile",                 "Confirm the Column list\nas per mapping",  "DATA QUALITY", "2 records failed column existence check"],
     ["3", "supplier_business_organization_name",     "NULL value check",                          "DATA QUALITY", "3 records failed — column: supplier_nm"],
     ["4", "supplier_certification_detail",           "Count check between\nsource and target",    "DATA QUALITY", "1 record failed — Expected: 161, Got: 500"]],
    Inches(0.32), Inches(2.1), Inches(7.77), Inches(3.3), font_size=Pt(8))

txb(s8, "◉ Test Failures (4 issues) — rows sorted alphabetically by view name",
    Inches(0.45), Inches(2.02), Inches(7.5), Inches(0.22),
    font_size=Pt(9), bold=True, color=INTEL_DARK)

# Fix SQL section hint
add_rect(s8, Inches(0.32), Inches(5.47), Inches(7.77), Inches(0.62),
         fill=RGBColor(0xF8,0xF9,0xFA), line_color=RGBColor(0xDE,0xE2,0xE6))
txb(s8, "▶  Each row also includes the compiled dbt SQL inline — shows the exact query that failed",
    Inches(0.5), Inches(5.55), Inches(7.4), Inches(0.25),
    font_size=Pt(9), color=MID_GREY)
txb(s8, "▶  Raw dbt execution log (first 500 lines) appended below the issue table",
    Inches(0.5), Inches(5.78), Inches(7.4), Inches(0.25),
    font_size=Pt(9), color=MID_GREY)

# Right column — callouts
bullet_block(s8,
    ["Header: target, timestamp, PASS/FAIL status badge",
     "Metrics bar: total · passed · errors · warnings · duration",
     "Domain-badged view list (Supplier / Customer / Location)",
     "Issue table: sorted by view name, numbered, striped",
     "Fix SQL shown inline per failure row",
     "Raw log: first 500 lines of dbt output"],
    Inches(8.35), Inches(1.02), Inches(4.65), Inches(2.45),
    title="Report sections", bg=WHITE)

bullet_block(s8,
    ["Rows written to temp file with VIEW_NAME\\x01<tr> prefix",
     "sort -k1,1 groups all issues for same view together",
     "awk re-applies row numbers and stripe colours after sort",
     "ERROR-type rows sort last (prefixed with ~)"],
    Inches(8.35), Inches(3.6), Inches(4.65), Inches(1.85),
    title="Sort design", bg=WHITE)

bullet_block(s8,
    ["For count failures: python3 reads compiled SQL",
     "Connects to Databricks via HTTP SQL API",
     "Fetches source_row_count and model_row_count",
     "Displays as  Expected: X, Got: Y  amber badge"],
    Inches(8.35), Inches(5.55), Inches(4.65), Inches(1.7),
    title="Count detail enrichment", bg=RGBColor(0xFF,0xF3,0xCD))


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 9 — Error Classification
# ══════════════════════════════════════════════════════════════════════════════
s9 = prs.slides.add_slide(BLANK)
add_rect(s9, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s9, "INTELLIGENCE", "Self-Diagnosing Error Classification")

txb(s9, "The parser inspects the dbt log and classifies each issue with an actionable description and a concrete fix command.",
    Inches(0.3), Inches(0.96), Inches(12.7), Inches(0.3),
    font_size=Pt(11), color=MID_GREY)

table_shape(s9,
    ["Badge", "Error type", "Log pattern detected", "Description shown", "Fix shown"],
    [["DATA QUALITY",     "Count mismatch",      "TEST_NAME == count_check_*",       "N records failed source-to-target count. Expected: X, Got: Y",         "Compiled SQL inline"],
     ["DATA QUALITY",     "Column missing",      "TEST_NAME == *expect_columns*",    "N records failed column existence check",                               "Compiled SQL inline"],
     ["DATA QUALITY",     "NULL value",          "TEST_NAME == *not_null*",          "Column name extracted + highlighted in red code tag",                   "Compiled SQL inline"],
     ["VIEW NOT FOUND",   "View not deployed",   "TABLE_OR_VIEW_NOT_FOUND in log",   "View name extracted and shown in code tag",                             "dbt run --target adb_cp_dev1"],
     ["COLUMN NOT FOUND", "Schema drift",        "UNRESOLVED_COLUMN in log",         "Wrong column + Databricks suggestions both shown",                      "Update schema.yml"],
     ["MISSING PACKAGE",  "dbt deps not run",    "dbt_expectations.*is undefined",   "dbt package not installed",                                             "dbt deps"],
     ["COMPILATION ERR",  "YAML/Jinja syntax",   "Compilation Error in log",         "Test syntax or configuration error",                                    "Check schema.yml syntax"],
     ["DATABASE ERROR",   "Connection/SQL err",  "(fallback)",                       "Connection or query error — check execution log",                       "dbt debug --target adb_cp_dev1"]],
    Inches(0.3), Inches(1.35), Inches(12.73), Inches(5.9),
    hdr_fill=INTEL_DARK, font_size=Pt(9.5))


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 10 — Advantages
# ══════════════════════════════════════════════════════════════════════════════
s10 = prs.slides.add_slide(BLANK)
add_rect(s10, 0, 0, SLIDE_W, SLIDE_H, fill=LIGHT_GREY)
header_bar(s10, "ADVANTAGES", "Why This Approach Works")

adv = [
    ("⚡", "Zero Friction",
     ["One command — test, parse, enrich, report, email",
      "No SQL clients to open, no spreadsheets to update",
      "Works from WSL bash inside VS Code on Windows"]),
    ("🔍", "Self-Diagnosing",
     ["Not just 'test X failed' — gives error type, column name, row counts",
      "Every row has an exact fix command or SQL",
      "Expected / Got counts without any manual Databricks querying"]),
    ("📐", "Lineage-Accurate",
     ["Count tests wired to actual upstream stage/ingest tables",
      "Multi-source UNION ALL views handled via custom SQL expression",
      "Source mapping cross-validated against ADO repo SQL"]),
    ("📈", "Extensible",
     ["Add new view: one .sql model + schema.yml entry",
      "Add new domain: new subfolder under models/",
      "Custom count logic: use source_count_sql parameter"]),
    ("🏛", "Governance",
     ["Every test has name, meta.description, test_category in schema.yml",
      "Schema drift caught immediately vs. mapping spec",
      "Last 7 test runs kept as timestamped log files (audit trail)"]),
    ("🗂", "Report Readability",
     ["Rows sorted by view name — all issues for a view grouped",
      "Sequential numbering and stripe colours applied post-sort",
      "Yellow badge = data quality   |   Red badge = infrastructure"]),
]
positions = [
    (Inches(0.3),  Inches(1.02)),
    (Inches(4.55), Inches(1.02)),
    (Inches(8.8),  Inches(1.02)),
    (Inches(0.3),  Inches(4.05)),
    (Inches(4.55), Inches(4.05)),
    (Inches(8.8),  Inches(4.05)),
]
cw2 = Inches(4.0)
ch2 = Inches(2.78)

for (icon, title, items), (x, y) in zip(adv, positions):
    add_rect(s10, x, y, cw2, ch2, fill=WHITE, line_color=RGBColor(0xDD,0xDD,0xDD))
    txb(s10, icon + "  " + title,
        x + Inches(0.18), y + Inches(0.12), cw2 - Inches(0.3), Inches(0.32),
        font_size=Pt(13), bold=True, color=INTEL_DARK)
    iy = y + Inches(0.5)
    for item in items:
        txb(s10, "▸", x + Inches(0.15), iy, Inches(0.22), Inches(0.28),
            font_size=Pt(10), bold=True, color=INTEL_BLUE)
        txb(s10, item, x + Inches(0.38), iy, cw2 - Inches(0.55), Inches(0.32),
            font_size=Pt(10), color=MID_GREY, wrap=True)
        iy += Inches(0.7)


# ══════════════════════════════════════════════════════════════════════════════
# SLIDE 11 — Live Demo
# ══════════════════════════════════════════════════════════════════════════════
s11 = prs.slides.add_slide(BLANK)
add_rect(s11, 0, 0, SLIDE_W, SLIDE_H, fill=INTEL_DARK)
add_rect(s11, 0, Inches(5.5), SLIDE_W, Inches(2.0), fill=RGBColor(0x00,0x3D,0x8F))
add_rect(s11, 0, Inches(7.3), SLIDE_W, Inches(0.2), fill=INTEL_ACCENT)

txb(s11, "🚀  Let's Run It Live",
    Inches(0), Inches(0.8), SLIDE_W, Inches(0.7),
    font_size=Pt(32), bold=True, color=INTEL_ACCENT, align=PP_ALIGN.CENTER)

txb(s11, "From the view_tests/ project directory in a bash terminal:",
    Inches(1.5), Inches(1.6), Inches(10.3), Inches(0.35),
    font_size=Pt(13), color=RGBColor(0xCC,0xDD,0xFF), align=PP_ALIGN.CENTER)

# Command box
add_rect(s11, Inches(3.0), Inches(2.05), Inches(7.33), Inches(0.65),
         fill=RGBColor(0x0D,0x11,0x17),
         line_color=RGBColor(0x30,0x36,0x3D))
txb(s11, "$  ./run-tests.sh adb_cp_dev1",
    Inches(3.2), Inches(2.12), Inches(7.0), Inches(0.5),
    font_size=Pt(18), bold=True, color=RGBColor(0x58,0xA6,0xFF),
    font_name="Consolas")

steps = [
    "dbt runs all tests against Databricks — results stream to terminal",
    "Bash parses the log → classifies every FAIL and ERROR line",
    "Python connects to Databricks and fetches Expected / Got counts for count failures",
    "Rows sorted by view name; row numbers and stripe colours applied",
    "report.html is generated from the HTML template",
    "Outlook sends the report email automatically",
]
sy = Inches(2.9)
for i, step in enumerate(steps):
    add_rect(s11, Inches(3.8), sy + Inches(0.04), Inches(0.32), Inches(0.32),
             fill=INTEL_BLUE)
    txb(s11, str(i+1), Inches(3.8), sy + Inches(0.04), Inches(0.32), Inches(0.32),
        font_size=Pt(11), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
    txb(s11, step,
        Inches(4.25), sy, Inches(5.5), Inches(0.38),
        font_size=Pt(12), color=RGBColor(0xCC,0xDD,0xFF))
    sy += Inches(0.68)

txb(s11, "After the run → open report.html in a browser to review the full report",
    Inches(1.5), Inches(7.0), Inches(10.3), Inches(0.3),
    font_size=Pt(10), color=RGBColor(0x88,0xAA,0xCC), align=PP_ALIGN.CENTER)


# ── save ──────────────────────────────────────────────────────────────────────
prs.save(OUT)
print(f"Saved: {OUT}")
