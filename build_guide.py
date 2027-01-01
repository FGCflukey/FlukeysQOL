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

indented = ParagraphStyle("indented", parent=body, leftIndent=20)

def numbered(items, start=1):
    st = ParagraphStyle("numbered", parent=bullet, leftIndent=20)
    return [Paragraph(t, st, bulletText=f"{n}.") for n, t in enumerate(items, start)]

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

# The game's own ProjectZomboid64.bat after the two edits from Step 2.
# If a game update changes the default file, copy the new one here and make the same edits.
JAVA_LINE = (r'".\jre64\bin\java.exe" -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED '
             r'--add-exports=java.base/jdk.internal.misc=ALL-UNNAMED -Dzomboid.steam=1 -Dzomboid.znetlog=1 '
             r'-XX:-CreateCoredumpOnCrash -XX:-OmitStackTraceInFastThrow{gc} -Xms4g -Xmx8g '
             r'-Djava.library.path=./win64/;./ -cp %PZ_CLASSPATH% zombie.gameStates.MainScreenState %1 %2')
EDITED_BAT = [
    '@setlocal enableextensions',
    '@cd /d "%~dp0"',
    'SET _JAVA_OPTIONS=-javaagent:CapacityLimitOverride.jar',
    '',
    'SET PZ_CLASSPATH=./;projectzomboid.jar',
    JAVA_LINE.replace("{gc}", " -XX:+UseZGC"),
    '',
    'IF %ERRORLEVEL% NEQ 0 (',
    JAVA_LINE.replace("{gc}", ""),
    '',
    ')',
    '',
    'PAUSE',
]

def bat_block(lines):
    paras = []
    for line in lines:
        t = escape(line) if line else "&nbsp;"
        if "-javaagent:" in line:
            t = f'<font color="{HL_AGENT}"><b>{t}</b></font>'
        for ram in ("-Xms4g", "-Xmx8g"):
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
            "<b>To play on my server, start Project Zomboid with the batch file you make in Step 2</b>, "
            "not with Steam's <b>Play</b> button."),
          Spacer(1, 12)]

# Overview
ov = [[P(f'<font name="Body-Bold" color="#a3241c">{n}</font>'), P(t)] for n, t in [
    ("1", "Install the Capacity Limit Override"),
    ("2", "Make your own batch file and start the game with it"),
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
    "<b>Close Project Zomboid</b>, then clean up your old setup before you install anything.<br/>"
    f"<b>1. Delete your old modpack.</b> Open {path('C:\\Users\\&lt;YourName&gt;\\Zomboid\\mods')} and delete "
    "<b>everything</b> in it. Don't extract the new modpack on top of the old one: old mod folders left "
    "behind will conflict with the new pack.<br/>"
    f"<b>2. Delete the old bypass from your game folder</b>, if it's there: {path('CapacityLimitBypass.dll')} and "
    f"{path('CapacityLimitBypass.jar')}. There is no DLL anymore.<br/>"
    "<b>3. Clear your Steam launch options:</b> in your Steam Library, right-click "
    "<b>Project Zomboid</b> \u2192 <b>Properties</b> \u2192 <b>General</b>, and delete the old "
    f"{path('-agentpath:CapacityLimitBypass.dll')} line from <b>Launch Options</b>.<br/><br/>"
    f"Already have a working {path('ProjectZomboid64-Override.bat')} from the old installer? You can keep using it. "
    "Do Step 1 to get the latest jar, then skip to Step 3."),
    Spacer(1, 8)]
story += [P("The override is one file, and you copy it into your game folder by hand.", body), Spacer(1, 6)]
story += numbered([
    f"Extract the new modpack into {path('C:\\Users\\&lt;YourName&gt;\\Zomboid\\mods')}.",
    "<b>Close Project Zomboid</b> if it's running.",
    f"Open the <b>CapacityLimitOverride</b> folder in that mods folder and copy {path('CapacityLimitOverride.jar')}.",
    "Open your game folder: in your Steam Library, right-click <b>Project Zomboid</b> and choose <b>Manage</b> \u2192 "
    "<b>Browse local files</b>.",
    f"Paste the jar there, next to {path('ProjectZomboid64.exe')}. If Windows asks, replace the old one. "
    "Don't rename it, unzip it or double-click it.",
])

# Step 2
s2 = step(2, "Make your own batch file and start the game with it")
s2 += [P("The game comes with a batch file that starts it. You'll make a copy of that file and add the line that loads "
         "the override. Leave the original alone, because game updates can overwrite it.", body), Spacer(1, 6)]
s2 += numbered([
    f"In your game folder, find {path('ProjectZomboid64.bat')}. Windows may hide the {path('.bat')} ending, so look for "
    f"{path('ProjectZomboid64')} with <b>Windows Batch File</b> in the <b>Type</b> column.",
    f"Copy it and paste it in the same folder. Rename the copy to {path('ProjectZomboid64-Override')}, and keep "
    f"{path('.bat')} on the end if you can see it.",
    "Right-click your copy and choose <b>Edit</b> (on Windows 11 it may be under <b>Show more options</b>). "
    "It opens in Notepad.",
    "Find this line near the top:",
])
story.append(KeepTogether(s2))
story += [code_block("SET _JAVA_OPTIONS="), Spacer(1, 6),
          P("Change it to this, with no spaces around the <b>=</b> sign:", indented), Spacer(1, 4),
          code_block(f'SET _JAVA_OPTIONS=<font color="{HL_AGENT}">-javaagent:CapacityLimitOverride.jar</font>'),
          Spacer(1, 6)]
story += numbered([
    "Change the memory settings too if you want (see the box below), then save the file and close Notepad.",
    f"Make sure Steam is running, then double-click {path('ProjectZomboid64-Override.bat')}. "
    "A black window opens first, then the game. Leave the black window open while you play.",
], start=5)
story += [Spacer(1, 6), P("<b>Start the game with this file every time you play on my server.</b> Steam's <b>Play</b> button "
            "won't load the override. To make a desktop shortcut, right-click the file and choose "
            "<b>Show more options</b> \u2192 <b>Send to</b> \u2192 <b>Desktop (create shortcut)</b>.", body)]

story += [Spacer(1, 10), tip("Optional: give the game more memory",
    f"The default file lets the game use up to 3 GB, set by {path('-Xmx3072m')}. It appears <b>twice</b>, once on each long "
    f"{path('java.exe')} line. Change <b>both</b> to one of these:<br/>"
    f"\u2022 PC with 16 GB of memory: {path('-Xms4g -Xmx8g')}<br/>"
    f"\u2022 PC with 32 GB or more: {path('-Xms8g -Xmx16g')}<br/>"
    f"{path('-Xms')} is what the game starts with and {path('-Xmx')} is the most it can use. Don't set {path('-Xmx')} above "
    "about half of your PC's memory. Keep a space before and after each setting, and don't change anything else on those lines.")]

story += [Spacer(1, 8), KeepTogether(tip("Check that it worked",
    "On the main menu, near the game's version number, you should see <b>CLB Client: Loaded</b>. If you don't:<br/>"
    "\u2022 Make sure you started the game with your batch file, not Steam's Play button.<br/>"
    f"\u2022 Make sure {path('CapacityLimitOverride.jar')} and your batch file are both in the game folder.<br/>"
    "\u2022 Compare your file with the finished example at the end of this guide.<br/>"
    "If the game stops starting after an update, make a fresh copy of the default batch file and edit it again."))]

story += [Spacer(1, 8), KeepTogether(tip("What about dane's Capacity Limit Bypass on the Workshop?",
    "Our jar is dane's mod with a fix for newer game versions. <b>Use ours for now:</b> when this guide was written, "
    "dane's version didn't load on Build 42.23.<br/><br/>"
    "If dane updates it and I tell you to switch, the steps are the same and you still don't need the DLL. "
    f"Copy {path('CapacityLimitBypass.jar')} from the Workshop mod into your game folder, and use that name in your "
    f"batch file: {path('-javaagent:CapacityLimitBypass.jar')}. Only load one of the two jars."))]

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
s2bat = [Spacer(1, 22), P("Finished batch file example", h2), Spacer(1, 6),
         P(f"Your file from Step 2 should look like this. The "
           f'<font color="#8a5a07"><b>highlighted line</b></font> loads the override, and the '
           f'<font color="#2e7d32"><b>green values</b></font> are the optional memory settings for a 16 GB PC. Long lines '
           f"wrap here; in the real file each {path('java.exe')} command is a single line.", small), Spacer(1, 4),
         bat_block(EDITED_BAT)]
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
