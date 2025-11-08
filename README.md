````markdown
# TEF Masiva — Generador de Archivos Bancarios

Aplicación Ruby on Rails que permite leer archivos Excel (.xlsx) con solicitudes de pago y generar archivos `.txt` listos para carga masiva en el Banco de Chile o bancos externos (formato TOB).

Propósito: simplificar la preparación de transferencias electrónicas (TEF) masivas sin ejecutar pagos automáticamente.
El sistema genera archivos compatibles con el portal bancario para su carga manual segura.

---

## Características principales

- Soporta encabezado en la primera fila (A–J) o archivos sin encabezado: las columnas se pueden mapear desde la interfaz antes de procesar.
- Validaciones por fila: RUT (formato básico), banco existente en `BANK_FILE_BANKS`, cuenta y monto válidos (> 0). Las filas inválidas se omiten y se listan en un informe de errores descargable.
- Tipos de archivo aceptados: .xlsx (recomendado) y .xls; tamaño máximo por carga configurable (por defecto 5 MB).
- Codificación UTF-8; caracteres especiales se normalizan y se truncan según las longitudes requeridas por el formato bancario.
- Previsualización de importación: vista previa de las n primeras filas, conteo de filas válidas/invalidas y total acumulado antes de generar el `.txt`.
- Registro de auditoría: se guarda el resultado de la importación con motivo de error por fila (línea, razón) para facilitar correcciones y reintentos.
- Genera archivos .txt de 216 o 220 caracteres por línea según el banco:
  - Banco de Chile → código `TEC`, 216 caracteres.
  - Otros bancos → código `TOB`, 220 caracteres, incluye tipo de cuenta (`CTD` / `JUV`).
- Persistencia de destinatarios (modelo `Recipient`) con sus datos bancarios e historial de uso.
- Configuración dinámica por variables de entorno (`BANK_FILE_COMPANIES`, `BANK_FILE_BANKS`).
- Interfaz web simple (Bootstrap 5) para cargar el Excel y descargar el `.txt`.
- Listo para desplegar en Heroku con PostgreSQL.

---

## Stack Tecnológico

| Componente | Tecnología |
|-------------|-------------|
| Framework | Ruby on Rails 7 |
| Base de datos | PostgreSQL |
| Frontend | Bootstrap 5 (CDN) |
| Excel import | [roo](https://github.com/roo-rb/roo) |
| Variables de entorno | [dotenv-rails](https://github.com/bkeepers/dotenv) |
| Despliegue | Heroku |
| Tests | RSpec + FactoryBot |

---

## Requisitos

- Ruby 3.2+
- Rails 7+
- PostgreSQL 14+
- Bundler instalado (`gem install bundler`)
- Heroku CLI y GitHub CLI (opcional para despliegue)

---

## Instalación local

```bash
# Clonar el repo
git clone https://github.com/tuusuario/tef-masiva.git
cd tef-masiva

# Instalar dependencias
bundle install

# Configurar base de datos
rails db:create db:migrate

# Cargar variables de entorno
cp .env.example .env
# Editar .env con tus datos
````

Ejemplo de `.env` válido:

```dotenv
BANK_FILE_COMPANIES='[{"name":"COMERCIAL IRONTRUST","rut":"76445750-1","charge_account":"8000244403"},{"name":"TUBOTRUST","rut":"76316185-4","charge_account":"8001507204"}]'

BANK_FILE_BANKS='[{"name":"Banco de Chile","rut":"97.004.000-5"},{"name":"Banco Estado","rut":"97.030.000-7"},{"name":"Banco BCI","rut":"97.006.000-6"}]'
```

Luego, inicia el servidor:

```bash
bin/rails server
```

Abrir en el navegador:
[http://localhost:3000](http://localhost:3000)

---

## Estructura del archivo Excel

El sistema espera un archivo con las siguientes columnas:

| Columna | Campo                | Descripción                                                           |
| ------- | -------------------- | --------------------------------------------------------------------- |
| A       | company              | Nombre de la empresa que paga (debe existir en `BANK_FILE_COMPANIES`) |
| B       | payee_name           | Nombre del beneficiario                                               |
| C       | payee_rut            | RUT del beneficiario                                                  |
| D       | document_type        | Tipo de documento (ej: FACTURA, OC, etc.)                             |
| E       | document_number      | Número de documento                                                   |
| F       | amount               | Monto a pagar                                                         |
| G       | bank_name            | Nombre del banco (debe existir en `BANK_FILE_BANKS`)                  |
| H       | payee_account_type   | Tipo de cuenta (`corriente` o `vista`)                                |
| I       | payee_account_number | Número de cuenta                                                      |
| J       | email                | Correo del beneficiario                                               |

Concepto y asunto del pago se generan concatenando `D + E`.

---

## Formato de salida (.txt)

Cada línea corresponde a una transferencia.
La longitud depende del tipo de banco:

### Banco de Chile (TEC)

* 216 caracteres por línea.
* Sin campo de tipo de cuenta.

### Otros bancos (TOB)

* 220 caracteres por línea.
* Incluye `CTD` / `JUV` en posiciones 217–219 y espacio final (220).

Ejemplo (resumen de posiciones):

| Campo                        | Posición | Longitud | Relleno         |
| ---------------------------- | -------- | -------- | --------------- |
| Tipo operación (`TEC`/`TOB`) | 1–3      | 3        | Fijo            |
| RUT cliente                  | 4–13     | 10       | Ceros izquierda |
| Cuenta cargo                 | 14–25    | 12       | Ceros izquierda |
| RUT beneficiario             | 26–35    | 10       | Ceros izquierda |
| Nombre beneficiario          | 36–65    | 30       | Espacios        |
| Cuenta beneficiario          | 66–83    | 18       | Espacios        |
| RUT banco                    | 84–93    | 10       | Ceros izquierda |
| Monto                        | 94–104   | 11       | Ceros izquierda |
| Abono inmediato              | 105      | 1        | Espacio         |
| Motivo                       | 106–135  | 30       | Espacios        |
| Notificación                 | 136      | 1        | “1”             |
| Asunto                       | 137–166  | 30       | Espacios        |
| Email                        | 167–216  | 50       | Espacios        |
| Tipo cuenta (solo TOB)       | 217–219  | 3        | CTD/JUV         |
| Filler final (solo TOB)      | 220      | 1        | Espacio         |

---

## Base de datos

Modelo `Recipient`:

```ruby
t.string :company_name
t.string :payee_name
t.string :payee_rut
t.string :bank_name
t.string :bank_rut
t.string :account_type
t.string :account_number
t.string :email
t.datetime :last_used_at
```

Cada vez que se carga un Excel, los destinatarios se crean o actualizan automáticamente.

---

## Despliegue en Heroku

```bash
heroku create tef-masiva
heroku addons:create heroku-postgresql:hobby-dev
heroku config:set BANK_FILE_COMPANIES='[...]'
heroku config:set BANK_FILE_BANKS='[...]'
git push heroku main
heroku run rails db:migrate
```

Abrir la aplicación:

```bash
heroku open
```

---

## Tests (RSpec)

```bash
bundle exec rspec
```

Incluye tests para:

* Validaciones de modelo `Recipient`.
* Formato del archivo bancario (longitud, padding, TEC/TOB).
* Parser de Excel.

---

## Estructura del proyecto

```
app/
 ├─ controllers/
 │   ├─ uploads_controller.rb
 │   └─ recipients_controller.rb
 ├─ models/
 │   └─ recipient.rb
 ├─ services/
 │   ├─ excel_to_bank_file.rb
 │   └─ bank_file_generator.rb
 └─ views/
     ├─ uploads/new.html.erb
     └─ recipients/
lib/
 ├─ bank_file_config.rb
 └─ bank_file_generator.rb
```

---

## Licencia

MIT License © 2025 — Desarrollado por [Tu Nombre o Empresa]
Puede usarse y adaptarse libremente con atribución.

---

## Próximas mejoras

* Validación avanzada de RUT chileno con dígito verificador.
* Previsualización del archivo antes de generar.
* Envío automático de correos de notificación.
* API REST para integración con sistemas externos.

```
