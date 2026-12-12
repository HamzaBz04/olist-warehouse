# 1. Image Python de base
FROM python:3.13-slim

# 2. Répertoire de travail dans le conteneur
WORKDIR /app

# 3. Copier les dépendances
COPY requirements-ingestion.txt .

# 4. Installer les dépendances Python
RUN pip install --no-cache-dir -r requirements-ingestion.txt

# 5. Copier les scripts d'ingestion
COPY ingestion/ ./ingestion/

# 6. Configuration Python
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

# 7. Commande exécutée au démarrage
CMD ["python", "ingestion/load_bronze.py"]