# Imagen base ligera de Python
FROM python:3.11-slim

# Evita que Python genere .pyc y obliga salida sin buffer (logs en tiempo real)
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

WORKDIR /app

# Dependencias del SISTEMA necesarias para compilar mysqlclient.
# Sin estas, "pip install mysqlclient" falla con errores de compilación.
RUN apt-get update && apt-get install -y \
    default-libmysqlclient-dev \
    build-essential \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

# OJO: el archivo del repo tiene el typo intencional "requierements.txt"
COPY requierements.txt .
RUN pip install --no-cache-dir -r requierements.txt

# Aseguramos el driver oficial recomendado por Django para MySQL
RUN pip install --no-cache-dir mysqlclient

# Copiamos el resto del proyecto
COPY . .

EXPOSE 8000
