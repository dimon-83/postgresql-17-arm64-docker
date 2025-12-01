#!/bin/bash
set -e

echo "正在初始化 Docker Buildx (用于跨平台构建)..."
# 尝试创建或使用现有的 buildx builder
docker buildx create --use --name multiarch-builder --driver docker-container 2>/dev/null || true
docker buildx inspect --bootstrap

echo "------------------------------------------------------"
echo "开始构建适用于 银河麒麟 (ARM64/Aarch64) 的镜像..."
echo "注意：跨平台构建速度较慢，请耐心等待..."
echo "------------------------------------------------------"

# 构建并导出为 tar 包
docker buildx build \
    --platform linux/arm64 \
    -t pg17-combined:ky10-arm64 \
    -f docker/pg17-combined/Dockerfile \
    --output type=docker,dest=pg17-combined-arm64.tar \
    .

echo "------------------------------------------------------"
echo "构建成功！"
echo "镜像文件已生成: $(pwd)/pg17-combined-arm64.tar"
echo ""
echo "部署步骤:"
echo "1. 将 pg17-combined-arm64.tar 上传到银河麒麟服务器"
echo "2. 在服务器上运行: docker load -i pg17-combined-arm64.tar"
echo "3. 修改 docker-compose.yml 中的 image 为: pg17-combined:ky10-arm64"
echo "------------------------------------------------------"
