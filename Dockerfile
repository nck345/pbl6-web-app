FROM python:3.12-slim
WORKDIR /srv
COPY backend/requirements.txt ./backend/requirements.txt
RUN pip install --no-cache-dir -r backend/requirements.txt
COPY backend ./backend
EXPOSE 8088
CMD ["sh","-c","uvicorn backend.app:app --host 0.0.0.0 --port ${PORT:-8088}"]
