FROM python:3.13-slim-bookworm
WORKDIR /app
COPY app/requirements.txt .
RUN python -m pip install --no-cache-dir -r requirements.txt
COPY app/app.py .
EXPOSE 8000
CMD ["python", "-u", "app.py"]
