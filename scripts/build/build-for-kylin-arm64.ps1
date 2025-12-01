$ErrorActionPreference = "Stop"

Write-Host "正在初始化 Docker Buildx (用于跨平台构建)..."
# 尝试创建或使用现有的 buildx builder
# 使用 docker-container 驱动以获得最佳兼容性
docker buildx create --use --name multiarch-builder --driver docker-container 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Buildx builder 已存在，继续使用..."
}
docker buildx inspect --bootstrap

Write-Host "------------------------------------------------------"
Write-Host "开始构建适用于 银河麒麟 (ARM64/Aarch64) 的镜像..."
Write-Host "注意：跨平台构建速度较慢，请耐心等待..."
Write-Host "------------------------------------------------------"

# 构建并导出为 tar 包
# --platform linux/arm64: 指定目标架构
# --output type=docker,dest=...: 直接输出为 tar 文件，方便传输
docker buildx build `
    --platform linux/arm64 `
    -t pg17-combined:ky10-arm64 `
    -f docker/pg17-combined/Dockerfile `
    --output type=docker,dest=pg17-combined-arm64.tar `
    .

if ($?) {
    Write-Host "------------------------------------------------------"
    Write-Host "构建成功！"
    Write-Host "镜像文件已生成: $(Get-Location)\pg17-combined-arm64.tar"
    Write-Host ""
    Write-Host "部署步骤:"
    Write-Host "1. 将 pg17-combined-arm64.tar 上传到银河麒麟服务器"
    Write-Host "2. 在服务器上运行: docker load -i pg17-combined-arm64.tar"
    Write-Host "3. 修改 docker-compose.yml 中的 image 为: pg17-combined:ky10-arm64"
    Write-Host "------------------------------------------------------"
} else {
    Write-Error "构建失败，请检查日志。"
}
