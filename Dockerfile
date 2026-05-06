# 使用官方 Node.js 20 Alpine 基础镜像
FROM registry.cheftin.cn/hub/node:20-alpine

# 设置工作目录
WORKDIR /app

# 复制 package.json 和 package-lock.json
COPY package*.json ./

# 安装依赖
# linux/arm64 Alpine 可能没有 koffi 预编译包，需要临时工具链从源码编译 native 模块。
# 远端 Playwright WS 模式只需要客户端包，不需要在本镜像里安装浏览器。
# 这里显式对齐到远端服务的 Playwright 1.39.0，避免跨大版本协议不兼容。
RUN apk add --no-cache libstdc++ && \
    apk add --no-cache --virtual .native-build-deps python3 make g++ cmake && \
    export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 && \
    (npm ci || npm install) && \
    npm install --no-save playwright-core@1.39.0 && \
    npm cache clean --force && \
    apk del .native-build-deps

# 拷贝源码
COPY . .

# 构建项目
RUN npm run build

# 创建非root用户
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001

# 更改文件所有权
RUN chown -R nodejs:nodejs /app
USER nodejs

# 设置环境变量
ENV NODE_ENV=production
ENV PLAYWRIGHT_PACKAGE=playwright-core
# 默认端口设置，可被部署环境覆盖
ENV PORT=3000

# 暴露端口（使用ARG允许构建时覆盖）
EXPOSE ${PORT}

# 以本地 daemon 模式启动，提供 /health、/status、/search 和 /fetch-* 接口。
CMD ["sh", "-c", "node build/index.js serve --host 0.0.0.0 --port ${PORT:-3000}"]
