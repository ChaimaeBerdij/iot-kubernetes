FROM python:3.12-alpine@sha256:3ed2b2d6f92e4b4fce1ae0ea0e6759f05799626387ec288962e947565ab7d3dc
RUN pip install --no-cache-dir paho-mqtt==2.1.0
COPY simulateur.py /app/simulateur.py
USER 10001
CMD ["python","/app/simulateur.py"]
