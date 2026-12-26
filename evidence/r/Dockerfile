# R, covr, and ten CRAN packages from one dated snapshot, with this checkout of crapper.
# Build from the repository root:
#   docker build -f evidence/r/Dockerfile -t crapper-r-evidence .
FROM rocker/r-ver:4.4.1
ARG SNAPSHOT=2026-12-15
ENV SNAPSHOT=$SNAPSHOT R_LIBS=/lib-r
RUN apt-get update -qq && apt-get install -y -qq curl ca-certificates git libglpk40 libxml2 libuv1 pandoc \
 && rm -rf /var/lib/apt/lists/*
COPY evidence/r/setup.R /evidence/setup.R
RUN Rscript /evidence/setup.R
RUN curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR=/usr/local/bin sh
COPY . /crapper
# A Windows checkout ends lines with CRLF, and then the launchers do not start.
RUN sed -i 's/\r$//' /crapper/crapper /crapper/uml
RUN uv venv -q --python 3.12 /venv && uv pip install -q -p /venv/bin/python -e /crapper
COPY evidence/r /evidence
WORKDIR /evidence
CMD ["sh", "run.sh"]
