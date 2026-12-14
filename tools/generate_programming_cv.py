from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer


OUTPUT = Path(r"C:\Users\Usuario\Desktop\Practicar\AssistQR\output\pdf\CV-Massimo-Damiano-Programacion.pdf")

BLUE = colors.HexColor("#1F5A83")
TEXT = colors.HexColor("#141414")


def paragraph(text, style):
    return Paragraph(text, style)


def build_cv():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)

    document = SimpleDocTemplate(
        str(OUTPUT),
        pagesize=A4,
        rightMargin=15 * mm,
        leftMargin=15 * mm,
        topMargin=12 * mm,
        bottomMargin=11 * mm,
        title="Massimo Damiano - C# .NET Developer",
        author="Massimo Damiano",
        subject="Programming-focused resume",
    )

    styles = getSampleStyleSheet()
    title = ParagraphStyle(
        "Title",
        parent=styles["Title"],
        fontName="Helvetica-Bold",
        fontSize=22,
        leading=24,
        alignment=TA_CENTER,
        textColor=colors.black,
        spaceAfter=2,
    )
    subtitle = ParagraphStyle(
        "Subtitle",
        parent=styles["Normal"],
        fontName="Helvetica",
        fontSize=12.5,
        leading=15,
        alignment=TA_CENTER,
        textColor=colors.black,
        spaceAfter=4,
    )
    contact = ParagraphStyle(
        "Contact",
        parent=styles["Normal"],
        fontName="Helvetica",
        fontSize=9.6,
        leading=13,
        alignment=TA_CENTER,
        textColor=TEXT,
        linkUnderline=False,
    )
    section = ParagraphStyle(
        "Section",
        parent=styles["Heading2"],
        fontName="Helvetica-Bold",
        fontSize=11.5,
        leading=14,
        alignment=TA_LEFT,
        textColor=colors.black,
        spaceBefore=8,
        spaceAfter=4,
        keepWithNext=True,
    )
    body = ParagraphStyle(
        "Body",
        parent=styles["BodyText"],
        fontName="Helvetica",
        fontSize=9.6,
        leading=12.5,
        alignment=TA_LEFT,
        textColor=TEXT,
        spaceAfter=3,
    )
    project_title = ParagraphStyle(
        "ProjectTitle",
        parent=body,
        fontName="Helvetica-Bold",
        fontSize=10.2,
        leading=13,
        spaceBefore=2,
        spaceAfter=3,
        keepWithNext=True,
    )
    bullet = ParagraphStyle(
        "Bullet",
        parent=body,
        leftIndent=10,
        firstLineIndent=-7,
        bulletIndent=0,
        spaceAfter=2,
    )
    links = ParagraphStyle(
        "Links",
        parent=body,
        fontSize=9.4,
        leading=12,
        textColor=BLUE,
        spaceAfter=4,
    )

    story = [
        paragraph("Massimo Damiano", title),
        paragraph("Junior Backend Developer | C# / .NET", subtitle),
        paragraph(
            'Cordoba, Argentina | <link href="mailto:dev.mdamiano@gmail.com" color="#1F5A83">dev.mdamiano@gmail.com</link> | +54 9 351 289-7267',
            contact,
        ),
        paragraph(
            '<link href="https://github.com/MassimoDamiano" color="#1F5A83">GitHub</link> | '
            '<link href="https://www.linkedin.com/in/massimo-damiano/" color="#1F5A83">LinkedIn</link>',
            contact,
        ),
        Spacer(1, 4),
        paragraph("PROFESSIONAL PROFILE", section),
        paragraph(
            "Junior backend developer focused on C# and ASP.NET Core. I build REST APIs with MySQL persistence, JWT authentication and role-based authorization, applying layered architecture, dependency injection and automated testing. I am completing a University Technical Degree in Computer Application Development and seeking my first professional opportunity in software development.",
            body,
        ),
        paragraph("PROJECTS", section),
        paragraph("AssistQR | Academic attendance management platform", project_title),
        paragraph(
            "AssistQR is a full-stack attendance management system that uses time-limited QR codes and geolocation validation to provide a reliable attendance workflow for educational institutions.",
            body,
        ),
        paragraph(
            "- Implemented student registration, login and teacher subject listing, connecting a C# API to Flutter and MySQL; verified the flows on a physical phone.",
            bullet,
        ),
        paragraph(
            "- Added JWT authentication, role-based access and password hashing; scoped subject queries to the authenticated teacher and handled duplicate emails with HTTP 409.",
            bullet,
        ),
        paragraph(
            "- Structured controllers, services, repositories and DTOs using interfaces and dependency injection; maintained 11 passing backend tests with xUnit and test doubles.",
            bullet,
        ),
        paragraph(
            '<link href="https://github.com/MassimoDamiano/AssistQR" color="#1F5A83">Repository</link>',
            links,
        ),
        paragraph("Weather App | Deployed full-stack application", project_title),
        paragraph(
            "- Designed and deployed an app combining current weather, hourly and daily forecasts, city search, device location and an interactive precipitation radar.",
            bullet,
        ),
        paragraph(
            "- Built an ASP.NET Core API to keep OpenWeather credentials server-side and integrated asynchronous API consumption, loading states and error handling in Flutter.",
            bullet,
        ),
        paragraph(
            "- Organized the client and backend into separate responsibilities, added automated tests and configured GitHub Actions deployments to Azure.",
            bullet,
        ),
        paragraph(
            '<link href="https://jolly-bay-05f34cf10.7.azurestaticapps.net/" color="#1F5A83">Live demo</link> | '
            '<link href="https://github.com/MassimoDamiano/weather-app-backend" color="#1F5A83">Backend</link> | '
            '<link href="https://github.com/MassimoDamiano/weather_app" color="#1F5A83">Frontend</link>',
            links,
        ),
        paragraph("TECHNICAL SKILLS", section),
        paragraph("<b>Backend:</b> C#, ASP.NET Core, REST APIs, JSON, JWT, dependency injection, async/await.", body),
        paragraph("<b>Data and testing:</b> MySQL, SQL, MySqlConnector, parameterized queries, xUnit, Swagger.", body),
        paragraph("<b>Client and delivery:</b> Flutter, Dart, Provider, Git, GitHub, GitHub Actions, Azure.", body),
        paragraph("EDUCATION AND LANGUAGES", section),
        paragraph("<b>University Technical Degree in Computer Application Development</b><br/>Aeronautical University Institute (IUA), Argentina | 2023 - Present", body),
        paragraph("<b>Languages:</b> Spanish (native) | English (B2, upper-intermediate).", body),
    ]

    document.build(story)
    print(OUTPUT)


if __name__ == "__main__":
    build_cv()
