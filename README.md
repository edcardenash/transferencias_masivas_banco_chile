````markdown
# TEF Masiva — Generador de Archivos Bancarios

Aplicación Ruby on Rails que permite leer archivos Excel (.xlsx) con solicitudes de pago y generar archivos `.txt` listos para carga masiva en el Banco de Chile o bancos externos (formato TOB).

Propósito: simplificar la preparación de transferencias electrónicas (TEF) masivas sin ejecutar pagos automáticamente.
El sistema genera archivos compatibles con el portal bancario para su carga manual segura.
Banco de Chile no ofrece una herramienta para generar directamente el archivo `.txt`; solo entrega un PDF con las indicaciones para construirlo, lo que vuelve el proceso engorroso y propenso a errores.

---

## Características principales

- Lee las columnas A–J en un orden fijo. Se permite una fila de encabezado cuando la celda C contiene “RUT”; no hay mapeo de columnas desde la interfaz.
- Omite filas vacías. Si una fila con datos no es válida, cancela la generación e informa el número de fila para que se corrija y se vuelva a cargar.
- Acepta archivos `.xlsx` y `.xls` de hasta 5 MB.
- Valida el formato básico del RUT, la empresa y el banco configurados, la cuenta numérica, el correo y que el monto sea un entero positivo.
- Genera el archivo antes de guardar los cambios de destinatarios; si el procesamiento falla, no persiste actualizaciones parciales.
- Genera archivos `.txt` UTF-8 con registros de 216 o 219 caracteres según el banco:
  - Banco de Chile → código `TEC`, 216 caracteres.
  - Otros bancos → código `TOB`, 219 caracteres, incluye tipo de cuenta (`CTD` / `JUV`) en las posiciones 217–219.
- La longitud indicada es en caracteres; los bytes pueden variar cuando el registro contiene caracteres UTF-8 multibyte.
- Persistencia de destinatarios (modelo `Recipient`) con sus datos bancarios e historial de uso.
- Permite agregar transferencias desde la aplicación usando destinatarios guardados y generar TXT para las seleccionadas, agrupados por empresa pagadora. Cuando se generan varios archivos, se descargan en un ZIP.
- La carga por Excel sigue disponible como alternativa.
- Configuración dinámica por variables de entorno (`BANK_FILE_COMPANIES`, `BANK_FILE_BANKS`).
- Interfaz web simple (Bootstrap 5) para cargar el Excel y descargar el `.txt`.
- Listo para desplegar en Heroku con PostgreSQL.
- Las rutas permanecen públicas y no requieren inicio de sesión.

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

- Ruby 3.4.3 (versión fijada en el proyecto)
- Rails 7.1+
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

# Crear .env en la raíz y agregar BANK_FILE_COMPANIES y BANK_FILE_BANKS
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

## Transferencias desde la aplicación

En **Transferencias**, busca un destinatario guardado por nombre o RUT y selecciona una sugerencia; luego indica la empresa pagadora, el tipo y número de documento y el monto.
Luego selecciona las transferencias que quieras incluir y genera los archivos. Se crea un `.txt` por empresa y por cada grupo de hasta 30 transferencias, con el nombre de la empresa y la fecha; si se generan varios archivos, se entregan en un ZIP.
La carga por Excel permanece disponible en **Cargar Excel**.

---

## Estructura del archivo Excel

Se incluye la plantilla [formato-transferencias.xlsx](docs/formato-transferencias.xlsx) para que el usuario la complete y cargue a la aplicación.
Debes generar un archivo distinto por cada empresa que paga: todas las filas de un mismo archivo deben corresponder a la misma empresa.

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

* 219 caracteres por línea.
* Incluye `CTD` / `JUV` en posiciones 217–219; no agrega un carácter final en la posición 220.
* La cantidad de bytes puede ser mayor que la longitud en caracteres si hay letras acentuadas u otros caracteres UTF-8 multibyte.
* Si el tipo de cuenta está vacío, se usa `CTD`; un valor no reconocido cancela la carga.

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
La tabla tiene índices para buscar por RUT/banco/cuenta y ordenar por último uso; la combinación no está declarada única.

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

* Formato básico del RUT y email del modelo `Recipient`.
* Longitud de los registros TEC/TOB y validación de monto/tipo de cuenta.
* Generación desde filas de Excel, errores de validación y ausencia de persistencia parcial.
* Renderizado de las vistas show/edit de destinatarios.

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
 │   └─ excel_to_bank_file.rb
 └─ views/
     ├─ uploads/new.html.erb
     └─ recipients/
lib/
 ├─ bank_file_config.rb
 └─ bank_file_generator.rb
```

---

## Licencia

MIT License © 2025 — Desarrollado por Edgar Cárdenas
Puede usarse y adaptarse libremente con atribución.

---

## Próximas mejoras

* Validación avanzada de RUT chileno con dígito verificador.
* Previsualización del archivo antes de generar.
* Envío automático de correos de notificación.
* API REST para integración con sistemas externos.

```
