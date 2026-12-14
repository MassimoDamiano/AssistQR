from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK, WD_TAB_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


OUTPUT = Path("output/CV-Massimo-Damiano-Perfil-Operativo.docx")


def set_font(run, name="Aptos", size=10, bold=False, color="202326"):
    run.font.name = name
    run._element.get_or_add_rPr().rFonts.set(qn("w:ascii"), name)
    run._element.get_or_add_rPr().rFonts.set(qn("w:hAnsi"), name)
    run.font.size = Pt(size)
    run.bold = bold
    run.font.color.rgb = RGBColor.from_string(color)


def add_hyperlink(paragraph, text, url, color="3D5A50"):
    part = paragraph.part
    rid = part.relate_to(
        url,
        "http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink",
        is_external=True,
    )
    hyperlink = OxmlElement("w:hyperlink")
    hyperlink.set(qn("r:id"), rid)
    run = OxmlElement("w:r")
    rpr = OxmlElement("w:rPr")
    c = OxmlElement("w:color")
    c.set(qn("w:val"), color)
    rpr.append(c)
    u = OxmlElement("w:u")
    u.set(qn("w:val"), "single")
    rpr.append(u)
    rfonts = OxmlElement("w:rFonts")
    rfonts.set(qn("w:ascii"), "Aptos")
    rfonts.set(qn("w:hAnsi"), "Aptos")
    rpr.append(rfonts)
    sz = OxmlElement("w:sz")
    sz.set(qn("w:val"), "18")
    rpr.append(sz)
    run.append(rpr)
    text_el = OxmlElement("w:t")
    text_el.text = text
    run.append(text_el)
    hyperlink.append(run)
    paragraph._p.append(hyperlink)


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_margins(cell, top=100, start=150, bottom=100, end=150):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for margin, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{margin}"))
        if node is None:
            node = OxmlElement(f"w:{margin}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def remove_table_borders(table):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.first_child_found_in("w:tblBorders")
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        tag = OxmlElement(f"w:{edge}")
        tag.set(qn("w:val"), "nil")
        borders.append(tag)


def section_heading(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text.upper())
    set_font(r, size=10, bold=True, color="202326")
    r.font.letter_spacing = Pt(0.8)
    return p


def bullet(doc, text):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.left_indent = Cm(0.45)
    p.paragraph_format.first_line_indent = Cm(-0.2)
    p.paragraph_format.space_after = Pt(1.8)
    p.paragraph_format.line_spacing = 1.03
    r = p.add_run(text)
    set_font(r, size=9.6, color="303438")
    return p


def experience_header(doc, role, company, dates):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(2)
    p.paragraph_format.keep_with_next = True
    tabs = p.paragraph_format.tab_stops
    tabs.add_tab_stop(Cm(18.2), WD_TAB_ALIGNMENT.RIGHT)
    r = p.add_run(role)
    set_font(r, size=10.5, bold=True)
    r = p.add_run(f"  |  {company}")
    set_font(r, size=10, color="4A504E")
    r = p.add_run(f"\t{dates}")
    set_font(r, size=9.5, bold=True, color="3D5A50")


def build():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    doc = Document()
    section = doc.sections[0]
    section.page_width = Cm(21)
    section.page_height = Cm(29.7)
    section.top_margin = Cm(1.25)
    section.bottom_margin = Cm(1.15)
    section.left_margin = Cm(1.4)
    section.right_margin = Cm(1.4)

    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = "Aptos"
    normal._element.rPr.rFonts.set(qn("w:ascii"), "Aptos")
    normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Aptos")
    normal.font.size = Pt(10)
    normal.font.color.rgb = RGBColor.from_string("303438")

    header = doc.add_table(rows=1, cols=2)
    header.autofit = False
    header.columns[0].width = Cm(12.1)
    header.columns[1].width = Cm(6.1)
    remove_table_borders(header)
    left, right = header.rows[0].cells
    set_cell_margins(left, top=50, start=0, bottom=80, end=150)
    set_cell_margins(right, top=70, start=150, bottom=80, end=0)

    p = left.paragraphs[0]
    p.paragraph_format.space_after = Pt(1)
    r = p.add_run("MASSIMO DAMIANO")
    set_font(r, size=24, bold=True, color="202326")

    p = left.add_paragraph()
    p.paragraph_format.space_after = Pt(0)
    r = p.add_run("OPERACIONES, LOGÍSTICA Y ATENCIÓN AL CLIENTE")
    set_font(r, size=11.5, bold=True, color="3D5A50")

    p = right.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    p.paragraph_format.space_after = Pt(1)
    r = p.add_run("Córdoba, Argentina")
    set_font(r, size=9)
    p = right.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    p.paragraph_format.space_after = Pt(1)
    add_hyperlink(p, "dev.mdamiano@gmail.com", "mailto:dev.mdamiano@gmail.com")
    p = right.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    p.paragraph_format.space_after = Pt(1)
    r = p.add_run("+54 9 351 289 7267")
    set_font(r, size=9)
    section_heading(doc, "Perfil profesional")
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(2)
    p.paragraph_format.line_spacing = 1.05
    text = (
        "Actualmente estoy finalizando la Tecnicatura Universitaria en Desarrollo de Aplicaciones "
        "Informáticas y busco una oportunidad laboral que me permita aportar mi experiencia y continuar "
        "desarrollándome profesionalmente. Cuento con experiencia en producción, control de stock, preparación "
        "de pedidos, control de calidad, atención al cliente, manejo de caja y soporte técnico informático. "
        "Me caracterizo por la responsabilidad, el orden, la predisposición y el trabajo en equipo."
    )
    r = p.add_run(text)
    set_font(r, size=9.8)

    section_heading(doc, "Experiencia laboral")
    experience_header(doc, "Encargado de producción", "Glabs Detail", "2023 - 2026")
    bullet(doc, "Coordinación y ejecución de las tareas diarias de producción.")
    bullet(doc, "Capacitación y acompañamiento de nuevos empleados durante su incorporación.")
    bullet(doc, "Control de stock y seguimiento de insumos necesarios para la operación.")
    bullet(doc, "Preparación y gestión de pedidos para su entrega.")
    bullet(doc, "Control de calidad de los productos terminados antes de su despacho.")

    experience_header(doc, "Cajero", "Wynwood Bar", "2022")
    bullet(doc, "Cobro y atención a clientes en caja.")
    bullet(doc, "Apoyo a los mozos y colaboración con el equipo durante momentos de menor actividad en caja.")

    experience_header(doc, "Soporte técnico informático independiente", "Servicios particulares", "2022 - Actualidad")
    bullet(doc, "Diagnóstico y resolución de problemas básicos de hardware y software.")
    bullet(doc, "Instalación y configuración de sistemas operativos, programas y periféricos.")
    bullet(doc, "Mantenimiento preventivo, optimización de equipos y asistencia a usuarios.")

    section_heading(doc, "Formación")
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(1)
    tabs = p.paragraph_format.tab_stops
    tabs.add_tab_stop(Cm(18.2), WD_TAB_ALIGNMENT.RIGHT)
    r = p.add_run("Tecnicatura Universitaria en Desarrollo de Aplicaciones Informáticas")
    set_font(r, size=10, bold=True)
    r = p.add_run("\t2023 - Actualidad")
    set_font(r, size=9.3, bold=True, color="3D5A50")
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(2)
    r = p.add_run("Instituto Universitario Aeronáutico")
    set_font(r, size=9.4, color="555B59")

    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(1)
    tabs = p.paragraph_format.tab_stops
    tabs.add_tab_stop(Cm(18.2), WD_TAB_ALIGNMENT.RIGHT)
    r = p.add_run("Técnico en reparación y mantenimiento de PC")
    set_font(r, size=10, bold=True)
    r = p.add_run("\t2022")
    set_font(r, size=9.3, bold=True, color="3D5A50")
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(2)
    r = p.add_run("Universidad Tecnológica Nacional")
    set_font(r, size=9.4, color="555B59")

    section_heading(doc, "Conocimientos adicionales")
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(0)
    r = p.add_run("Tecnología: ")
    set_font(r, size=9.6, bold=True)
    r = p.add_run("Flutter y Dart, C# y .NET, APIs REST, bases de datos SQL y Git.  ")
    set_font(r, size=9.6)
    r = p.add_run("Idiomas: ")
    set_font(r, size=9.6, bold=True)
    r = p.add_run("inglés intermedio B2.")
    set_font(r, size=9.6)

    props = doc.core_properties
    props.title = "Currículum de operaciones logística y atención al cliente"
    props.subject = "Perfil operativo con experiencia en producción, logística, stock y atención al cliente"
    props.author = "Massimo Damiano"
    props.keywords = "repositor, producción, stock, pedidos, control de calidad, caja"

    doc.save(OUTPUT)
    print(OUTPUT.resolve())


if __name__ == "__main__":
    build()
