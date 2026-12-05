FROM python:3.12-slim

ENV TZ=Asia/Shanghai \
    PYTHONUNBUFFERED=1

RUN apt-get update \
 && apt-get install -y --no-install-recommends fonts-noto-cjk fonts-noto-cjk-extra tzdata \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY render_calendar.py entrypoint.sh ./
RUN chmod +x entrypoint.sh

ENV CAL_W=1072 CAL_H=1448
EXPOSE 8080
CMD ["./entrypoint.sh"]
