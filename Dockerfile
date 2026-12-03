FROM python:3.12-slim
ENV PYTHONUNBUFFERED=1

ARG YQ_VERSION=v4.54.3
ARG TARGETARCH
ADD --chmod=755 https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_${TARGETARCH} /usr/local/bin/yq

RUN case "${TARGETARCH}" in \
	amd64) YQ_SHA256="129534601871538efe0ba4c5e62a34fb1d5f469bcb975c4fddeb467d82974973" ;; \
	arm64) YQ_SHA256="89f69310b61b68d1245065a1241d1fc843f7a36cd6103ffd77ad987613bd1b67" ;; \
	*) echo "Unsupported architecture: ${TARGETARCH}" && exit 1 ;; \
esac \
&& echo "${YQ_SHA256} /usr/local/bin/yq" | sha256sum -c -

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py .

RUN useradd --create-home appuser
USER appuser
EXPOSE 5060
CMD ["gunicorn","--bind","0.0.0.0:5060","--workers","2","app:app"]

