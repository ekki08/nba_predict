# Python environment for the notebooks and collection scripts.
# The database lives in its own container - see compose.yaml.

FROM python:3.12-slim

# libgomp1 is XGBoost's OpenMP runtime. Without it, "import xgboost" fails
# inside slim images with "libgomp.so.1: cannot open shared object file".
RUN apt-get update \
 && apt-get install -y --no-install-recommends libgomp1 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy requirements first, on its own layer. Docker caches each step, so this
# layer is only rebuilt when requirements.txt changes - editing a notebook
# does not trigger a reinstall of xgboost.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# The project itself is bind-mounted at run time (see compose.yaml), so it is
# deliberately not COPYed here: edits in the editor appear instantly in the
# container, and the image stays small.

EXPOSE 8888

# --ip=0.0.0.0 makes the server reachable from outside the container.
# The empty token removes the login prompt; fine for a local-only container,
# never for anything exposed to a network.
CMD ["jupyter", "lab", \
     "--ip=0.0.0.0", "--port=8888", \
     "--no-browser", "--allow-root", \
     "--IdentityProvider.token="]
