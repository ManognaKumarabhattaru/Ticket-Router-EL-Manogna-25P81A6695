FROM python:3.11-slim

WORKDIR /app

ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1

# Install application dependencies
COPY requirements-serve.txt .

RUN pip install --no-cache-dir -r requirements-serve.txt

# Install CPU-only PyTorch
RUN pip install --no-cache-dir \
    torch --index-url https://download.pytorch.org/whl/cpu

# Copy backend and model source code
COPY app/ ./app/
COPY src/ ./src/

# Use pre-extracted models/ from GitHub Actions when present;
# otherwise download them from the GitHub Release (e.g., on Render).
ARG MODEL_URL=https://github.com/ManognaKumarabhattaru/Ticket-Router-EL-Manogna-25P81A6695/releases/download/model-v1.0.0/ticketrouter-model-v1.zip
RUN --mount=type=bind,target=/mnt/ctx \
    mkdir -p models \
 && if [ -f /mnt/ctx/models/config.json ] && [ -f /mnt/ctx/models/model.pt ] && [ -f /mnt/ctx/models/featurizer.json ]; then \
      echo "Using model files from build context"; \
      cp /mnt/ctx/models/config.json /mnt/ctx/models/model.pt /mnt/ctx/models/featurizer.json models/; \
    else \
      echo "models/ not in build context; downloading from ${MODEL_URL}"; \
      MODEL_URL="$MODEL_URL" python -c "import os, urllib.request, zipfile; urllib.request.urlretrieve(os.environ['MODEL_URL'], '/tmp/m.zip'); z = zipfile.ZipFile('/tmp/m.zip'); [z.extract(f, 'models') for f in ('config.json', 'model.pt', 'featurizer.json')]; z.close()" \
      && rm -f /tmp/m.zip; \
    fi \
 && test -f models/config.json \
 && test -f models/model.pt \
 && test -f models/featurizer.json

# Render provides PORT at runtime
CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
