# Agnes Image

国际站图像接口是 `POST https://apihub.agnes-ai.com/v1/images/generations`。插件默认 Base URL 仍是国内站 `https://api.agnes-ai.cn`，已保存的国内渠道不会因升级改址。国际站渠道把 Base URL 填成 `https://apihub.agnes-ai.com/v1`：创建路径 `/v1/images/generations` 声明了 `originPath`，按域名根替换路径，实际请求是 `https://apihub.agnes-ai.com/v1/images/generations`，不会拼成 `/v1/v1`。

后端从生成的 `agnes-image.yingce-plugin` 包加载，不依赖系统内置 `host:` 适配器。

完整接口见 [docs/interface.md](docs/interface.md)。
