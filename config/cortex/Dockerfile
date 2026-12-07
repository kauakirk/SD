FROM python:3.11-alpine

RUN pip install --no-cache-dir cortexutils

WORKDIR /worker
COPY analyzers/LocalIpContext/localipcontext.py /worker/localipcontext.py

ENTRYPOINT ["python", "/worker/localipcontext.py"]
