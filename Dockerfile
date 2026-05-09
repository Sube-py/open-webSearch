# 使用官方 Node.js 20 Alpine 基础镜像
FROM registry.cheftin.cn/hub/node:20-alpine

ENV PLAYWRIGHT_PACKAGE=playwright-core \
    PLAYWRIGHT_WS_ENDPOINT=ws://playwright:8000/chatdoc \
    CORS_ORIGIN=* \
    ENABLE_CORS=true \
    SEARCH_MODE=playwright

# 设置工作目录
WORKDIR /app

# 安装依赖
# linux/arm64 Alpine 可能没有 koffi 预编译包，需要临时工具链从源码编译 native 模块。
# 远端 Playwright WS 模式只需要客户端包，不需要在本镜像里安装浏览器。
# 这里显式对齐到远端服务的 Playwright 1.39.0，避免跨大版本协议不兼容。
RUN --mount=type=bind,source=./,target=/builder \
    cp -a /builder/package*.json /app/ && \
    apk add --no-cache libstdc++ && \
    apk add --no-cache --virtual .native-build-deps python3 make g++ cmake && \
    export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 && \
    (npm ci || npm install) && \
    npm install --no-save playwright-core@1.39.0 && \
    npm cache clean --force && \
    apk del .native-build-deps && \
    cp -a /builder/. /app/ && \
    npm run build && \
    npm prune --production && \
    addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001 && \
    chown -R nodejs:nodejs /app

ENV NODE_ENV=production

USER nodejs

# 以本地 daemon 模式启动，提供 /health、/status、/search 和 /fetch-* 接口。
CMD ["sh", "-c", "node build/index.js serve --host 0.0.0.0 --port 8000"]
