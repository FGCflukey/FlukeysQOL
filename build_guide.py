from reportlab.lib.pagesizes import letter
from reportlab.lib.units import inch
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_LEFT
from reportlab.platypus import (BaseDocTemplate, PageTemplate, Frame, Paragraph, Spacer,
                                Table, TableStyle, Flowable, KeepTogether)
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

F = "C:/Windows/Fonts/"
pdfmetrics.registerFont(TTFont("Body", F + "segoeui.ttf"))
pdfmetrics.registerFont(TTFont("Body-Bold", F + "segoeuib.ttf"))
pdfmetrics.registerFont(TTFont("Body-Semi", F + "seguisb.ttf"))
pdfmetrics.registerFont(TTFont("Mono", F + "consola.ttf"))
pdfmetrics.registerFontFamily("Body", normal="Body", bold="Body-Bold", italic="Body", boldItalic="Body-Bold")

INK = colors.HexColor("#1f2328")
MUTED = colors.HexColor("#5a6270")
RED = colors.HexColor("#a3241c")
DARK = colors.HexColor("#1b1d1f")
PANEL = colors.HexColor("#f3f1ee")
RULE = colors.HexColor("#dedad4")
TIP_BG = colors.HexColor("#fbf3e4")
TIP_BAR = colors.HexColor("#c98a1b")
CODE_BG = colors.HexColor("#22262b")

body = ParagraphStyle("body", fontName="Body", fontSize=10.5, leading=15.5, textColor=INK)
small = ParagraphStyle("small", parent=body, fontSize=9.5, leading=13.5, textColor=MUTED)
h2 = ParagraphStyle("h2", fontName="Body-Bold", fontSize=15, leading=19, textColor=INK)
stepnum = ParagraphStyle("stepnum", fontName="Body-Bold", fontSize=9, leading=11, textColor=RED)
bullet = ParagraphStyle("bullet", parent=body, leftIndent=14, bulletIndent=2, spaceAfter=3)
code = ParagraphStyle("code", fontName="Mono", fontSize=10, leading=14, textColor=colors.HexColor("#f0e6d2"))
tiptitle = ParagraphStyle("tiptitle", fontName="Body-Bold", fontSize=9.5, leading=13, textColor=colors.HexColor("#8a5a07"))

def path(t):
    return f'<font name="Mono" size="9.5" color="#7a1b15">{t}</font>'

def P(t, s=body):
    return Paragraph(t, s)

def bullets(items):
    return [Paragraph(i, bullet, bulletText="\u2022") for i in items]

def code_block(text):
    t = Table([[Paragraph(text, code)]], colWidths=[6.5 * inch])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), CODE_BG),
        ("LEFTPADDING", (0, 0), (-1, -1), 12), ("RIGHTPADDING", (0, 0), (-1, -1), 12),
        ("TOPPADDING", (0, 0), (-1, -1), 9), ("BOTTOMPADDING", (0, 0), (-1, -1), 10),
    ]))
    return t

def tip(title, text):
    t = Table([[[P(title, tiptitle), P(text, small)]]], colWidths=[6.5 * inch])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), TIP_BG),
        ("LINEBEFORE", (0, 0), (0, -1), 3, TIP_BAR),
        ("LEFTPADDING", (0, 0), (-1, -1), 12), ("RIGHTPADDING", (0, 0), (-1, -1), 12),
        ("TOPPADDING", (0, 0), (-1, -1), 8), ("BOTTOMPADDING", (0, 0), (-1, -1), 9),
    ]))
    return t

class Box(Flowable):
    def __init__(self, size=10):
        super().__init__(); self.s = size
    def wrap(self, *a):
        return self.s, self.s
    def draw(self):
        self.canv.setStrokeColor(MUTED); self.canv.setLineWidth(1)
        self.canv.roundRect(0, -1, self.s, self.s, 2)

def checklist(items):
    rows = [[Box(), P(i)] for i in items]
    t = Table(rows, colWidths=[0.3 * inch, 6.2 * inch])
    t.setStyle(TableStyle([
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("TOPPADDING", (0, 0), (-1, -1), 4), ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
        ("LEFTPADDING", (0, 0), (0, -1), 4),
        ("TOPPADDING", (0, 0), (0, -1), 7),
        ("LINEBELOW", (0, 0), (-1, -2), 0.5, RULE),
    ]))
    return t

def step(n, title):
    return [Spacer(1, 16), P(f"STEP {n}", stepnum), Spacer(1, 2), P(title, h2), Spacer(1, 8)]

def header_footer(c, doc):
    w, h = letter
    c.saveState()
    if doc.page == 1:
        c.setFillColor(DARK); c.rect(0, h - 2.05 * inch, w, 2.05 * inch, fill=1, stroke=0)
        c.setFillColor(RED); c.rect(0, h - 2.05 * inch, w, 5, fill=1, stroke=0)
        c.setFillColor(colors.HexColor("#c9b99a")); c.setFont("Body-Semi", 10)
        c.drawString(1 * inch, h - 0.8 * inch, "PROJECT ZOMBOID  \u00b7  SERVER ONBOARDING")
        c.setFillColor(colors.white); c.setFont("Body-Bold", 28)
        c.drawString(1 * inch, h - 1.27 * inch, "New Player Setup Guide")
        c.setFillColor(colors.HexColor("#b8bcc2")); c.setFont("Body", 11)
        c.drawString(1 * inch, h - 1.6 * inch, "Complete these steps before you join the server for the first time.")
    c.setStrokeColor(RULE); c.line(1 * inch, 0.7 * inch, w - 1 * inch, 0.7 * inch)
    c.setFillColor(MUTED); c.setFont("Body", 8.5)
    c.drawString(1 * inch, 0.5 * inch, "New Player Setup Guide")
    c.drawRightString(w - 1 * inch, 0.5 * inch, f"Page {doc.page}")
    c.restoreState()

story = []

# Why
story += [P("Why is there setup?", h2), Spacer(1, 6),
          P("The Indie Stone caps how much a container can hold at <b>50 to 100</b> and doesn't let server "
            "admins change that limit. I'd rather not have my players stuck with it, so this server uses an "
            "override that removes the cap. The override has to be installed on <b>your</b> computer too, "
            "which is why there's a little prework before you can connect."),
          Spacer(1, 12)]

# Overview
ov = [[P(f'<font name="Body-Bold" color="#a3241c">{n}</font>'), P(t)] for n, t in [
    ("1", "Install the Capacity Limit Bypass files"),
    ("2", "Set your Steam launch options"),
    ("3", "Subscribe to the required mods on the Steam Workshop"),
    ("4", "Turn on the right mods in the game"),
    ("5", "Restart the game and connect"),
]]
ovt = Table([[P("<b>At a glance</b>", body), ""]] + ov, colWidths=[0.35 * inch, 6.15 * inch])
ovt.setStyle(TableStyle([
    ("SPAN", (0, 0), (1, 0)),
    ("BACKGROUND", (0, 0), (-1, -1), PANEL),
    ("LEFTPADDING", (0, 0), (-1, -1), 12), ("TOPPADDING", (0, 0), (-1, -1), 3),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
    ("TOPPADDING", (0, 0), (-1, 0), 10), ("BOTTOMPADDING", (0, -1), (-1, -1), 11),
]))
story.append(ovt)

# Step 1
story += step(1, "Install the Capacity Limit Bypass")
story += [tip("Returning player? Update your files.",
    "If you've set this up before, you already have older bypass files in your game folder. "
    "Follow every step below anyway so the new files replace the old ones. "
    "<b>Close Project Zomboid first</b>, because Windows won't let you replace the files while the game is running."),
    Spacer(1, 8)]
story += bullets([
    f"Open the folder where you extracted my modpack: {path('C:\\Users\\&lt;YourName&gt;\\Zomboid\\mods')}",
    f"Open the <b>Capacity Limit Bypass</b> folder. Inside you'll find two files: "
    f"{path('CapacityLimitBypass.bin')} and {path('CapacityLimitBypass.jar')}",
    f"Copy <b>both</b> files into your Project Zomboid installation folder, the one that contains "
    f"{path('projectzomboid.jar')} and {path('ProjectZomboid64.exe')}. For most people that's:<br/>"
    f"{path('C:\\Program Files (x86)\\Steam\\steamapps\\common\\ProjectZomboid')}<br/>"
    f"If Windows says files with these names already exist, choose <b>Replace the files in the destination</b>.",
    f"Still in the installation folder, check for an old {path('CapacityLimitBypass.dll')} from a previous setup. "
    f"If there is one, <b>delete it</b>. Windows won't let you rename the new file while the old one is in the way.",
    f"Rename {path('CapacityLimitBypass.bin')} to {path('CapacityLimitBypass.dll')}. "
    f"When you're done, the folder should have exactly one {path('CapacityLimitBypass.dll')} and one "
    f"{path('CapacityLimitBypass.jar')}, both from my modpack.",
])
story += [Spacer(1, 6), tip("Can't change the .bin ending?",
    "Windows hides file extensions by default. In File Explorer, open <b>View</b> and turn on "
    "<b>File name extensions</b>, then rename the file.")]

# Step 2
s2 = step(2, "Set your Steam launch options")
s2 += [P("This makes sure the bypass loads every time you start the game from Steam.", body), Spacer(1, 6)]
s2 += bullets([
    "In your Steam Library, right-click <b>Project Zomboid</b> and choose <b>Properties</b>.",
    "Under <b>General</b>, find the <b>Launch Options</b> box.",
    "Paste in exactly this line:",
])
s2 += [Spacer(1, 4), code_block("-agentpath:CapacityLimitBypass.dll -Xms8192m -Xmx16384m --"), Spacer(1, 10),
          tip("What do -Xms and -Xmx mean?",
              "They set how much RAM Project Zomboid can use: <b>-Xms</b> is what it starts with (8 GB here) and "
              "<b>-Xmx</b> is the most it can use (16 GB here). If your PC has less memory, lower them, "
              f"for example: {path('-agentpath:CapacityLimitBypass.dll -Xms4g -Xmx8g --')}")]

story.append(KeepTogether(s2))

# Step 3
story += step(3, "Subscribe to the required mods")
story += [P("These mods have to load when the game starts, <b>before</b> you join the server. "
            "Open each link and click <b>Subscribe</b> on the Steam Workshop page.", body), Spacer(1, 8)]
mods = [
    ("Boots Expanded 11 for B41 and B42", "https://steamcommunity.com/sharedfiles/filedetails/?id=2850935956"),
    ("Tomb's Player Body Overhaul", "https://steamcommunity.com/sharedfiles/filedetails/?id=3429790870"),
    ("Tomb's Player Body Overhaul - Compatibility", "https://steamcommunity.com/sharedfiles/filedetails/?id=3431734923"),
]
link = ParagraphStyle("link", parent=small, textColor=colors.HexColor("#1d5fa8"))
mrows = [[P("<b>Mod</b>", small), P("<b>Workshop link</b>", small)]]
for name, url in mods:
    mrows.append([P(f"<b>{name}</b>"), P(f'<link href="{url}">{url.replace("https://", "")}</link>', link)])
mt = Table(mrows, colWidths=[2.7 * inch, 3.8 * inch])
mt.setStyle(TableStyle([
    ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
    ("LINEBELOW", (0, 0), (-1, 0), 1, INK),
    ("LINEBELOW", (0, 1), (-1, -1), 0.5, RULE),
    ("TOPPADDING", (0, 0), (-1, -1), 6), ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
    ("LEFTPADDING", (0, 0), (-1, -1), 2),
]))
story.append(mt)

# Step 4
s4 = step(4, "Turn on the right mods in the game")
s4 += [P("Launch Project Zomboid and choose <b>Mods</b> from the main menu. You'll probably see a long list. "
         "Make sure each of these is checked:", body), Spacer(1, 6),
       checklist([
           "<b>Boots Expanded B42 0.5</b> <font color='#5a6270'>by SgtMarkIV</font>",
           "<b>Tomb's Player Body</b>",
           "<b>Tomb's Player Body - Textures [NUDE]</b>",
           "<b>Tomb's Player Body - [Compatibility - Boots Expanded]</b>",
           "<b>Tomb's Player Body - [Compatibility - Vanilla+]</b>",
       ]), Spacer(1, 8),
       P("Anything else that's checked should probably be unchecked, but that's your call. "
         "Click <b>Accept</b> (or <b>Save</b>) when you're done.", body)]
story.append(KeepTogether(s4))

# Step 5
s5 = step(5, "Restart the game and connect")
s5 += bullets([
    "Quit Project Zomboid completely, then launch it again from Steam. This makes sure everything loads cleanly.",
    "Connect to the server. <b>Welcome aboard!</b>",
])
story.append(KeepTogether(s5))

out = "New Player Setup Guide.pdf"
doc = BaseDocTemplate(out, pagesize=letter, title="New Player Setup Guide",
                      subject="Project Zomboid server setup", leftMargin=inch, rightMargin=inch)
w, h = letter
first = Frame(inch, 0.95 * inch, w - 2 * inch, h - 2.05 * inch - 0.35 * inch - 0.95 * inch, id="f1")
later = Frame(inch, 0.95 * inch, w - 2 * inch, h - 0.9 * inch - 0.95 * inch, id="f2")
doc.addPageTemplates([
    PageTemplate(id="First", frames=[first], onPage=header_footer, autoNextPageTemplate="Later"),
    PageTemplate(id="Later", frames=[later], onPage=header_footer),
])
doc.build(story)
print("ok")
