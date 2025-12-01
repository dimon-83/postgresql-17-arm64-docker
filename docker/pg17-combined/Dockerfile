FROM docker.m.daocloud.io/postgres:17.7-bookworm
RUN printf "deb http://mirrors.tuna.tsinghua.edu.cn/debian/ bookworm main contrib non-free non-free-firmware\n" \
    "deb http://mirrors.tuna.tsinghua.edu.cn/debian/ bookworm-updates main contrib non-free non-free-firmware\n" \
    "deb http://mirrors.tuna.tsinghua.edu.cn/debian-security bookworm-security main contrib non-free non-free-firmware\n" \
    > /etc/apt/sources.list
RUN rm -f /etc/apt/sources.list.d/debian.sources && printf "Acquire::Check-Valid-Until \"false\";\n" > /etc/apt/apt.conf.d/90disable-check-valid-until
# 分步安装以解决依赖冲突
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl gnupg build-essential git && \
    # 强制降级 libssl3 以匹配 libssl-dev (如果需要)
    apt-get install -y --no-install-recommends --allow-downgrades libssl3=3.0.17-1~deb12u2 libssl-dev=3.0.17-1~deb12u2 || \
    # 如果指定版本失败，尝试直接安装 dev 包让 apt 自动解决
    apt-get install -y --no-install-recommends libssl-dev && \
    apt-get install -y --no-install-recommends postgresql-server-dev-17 libcurl4-gnutls-dev postgresql-17-mysql-fdw postgresql-17-pgaudit && \
    rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://packagecloud.io/timescale/timescaledb/gpgkey | gpg --dearmor -o /usr/share/keyrings/timescaledb.gpg
RUN echo "deb [signed-by=/usr/share/keyrings/timescaledb.gpg] https://packagecloud.io/timescale/timescaledb/debian/ bookworm main" > /etc/apt/sources.list.d/timescaledb.list
RUN apt-get update && apt-get install -y --no-install-recommends timescaledb-2-postgresql-17 postgresql-17-postgis-3 postgresql-17-postgis-3-scripts libgdal32 proj-bin postgresql-17-mysql-fdw postgresql-17-pgaudit && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 https://github.com/citusdata/pg_cron.git /tmp/pg_cron && cd /tmp/pg_cron && make && make install
RUN git clone --depth 1 https://github.com/supabase/pg_net.git /tmp/pg_net && cd /tmp/pg_net && make && make install
