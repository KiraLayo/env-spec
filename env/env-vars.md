# 开发环境变量清单

新机器复现环境时需要设置的**用户级环境变量**(当前机器实测值)。

## PATH 关键项(按顺序)

| 目录 | 提供 |
|---|---|
| `D:\Scoop\shims` | scoop 应用 shim(uv、scoop 等) |
| `D:\Scoop\apps\nvm\current` | nvm 命令 |
| `D:\Scoop\apps\nvm\current\nodejs\nodejs` | node/npm(符号链接到当前 node 版本) |
| `D:\Scoop\persist\uv\tools\shims` | uv 工具 shim |
| `D:\Scoop\persist\uv\python\shims` | uv 管理的 python launcher |
| `D:\Microsoft VS Code\bin` | code 命令 |

## 独立环境变量

| 变量 | 值 | 用途 |
|---|---|---|
| `NVM_HOME` | `D:\Scoop\apps\nvm\current` | nvm-windows 定位自身 |
| `NVM_SYMLINK` | `D:\Scoop\persist\nvm\nodejs\nodejs` | node 符号链接位置 |
| `UV_CACHE_DIR` | `D:\Scoop\persist\uv\cache` | uv 缓存(见 uv\uv.toml) |
| `UV_PYTHON_BIN_DIR` | `D:\Scoop\persist\uv\python\shims` | uv python launcher 目录 |
| `UV_PYTHON_INSTALL_DIR` | `D:\Scoop\persist\uv\python\versions` | uv python 安装目录 |
| `UV_TOOL_BIN_DIR` | `D:\Scoop\persist\uv\tools\shims` | uv 工具 shim 目录 |
| `UV_TOOL_DIR` | `D:\Scoop\persist\uv\tools\versions` | uv 工具安装目录 |

> 若新机器采用默认目录(C 盘),`UV_*` 可省略不设,由 uv 默认路径承担;若沿用 scoop persist 布局,需按上表设置。
> `NVM_HOME`/`NVM_SYMLINK` 为 nvm-windows 必需。
