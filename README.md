# Supply Chain Analytics & Machine Learning 🚚⚙️

Este proyecto es un sistema integrado de logística y cadena de suministro que combina el diseño de bases de datos relacionales con análisis predictivo. Cubre el ciclo completo de los datos: desde la definición del esquema (DDL) y la inserción de datos (DML), hasta la extracción de consultas analíticas (DQL) orientadas a alimentar modelos de Machine Learning utilizando Python.

## 👤 Autor
* **Nombre:** German Eduardo Meins Aguila
* **ID:** NF1028738

---

## 📂 Estructura del Proyecto

El repositorio consta de dos componentes principales:

* **`supply_chain_db.sql`**: Un script SQL maestro que se encarga de:
  * **DDL (Data Definition Language):** Creación de la base de datos `supply_chain_db` y tablas relacionales (`customers`, `transporters`, `packages`, `shipments`, etc.).
  * **DML (Data Manipulation Language):** Inserción (Seeding) de datos simulados para recrear un entorno logístico realista, incluyendo el manejo de datos en formato JSON para sensores IoT.
  * **DQL (Data Query Language):** Consultas analíticas complejas diseñadas específicamente para extraer *features* (variables) y *targets* (objetivos) para modelos de clasificación, series de tiempo y regresión.

* **`Machine _learning_sql.ipynb`**: Un Jupyter Notebook en Python que:
  * Se conecta directamente a la base de datos MySQL.
  * Ejecuta los modelos analíticos extraídos mediante SQL.
  * Visualiza y analiza los datos (ej. regresiones e impacto de la duración del viaje en la batería de los sensores) utilizando librerías de visualización de datos.

---

## 🚀 Objetivos Analíticos y Casos de Uso (Machine Learning)

El proyecto prepara la base de datos para resolver problemas de negocio reales mediante modelos predictivos:

### 1. Clasificación: Predicción de Entregas a Tiempo
* Evalúa si un paquete llegará a tiempo o con retraso basado en variables históricas del transportista y condiciones del envío.

### 2. Análisis de Regresión: Monitoreo de Salud de Sensores
* Extrae datos ambientales (temperatura, humedad, impactos) almacenados en formato JSON dentro de SQL.
* Analiza la correlación negativa entre la duración del viaje y la vida útil restante de la batería de los sensores IoT instalados en los paquetes.

### 3. Series de Tiempo: Volumen de Envíos Diarios (Rolling Averages)
* Calcula promedios móviles de 7 días (Rolling 7-day average) utilizando funciones de ventana (Window Functions) en SQL para predecir picos de demanda logística.

---

## 📋 Requisitos y Configuración

Para ejecutar este proyecto, necesitas el siguiente entorno:

**Base de Datos:**
* Servidor MySQL (u otro RDBMS compatible).

**Python (Entorno de Machine Learning):**
```bash
pip install pandas numpy matplotlib seaborn sqlalchemy pymysql