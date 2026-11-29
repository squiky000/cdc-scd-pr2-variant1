FROM python:3.12-slim
RUN pip install --no-cache-dir kafka-python==2.2.15 psycopg2-binary==2.9.10
WORKDIR /app
COPY consumer.py .
CMD ["python", "-u", "consumer.py"]
