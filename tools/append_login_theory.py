from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Pt, RGBColor


SOURCE = Path("tmp/TDP_Damiano-Fernandez.docx")
OUTPUT = Path("output/TDP_Damiano-Fernandez-con-teoria-login.docx")


def set_run_font(run, name="Arial", size=11, bold=False, color="000000"):
    run.font.name = name
    run._element.get_or_add_rPr().rFonts.set(qn("w:ascii"), name)
    run._element.get_or_add_rPr().rFonts.set(qn("w:hAnsi"), name)
    run.font.size = Pt(size)
    run.bold = bold
    run.font.color.rgb = RGBColor.from_string(color)


def add_heading(doc, text, level=1):
    p = doc.add_paragraph(style=f"Heading {level}")
    p.paragraph_format.space_before = Pt(12 if level == 1 else 9)
    p.paragraph_format.space_after = Pt(5)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    set_run_font(r, size=16 if level == 1 else 13, bold=True)
    return p


def add_body(doc, text, bold_lead=None):
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(5)
    p.paragraph_format.line_spacing = 1.08
    if bold_lead:
        r = p.add_run(bold_lead)
        set_run_font(r, bold=True)
    r = p.add_run(text)
    set_run_font(r)
    return p


def add_bullet(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Pt(18)
    p.paragraph_format.first_line_indent = Pt(-10)
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.line_spacing = 1.05
    r = p.add_run(f"• {text}")
    set_run_font(r)
    return p


def add_number(doc, number, text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Pt(18)
    p.paragraph_format.first_line_indent = Pt(-14)
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.line_spacing = 1.05
    r = p.add_run(f"{number}. {text}")
    set_run_font(r)
    return p


def add_code(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Pt(18)
    p.paragraph_format.right_indent = Pt(18)
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.line_spacing = 1.0
    pPr = p._p.get_or_add_pPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), "F2F2F2")
    pPr.append(shd)
    for idx, line in enumerate(text.splitlines()):
        if idx:
            p.add_run().add_break()
        r = p.add_run(line)
        set_run_font(r, name="Consolas", size=9.5, color="202020")
    return p


def build():
    doc = Document(SOURCE)
    doc.add_page_break()

    title = doc.add_paragraph(style="Title")
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title.paragraph_format.space_after = Pt(8)
    r = title.add_run("Anexo teórico del login con JWT")
    set_run_font(r, size=20, bold=True)

    subtitle = doc.add_paragraph()
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    subtitle.paragraph_format.space_after = Pt(14)
    r = subtitle.add_run("Funcionamiento interno de la autenticación en AssistQR")
    set_run_font(r, size=12, color="4F4F4F")

    add_heading(doc, "1 Objetivo del login", 1)
    add_body(doc, "El login permite comprobar la identidad de una persona antes de darle acceso a las funciones privadas de AssistQR. El usuario envía correo electrónico y contraseña. El backend busca la cuenta, verifica la contraseña sin exponerla y, si las credenciales son válidas, genera un token JWT. Ese token acompaña las peticiones posteriores para identificar al usuario.")
    add_body(doc, "El login no autoriza automáticamente todas las operaciones. Primero se autentica la identidad y después cada endpoint decide si ese usuario tiene permiso para realizar una acción.")

    add_heading(doc, "2 Autenticación y autorización", 1)
    add_body(doc, " responde a la pregunta «¿quién es el usuario?». En AssistQR se resuelve verificando el correo y la contraseña y generando un JWT.", "Autenticación:")
    add_body(doc, " responde a la pregunta «¿qué puede hacer ese usuario?». Por ejemplo, un docente puede crear una materia y un estudiante puede registrar su asistencia. La autorización usa el rol y también reglas del negocio, como pertenencia, inscripción o propiedad del recurso.", "Autorización:")
    add_code(doc, "Autenticación  -> identifica al usuario\nAutorización   -> determina sus permisos")

    add_heading(doc, "3 Recorrido completo del login", 1)
    for number, item in enumerate([
        "Flutter envía una petición POST al endpoint de login con correo y contraseña en formato JSON.",
        "ASP.NET Core convierte el JSON en un objeto LoginRequest. Este proceso se llama model binding.",
        "AuthController recibe el LoginRequest y llama a IAuthService.AuthenticateAsync.",
        "AuthService coordina el caso de uso y solicita al repositorio que busque el usuario por correo.",
        "AuthUserRepository consulta MySQL mediante una consulta parametrizada y devuelve un AuthUser o null.",
        "AuthService comprueba que la cuenta exista, esté activa y que la contraseña coincida con el hash guardado.",
        "Si las credenciales son correctas, AuthService construye un AuthenticatedUser sin contraseña ni hash.",
        "TokenService convierte el identificador, correo y rol en claims, firma el JWT y prepara el vencimiento.",
        "El backend construye un LoginResponse con el token, su tipo, su vencimiento y los datos públicos del usuario.",
        "AuthController devuelve 200 OK a Flutter. Si las credenciales son inválidas, devuelve 401 Unauthorized.",
    ], start=1):
        add_number(doc, number, item)
    add_code(doc, "Flutter -> AuthController -> AuthService -> IAuthUserRepository\n       -> AuthUserRepository -> MySQL\n       <- AuthUser <- verificación de contraseña\n       -> TokenService -> LoginResponse -> Flutter")

    add_heading(doc, "4 Archivos y responsabilidades", 1)

    add_heading(doc, "4.1 LoginRequest", 2)
    add_body(doc, "Es el DTO de entrada. Representa exclusivamente los datos que Flutter puede enviar para iniciar sesión: correo y contraseña. Los atributos Required y EmailAddress permiten rechazar datos estructuralmente inválidos antes de ejecutar la lógica del servicio.")
    add_body(doc, "El DTO no consulta la base de datos ni valida si la contraseña es correcta. Solamente define el contrato HTTP de entrada.")

    add_heading(doc, "4.2 AuthController", 2)
    add_body(doc, "Es la entrada HTTP del caso de uso. Recibe LoginRequest, recibe también el CancellationToken asociado a la petición y llama al servicio de autenticación. No debería contener consultas SQL, comprobaciones criptográficas ni reglas complejas.")
    add_body(doc, "Su responsabilidad final es traducir el resultado a HTTP: 200 OK cuando el login es correcto, 400 Bad Request cuando el formato no es válido y 401 Unauthorized cuando las credenciales no permiten autenticar al usuario.")

    add_heading(doc, "4.3 IAuthService", 2)
    add_body(doc, "Es la interfaz que define el contrato de autenticación. Declare un método no significa que .NET ya lo haya implementado. AuthenticateAsync es un nombre elegido por el proyecto. AuthService debe implementar exactamente esa firma.")
    add_code(doc, "Task<AuthenticatedUser?> AuthenticateAsync(\n    LoginRequest request,\n    CancellationToken cancellationToken);")
    add_body(doc, "Task indica que la operación es asincrónica. AuthenticatedUser? indica que puede devolver un usuario autenticado o null. El sufijo Async es una convención de nombres para métodos asincrónicos.")

    add_heading(doc, "4.4 AuthService", 2)
    add_body(doc, "Contiene la lógica del login. Usa IAuthUserRepository para buscar al usuario y IPasswordHasher para verificar la contraseña. El servicio decide si la autenticación continúa o se rechaza.")
    add_bullet(doc, "Si el correo no corresponde a una cuenta, devuelve null.")
    add_bullet(doc, "Si la cuenta está inactiva, devuelve null.")
    add_bullet(doc, "Si la contraseña no coincide con el hash, devuelve null.")
    add_bullet(doc, "Si todo es válido, devuelve un AuthenticatedUser con datos seguros.")

    add_heading(doc, "4.5 IAuthUserRepository", 2)
    add_body(doc, "Es el contrato de acceso a datos necesario para el login. Expresa que debe existir una operación capaz de buscar un usuario por correo, sin obligar al servicio a conocer MySQL, SQL ni MySqlConnector.")

    add_heading(doc, "4.6 AuthUserRepository", 2)
    add_body(doc, "Es la implementación concreta del contrato. Abre la conexión, crea una consulta parametrizada, ejecuta la lectura y transforma la fila de MySQL en un AuthUser. Utilizar un parámetro para el correo evita concatenar texto del usuario dentro del SQL y reduce el riesgo de inyección SQL.")
    add_body(doc, "El repositorio obtiene datos; no decide si el usuario tiene permiso para entrar. Esa decisión corresponde al servicio.")

    add_heading(doc, "4.7 AuthUser", 2)
    add_body(doc, "Es un modelo interno que representa la información necesaria para autenticar: identificador, correo, hash de contraseña, rol y estado activo. Puede contener PasswordHash porque permanece dentro del backend. Nunca debe serializarse como respuesta para Flutter.")

    add_heading(doc, "4.8 AuthenticatedUser", 2)
    add_body(doc, "Representa al usuario después de validar sus credenciales. Contiene identificador, correo y rol, pero no contraseña ni hash. Es el dato seguro que puede entregarse al generador de tokens.")

    add_heading(doc, "4.9 JwtOptions", 2)
    add_body(doc, "Agrupa la configuración utilizada para crear y validar JWT.")
    add_bullet(doc, "Issuer identifica quién emitió el token, por ejemplo la API de AssistQR.")
    add_bullet(doc, "Audience identifica para qué cliente o sistema fue generado.")
    add_bullet(doc, "SigningKey es la clave secreta usada para firmar y validar el token.")
    add_bullet(doc, "ExpirationMinutes define durante cuánto tiempo será válido.")
    add_body(doc, "Issuer, Audience y ExpirationMinutes pueden vivir en configuración pública. SigningKey debe mantenerse en User Secrets durante el desarrollo y en un gestor seguro de secretos en producción.")

    add_heading(doc, "4.10 ITokenService y TokenService", 2)
    add_body(doc, "ITokenService define que existe una operación para crear el resultado del login a partir de un usuario autenticado. TokenService implementa esa operación usando JwtOptions y las bibliotecas de JWT.")
    add_body(doc, "TokenService implementa ITokenService; no debe recibir otro ITokenService en su constructor. Hacerlo produciría una dependencia circular, porque para crear TokenService sería necesario crear antes otro servicio del mismo tipo.")

    add_heading(doc, "4.11 LoginResponse y UserResponse", 2)
    add_body(doc, "LoginResponse es el contrato de salida que recibe Flutter. Incluye AccessToken, TokenType, ExpiresAtUtc y User. UserResponse contiene únicamente datos públicos del usuario. Esta separación evita exponer accidentalmente el hash o información interna de autenticación.")

    add_heading(doc, "4.12 Program.cs", 2)
    add_body(doc, "Es el punto donde se registran las dependencias y se vinculan las interfaces con sus implementaciones. También enlaza la sección Jwt de configuración con JwtOptions. Más adelante debe configurar la validación Bearer para que ASP.NET Core pueda aceptar y verificar los JWT recibidos en endpoints protegidos.")
    add_code(doc, "IAuthUserRepository -> AuthUserRepository\nIAuthService        -> AuthService\nITokenService       -> TokenService\nIPasswordHasher     -> PasswordHasher")

    add_heading(doc, "5 Verificación segura de contraseñas", 1)
    add_body(doc, "La base de datos no debe guardar contraseñas en texto plano. Al registrar un usuario, se genera un hash mediante PasswordHasher. Durante el login no se descifra ese hash: VerifyHashedPassword toma el hash almacenado y la contraseña enviada, realiza el cálculo correspondiente y devuelve un resultado de verificación.")
    add_body(doc, "El hash no es una contraseña cifrada que pueda recuperarse. Es una representación diseñada para verificar coincidencias. Tampoco debe aparecer en logs, respuestas HTTP o tokens.")

    add_heading(doc, "6 Qué es un JWT", 1)
    add_body(doc, "JWT significa JSON Web Token. Es una cadena firmada que transporta información verificable. En AssistQR permite que el cliente demuestre en peticiones posteriores que ya realizó un login válido.")
    add_body(doc, "Un JWT tiene tres partes separadas por puntos:")
    add_bullet(doc, "Header: indica el tipo de token y el algoritmo de firma.")
    add_bullet(doc, "Payload: contiene claims y metadatos como issuer, audience y vencimiento.")
    add_bullet(doc, "Signature: demuestra que el contenido fue emitido por el backend y no fue alterado.")
    add_body(doc, "El payload está codificado, no cifrado. Cualquier persona que posea el token puede leerlo. Por eso nunca se incluyen contraseñas, hashes, claves privadas ni datos sensibles innecesarios.")

    add_heading(doc, "7 Claims del usuario", 1)
    add_body(doc, "Un claim es una afirmación escrita como tipo y valor. Por ejemplo, «el identificador es 15» o «el rol es STUDENT». Los claims básicos de AssistQR son:")
    add_bullet(doc, "NameIdentifier: identificador único del usuario.")
    add_bullet(doc, "Email: correo electrónico autenticado.")
    add_bullet(doc, "Role: rol utilizado por las reglas de autorización.")
    add_body(doc, "Issuer y Audience también están dentro del JWT, pero no describen al usuario. Son metadatos del token: quién lo creó y para quién fue creado.")

    add_heading(doc, "8 Firma del token", 1)
    add_body(doc, "La firma funciona como un sello del backend. Primero SigningKey se transforma en una clave criptográfica. Después SigningCredentials combina esa clave con el algoritmo HMAC SHA-256. La biblioteca calcula una firma utilizando el contenido del token y la clave secreta.")
    add_body(doc, "Flutter recibe el JWT, pero nunca recibe SigningKey. Cuando el token vuelve a la API, el backend usa la misma clave para validar la firma. Si alguien modifica el identificador o el rol, la firma deja de coincidir y el token debe rechazarse.")

    add_heading(doc, "9 Expiración y sesión", 1)
    add_body(doc, "ExpirationMinutes determina el vencimiento. Después de esa fecha, el token deja de ser aceptado y la API responde 401 Unauthorized. El JWT representa una autorización temporal, pero SigningKey no es la sesión y tampoco concede permisos por sí misma.")
    add_body(doc, "Un valor muy corto facilita las pruebas. En producción debe definirse una duración razonable según el riesgo y, si se necesitan sesiones prolongadas, puede incorporarse un mecanismo separado de refresh tokens.")

    add_heading(doc, "10 Peticiones posteriores al login", 1)
    add_body(doc, "Flutter guarda temporalmente el access token y lo envía en el encabezado Authorization de las peticiones protegidas.")
    add_code(doc, "Authorization: Bearer <access-token>")
    add_body(doc, "El middleware de autenticación valida firma, issuer, audience y expiración. Si el token es válido, construye la identidad de la petición con sus claims. Luego la autorización comprueba el rol y las reglas particulares del recurso.")
    add_body(doc, "Un JWT válido no alcanza para cualquier operación. Por ejemplo, al registrar asistencia todavía deben comprobarse la cuenta activa, el rol de estudiante, la inscripción, la clase abierta, la vigencia del QR, la distancia y la ausencia de un registro duplicado.")

    add_heading(doc, "11 CancellationToken", 1)
    add_body(doc, "CancellationToken no es el JWT. Es una señal de cancelación asociada al trabajo asincrónico. Si Flutter cancela la petición o se corta la conexión, el controller puede propagarla al service, al repositorio y finalmente a MySQL para abandonar operaciones que ya no son necesarias.")

    add_heading(doc, "12 Inyección de dependencias", 1)
    add_body(doc, "ASP.NET Core crea los objetos necesarios a partir de los registros de Program.cs. AuthController solicita IAuthService; AuthService solicita IAuthUserRepository e IPasswordHasher; TokenService solicita IOptions de JwtOptions. Cada clase recibe solo las dependencias que necesita y no las construye manualmente.")
    add_body(doc, "La interfaz define qué operación debe existir y la clase concreta define cómo se realiza. Esto reduce el acoplamiento y permite reemplazar dependencias por dobles de prueba en tests unitarios.")

    add_heading(doc, "13 Respuestas HTTP del login", 1)
    add_bullet(doc, "200 OK: credenciales válidas; devuelve LoginResponse.")
    add_bullet(doc, "400 Bad Request: el JSON, el correo o los campos requeridos son inválidos.")
    add_bullet(doc, "401 Unauthorized: correo o contraseña incorrectos, cuenta inactiva o token inválido o vencido.")
    add_bullet(doc, "403 Forbidden: el usuario está autenticado, pero no posee permisos para la operación solicitada.")
    add_body(doc, "Para evitar revelar información útil a un atacante, el login no debería indicar si falló específicamente el correo, la contraseña o el estado de la cuenta.")

    add_heading(doc, "14 Estado actual de la implementación", 1)
    add_body(doc, "Al momento de esta revisión ya existen LoginRequest, AuthController, IAuthService, AuthService, IAuthUserRepository, AuthUserRepository, AuthUser, AuthenticatedUser, JwtOptions, ITokenService, TokenService, LoginResponse y UserResponse.")
    add_body(doc, "La búsqueda por correo y la verificación del hash ya están representadas. TokenService todavía debe reemplazar el token de ejemplo por la creación real del JWT y devolver un LoginResponse compatible con su constructor y propiedades.")
    add_body(doc, "También se debe registrar ITokenService con TokenService, conectar la generación del token con el resultado del login, colocar la sección Jwt en el nivel correcto de configuración y agregar la autenticación Bearer al pipeline. Hasta completar y probar esos pasos, el login no debe considerarse terminado.")

    add_heading(doc, "15 Reglas de seguridad para recordar", 1)
    for item in [
        "No guardar contraseñas en texto plano.",
        "No devolver PasswordHash a Flutter.",
        "No incluir secretos ni información sensible dentro del JWT.",
        "No guardar SigningKey en Git ni en appsettings.json.",
        "No registrar contraseñas, hashes o JWT completos en logs.",
        "Validar firma, issuer, audience y expiración en cada token recibido.",
        "Aplicar autorización y reglas del negocio incluso cuando el JWT sea válido.",
        "Usar HTTPS en producción.",
        "Devolver mensajes de error que no revelen si una cuenta existe.",
        "Agregar pruebas unitarias y de integración antes de considerar terminado el módulo.",
    ]:
        add_bullet(doc, item)

    add_heading(doc, "16 Explicación breve para una entrevista", 1)
    add_body(doc, "El login de AssistQR recibe correo y contraseña mediante un DTO. AuthController delega en AuthService, que obtiene el usuario mediante un repositorio y verifica la contraseña contra el hash almacenado. Si la cuenta está activa y las credenciales son válidas, TokenService genera un JWT firmado con HMAC SHA-256 que incluye identificador, correo y rol como claims, además de issuer, audience y vencimiento. El controller devuelve LoginResponse y Flutter envía el token como Bearer en las siguientes peticiones. La API valida el token y aplica la autorización de cada recurso.")

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    doc.core_properties.title = "TDP AssistQR con teoría del login JWT"
    doc.save(OUTPUT)
    print(OUTPUT.resolve())


if __name__ == "__main__":
    build()
