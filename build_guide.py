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

import os
from xml.sax.saxutils import escape

code_small = ParagraphStyle("code_small", parent=code, fontSize=7.5, leading=10.5, leftIndent=10, firstLineIndent=-10)
HL_AGENT = "#f2c14e"   # the line that loads the override
HL_RAM = "#8fd18f"     # the RAM settings

def bat_block(filename):
    # Reads the real batch file so the sample in the guide always matches what ships.
    src = os.path.join(os.path.dirname(os.path.abspath(__file__)), "CapacityLimitOverride", filename)
    with open(src, encoding="utf-8") as f:
        lines = [l.rstrip("\r\n") for l in f]
    paras = []
    for line in lines:
        t = escape(line) if line else "&nbsp;"
        if "-javaagent:" in line:
            t = f'<font color="{HL_AGENT}"><b>{t}</b></font>'
        for ram in ("-Xms8192m", "-Xmx16384m"):
            t = t.replace(ram, f'<font color="{HL_RAM}"><b>{ram}</b></font>')
        paras.append(Paragraph(t, code_small))
    t = Table([[paras]], colWidths=[6.5 * inch])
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

HEADER_H = 1.28 * inch   # dark title band on page 1

def header_footer(c, doc):
    w, h = letter
    c.saveState()
    if doc.page == 1:
        c.setFillColor(DARK); c.rect(0, h - HEADER_H, w, HEADER_H, fill=1, stroke=0)
        c.setFillColor(RED); c.rect(0, h - HEADER_H, w, 4, fill=1, stroke=0)
        c.setFillColor(colors.HexColor("#c9b99a")); c.setFont("Body-Semi", 9)
        c.drawString(1 * inch, h - 0.45 * inch, "FLUKEY'S SERVER  \u00b7  SERVER ONBOARDING")
        c.setFillColor(colors.white); c.setFont("Body-Bold", 22)
        c.drawString(1 * inch, h - 0.80 * inch, "New Player Setup Guide")
        c.setFillColor(colors.HexColor("#b8bcc2")); c.setFont("Body", 10)
        c.drawString(1 * inch, h - 1.06 * inch,
                     "Complete these steps before you join Flukey's Server for the first time.")
    c.setStrokeColor(RULE); c.line(1 * inch, 0.7 * inch, w - 1 * inch, 0.7 * inch)
    c.setFillColor(MUTED); c.setFont("Body", 8.5)
    c.drawString(1 * inch, 0.5 * inch, "New Player Setup Guide")
    c.drawRightString(w - 1 * inch, 0.5 * inch, f"Page {doc.page}")
    c.restoreState()

story = []

# Why
story += [P("Why is there setup?", h2), Spacer(1, 6),
          P("Project Zomboid caps container capacity at <b>50 to 100</b>, and server admins can't change it. "
            "This server uses an override to remove that cap, and it has to be installed on <b>your</b> computer too.<br/><br/>"
            "<b>To join my server you must start Project Zomboid with the batch file from this guide.</b> "
            "Steam's <b>Play</b> button no longer works for joining."),
          Spacer(1, 12)]

# Overview
ov = [[P(f'<font name="Body-Bold" color="#a3241c">{n}</font>'), P(t)] for n, t in [
    ("1", "Install the Capacity Limit Override"),
    ("2", "Start the game with the batch file"),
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
story += step(1, "Install the Capacity Limit Override")
story += [tip("Returning player? Read this first.",
    "<b>You will no longer launch Project Zomboid from Steam.</b> To join my server you must start the game "
    "with the batch file from Step 2, every time. Steam's <b>Play</b> button won't load the override, so the "
    "server won't work properly for you if you use it.<br/><br/>"
    "Clean up your old setup before you install anything. <b>Close Project Zomboid first</b>, because Windows "
    "won't let you change the files while the game is running.<br/>"
    f"<b>1. Delete your old modpack.</b> Open {path('C:\\Users\\&lt;YourName&gt;\\Zomboid\\mods')} and delete "
    "<b>everything</b> in it, every folder and file, not just the old capacity bypass. Don't extract the new "
    "modpack on top of the old one: old mod folders left behind will conflict with the new pack.<br/>"
    f"<b>2. Delete the old bypass from your game folder:</b> {path('CapacityLimitBypass.dll')} and "
    f"{path('CapacityLimitBypass.jar')}. The override below replaces them, and there is no DLL anymore.<br/>"
    "<b>3. Clear your Steam launch options:</b> in your Steam Library, right-click "
    "<b>Project Zomboid</b> \u2192 <b>Properties</b> \u2192 <b>General</b>, and delete everything in the "
    f"<b>Launch Options</b> box (the old {path('-agentpath:CapacityLimitBypass.dll')} line)."),
    Spacer(1, 8)]
story += bullets([
    f"Extract the new modpack into {path('C:\\Users\\&lt;YourName&gt;\\Zomboid\\mods')}. "
    "Returning players: that folder must be empty first (see the box above).",
    "<b>Close Project Zomboid</b> if it's running.",
    f"Open the <b>CapacityLimitOverride</b> folder in that mods folder and double-click "
    f"{path('Install CapacityLimitOverride.bat')}. When Windows asks for permission, choose <b>Yes</b>. "
    "It needs this because the game is usually installed under Program Files.",
    f"The installer finds your game folder and copies in {path('CapacityLimitOverride.jar')} (the override itself) "
    f"and {path('ProjectZomboid64-Override.bat')} (the batch file that starts the game with the override loaded), "
    "replacing any older copies. Wait for <b>Done!</b>, then press any key to close the window.",
    "Don't rename or move any of the files in that folder. The installer needs them together, with these exact names.",
])
story += [Spacer(1, 6), tip("Installer couldn't find your game?",
    f"Copy {path('CapacityLimitOverride.jar')} and {path('ProjectZomboid64-Override.bat')} into your installation "
    "folder yourself. To find it, in your Steam Library, right-click <b>Project Zomboid</b> and choose <b>Manage</b> \u2192 "
    "<b>Browse local files</b>. The folder that opens is the one you want, and it's also "
    "where you'll find the batch file for Step 2.")]

# Step 2
s2 = step(2, "Start the game with the batch file")
s2 += [P("<b>The batch file is required to join my server.</b> It's the only way the game loads the override, "
         "so from now on you start Project Zomboid with the batch file every time, and <b>never</b> with "
         "Steam's <b>Play</b> button. Steam's Play button starts the game without the override.", body), Spacer(1, 6)]
s2 += bullets([
    f"Make sure Steam is running, then double-click {path('ProjectZomboid64-Override.bat')} in your "
    "Project Zomboid installation folder. A black window opens first, then the game.",
    "For an easy way to start it, right-click the batch file and choose <b>Show more options</b> \u2192 "
    "<b>Send to</b> \u2192 <b>Desktop (create shortcut)</b>. Then use that desktop shortcut every time.",
    "Leave the black window open while you play. It closes by itself when you quit the game.",
    "Curious what's in it? The full contents are shown under <b>Batch file contents</b> at the end of this guide.",
])
story.append(KeepTogether(s2))

story += [Spacer(1, 8), tip("Changing how much RAM the game can use",
    "The batch file lets the game start with 8 GB (<b>-Xms8192m</b>) and use up to 16 GB (<b>-Xmx16384m</b>). "
    "If your PC has less memory, right-click the batch file, choose <b>Edit</b> (or open it in Notepad), and "
    "change both values on <b>both</b> long <b>java.exe</b> lines, for example to <b>-Xms4g -Xmx8g</b>. "
    "Save the file and start the game again. Running the installer again puts the original values back, "
    "so you'd need to redo this change.")]

story += [Spacer(1, 8), tip("Check that it worked",
    "On the main menu, near the game's version number, you should see <b>CLB Client: Loaded</b>. "
    "If it says <b>Not Loaded</b>, run the installer from Step 1 again, and make sure "
    "that you started the game with the batch file, not Steam's Play button.")]

# Step 3
s3 = step(3, "Subscribe to the required mods")
s3 += [P("These mods have to load when the game starts, <b>before</b> you join the server. "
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
s3.append(mt)
story.append(KeepTogether(s3))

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
    "Quit Project Zomboid completely, then start it again with the batch file (or its desktop shortcut) "
    "from Step 2. This makes sure everything loads cleanly.",
    "Connect to the server. <b>Welcome aboard!</b>",
])
story.append(KeepTogether(s5))

# Batch file contents (end of guide)
s2bat = [Spacer(1, 22), P("Batch file contents", h2), Spacer(1, 6),
         P(f"The batch file from Step 2. You don't need to change anything, but this is what it looks like. The "
           f'<font color="#8a5a07"><b>highlighted line</b></font> loads the override, and the '
           f'<font color="#2e7d32"><b>green values</b></font> are the RAM settings. Long lines wrap here; '
           f"in the real file each {path('java.exe')} command is a single line.", small), Spacer(1, 4),
         bat_block("ProjectZomboid64-Override.bat")]
story.append(KeepTogether(s2bat))

out = "New Player Setup Guide.pdf"
doc = BaseDocTemplate(out, pagesize=letter, title="New Player Setup Guide",
                      subject="Project Zomboid server setup", leftMargin=inch, rightMargin=inch)
w, h = letter
first = Frame(inch, 0.95 * inch, w - 2 * inch, h - HEADER_H - 0.3 * inch - 0.95 * inch, id="f1")
later = Frame(inch, 0.95 * inch, w - 2 * inch, h - 0.9 * inch - 0.95 * inch, id="f2")
doc.addPageTemplates([
    PageTemplate(id="First", frames=[first], onPage=header_footer, autoNextPageTemplate="Later"),
    PageTemplate(id="Later", frames=[later], onPage=header_footer),
])
doc.build(story)
print("ok")
